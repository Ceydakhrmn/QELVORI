import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../ai/data/ai_repository.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../guest/domain/guest_limits.dart';
import '../../guest/presentation/guest_quota.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../data/cv_exporter.dart';
import '../data/cv_pickers.dart';
import '../domain/cv_check.dart';
import '../domain/cv_document.dart';
import '../domain/cv_tailoring.dart';
import 'cv_export_sheet.dart';
import 'cv_review.dart';
import '../../premium/presentation/see_premium.dart';

enum _Step { input, working, review }

enum PostingSource { text, picture }

enum CvSource { note, paste, file }

/// CV Tailor in three steps: (1) the job posting and the CV, (2) the suggested changes to accept, reject
/// or rewrite, (3) the CV with only the accepted changes: a new note, a PDF document or PNG pictures.
class CvTailorScreen extends ConsumerStatefulWidget {
  const CvTailorScreen({super.key});

  @override
  ConsumerState<CvTailorScreen> createState() => _CvTailorScreenState();
}

class _CvTailorScreenState extends ConsumerState<CvTailorScreen> {
  _Step _step = _Step.input;
  PostingSource _postingSource = PostingSource.text;
  CvSource _cvSource = CvSource.note;
  final _postingText = TextEditingController();
  final _cvText = TextEditingController();
  CvUpload? _picture;
  CvUpload? _cvFile;
  Note? _cvNote;
  CvReview? _review;
  bool _building = false;

  @override
  void initState() {
    super.initState();
    _postingText.addListener(_refresh);
    _cvText.addListener(_refresh);
  }

  @override
  void dispose() {
    _postingText.dispose();
    _cvText.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  CvTailorInput get _input => CvTailorInput(
    jobPostingText: _postingSource == PostingSource.text ? _postingText.text : null,
    jobPostingImage: _postingSource == PostingSource.picture ? _picture : null,
    cvMarkdown: switch (_cvSource) {
      CvSource.note => _cvNote?.content,
      CvSource.paste => _cvText.text,
      CvSource.file => null,
    },
    cvFile: _cvSource == CvSource.file ? _cvFile : null,
  );

  void _say(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pickPicture(PictureSource source) async {
    try {
      final picture = await ref.read(cvPickersProvider).picture(source);
      if (picture != null && mounted) {
        setState(() => _picture = picture);
      }
    } catch (_) {
      if (mounted) {
        _say(source == PictureSource.camera ? 'The camera could not be opened.' : 'The picture could not be opened.');
      }
    }
  }

  Future<void> _pickFile() async {
    try {
      final file = await ref.read(cvPickersProvider).cvFile();
      if (file != null && mounted) {
        setState(() => _cvFile = file);
      }
    } catch (_) {
      if (mounted) {
        _say('The file could not be opened.');
      }
    }
  }

  Future<void> _pickNote() async {
    final repository = ref.read(notesRepositoryProvider);
    final notes = await repository.list();
    if (!mounted) {
      return;
    }
    final picked = await showModalBottomSheet<Note>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _NotePicker(notes: notes),
    );
    if (picked == null || !mounted) {
      return;
    }
    // the list may hold only a preview of each note
    try {
      final note = await repository.get(picked.id);
      if (!mounted) {
        return;
      }
      if (note.content.trim().isEmpty) {
        _say('This note is empty. Pick the note with your CV.');
        return;
      }
      setState(() => _cvNote = note);
    } catch (e) {
      if (mounted) {
        _say(ApiException.from(e).message);
      }
    }
  }

  Future<void> _tailor() async {
    final input = _input;
    if (!input.hasPosting || !input.hasCv) {
      return;
    }
    // a note or text picked by mistake would use up an AI use for nothing; an uploaded file is read on the server
    final cvText = input.cvMarkdown;
    if (cvText != null && !looksLikeCv(cvText) && !await _sendAnyway()) {
      return;
    }
    if (!mounted || await guestAtLimit(ref, GuestFeature.ai) || !mounted) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _step = _Step.working);
    try {
      final tailoring = await ref.read(aiRepositoryProvider).tailorCv(input);
      ref.invalidate(aiUsageProvider);
      if (mounted) {
        setState(() {
          _review = CvReview(tailoring);
          _step = _Step.review;
        });
      }
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _step = _Step.input);
      if (e is! GuestLimitException) {
        ScaffoldMessenger.of(context).showSnackBar(aiErrorSnackBar(context, e));
      }
    }
  }

  /// The CV does not look like one (no sections, contact details or dates): choose again, or send it anyway.
  Future<bool> _sendAnyway() async {
    final fromNote = _cvSource == CvSource.note;
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('This doesn\'t look like a CV'),
        content: Text(
          'Vori finds no CV sections, contact details or dates in ${fromNote ? 'this note' : 'this text'}. '
          'Tailoring it would still use one of your AI uses.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(fromNote ? 'Choose another note' : 'Go back'),
          ),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Use it anyway')),
        ],
      ),
    );
    if (send == false && fromNote && mounted) {
      await _pickNote();
    }
    return send ?? false;
  }

  /// Step 3: asks how to prepare the CV with the accepted changes: a new note opened in the editor (as
  /// before), a PDF document or PNG pictures made on the device and handed to the share sheet.
  Future<void> _build() async {
    final review = _review!;
    if (_building) {
      return;
    }
    final placeholders = review.placeholders;
    if (placeholders.isNotEmpty && !await _buildWithPlaceholders(placeholders)) {
      return;
    }
    if (!mounted) {
      return;
    }
    final choice = await showCvExportSheet(context, acceptedCount: review.accepted.length);
    if (choice == null || !mounted) {
      return;
    }
    switch (choice) {
      case CvBuildChoice.note:
        await _saveAsNote(review);
      case CvBuildChoice.pdf:
        await _export(review, CvExportFormat.pdf);
      case CvBuildChoice.png:
        await _export(review, CvExportFormat.png);
    }
  }

  Future<void> _saveAsNote(CvReview review) async {
    if (!mounted || await guestAtLimit(ref, GuestFeature.notes) || !mounted) {
      return;
    }
    setState(() => _building = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final role = review.tailoring.role.trim();
      final note = await ref
          .read(notesRepositoryProvider)
          .create(title: role.isEmpty ? 'Tailored CV' : 'CV · $role', content: review.finalMarkdown);
      ref.read(notesChangedProvider.notifier).changed();
      messenger.showSnackBar(
        const SnackBar(content: Text('Your tailored CV is saved as a new note. Edit or share it here.')),
      );
      if (mounted) {
        context.pushReplacement('/note/${note.id}');
      }
    } catch (e) {
      if (e is! GuestLimitException) {
        messenger.showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
      }
    } finally {
      if (mounted) {
        setState(() => _building = false);
      }
    }
  }

  /// The PDF or the PNG pages, built from the same final Markdown as the note; the review stays open.
  Future<void> _export(CvReview review, CvExportFormat format) async {
    setState(() => _building = true);
    final messenger = ScaffoldMessenger.of(context);
    final markdown = review.finalMarkdown;
    final role = review.tailoring.role.trim();
    final name = cvName(parseCvMarkdown(markdown));
    try {
      final count = await ref
          .read(cvExporterProvider)
          .export(
            markdown,
            format,
            stem: cvFileStem(name: name, role: role),
            title: role.isEmpty ? 'Tailored CV' : 'CV · $role',
          );
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (format) {
            CvExportFormat.pdf => 'Your CV is ready as a PDF.',
            CvExportFormat.png => count == 1 ? 'Your CV is ready as an image.' : 'Your CV is ready as $count images.',
          }),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            format == CvExportFormat.pdf
                ? 'Vori could not make the PDF. Try again, or save the CV as a note.'
                : 'Vori could not make the image. Try the PDF, or save the CV as a note.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _building = false);
      }
    }
  }

  /// Accepted changes still hold gaps such as `[X% faster]`: back to fill them in, or build anyway.
  Future<bool> _buildWithPlaceholders(List<String> placeholders) async {
    final build = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Fill in the gaps first?'),
        content: Text(
          'Some changes you accepted still have places for your own facts: ${placeholders.join(', ')}. '
          'Put in the real numbers with Edit, or remove them, before you send this CV.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Go back')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Build anyway')),
        ],
      ),
    );
    return build ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final stepLabel = switch (_step) {
      _Step.input || _Step.working => 'Step 1 of 3 · Posting and CV',
      _Step.review => 'Step 2 of 3 · Review the changes',
    };
    return PopScope(
      // from the review, back returns to the inputs (they are kept) instead of leaving
      canPop: _step != _Step.review,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step == _Step.review) {
          setState(() => _step = _Step.input);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('CV Tailor'),
              Text(
                stepLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.colors.textSecondary),
              ),
            ],
          ),
        ),
        body: switch (_step) {
          _Step.input => _inputs(context),
          _Step.working => const _Working(),
          _Step.review => CvReviewView(
            review: _review!,
            onChanged: (review) => setState(() => _review = review),
            onBuild: _build,
          ),
        },
      ),
    );
  }

  Widget _inputs(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final input = _input;
    final missing = !input.hasPosting
        ? 'Add the job posting to continue.'
        : !input.hasCv
        ? 'Add your CV to continue.'
        : null;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
            children: [
              Text(
                'Vori tunes your CV to one job: it rewords a few lines with the posting\'s keywords and never '
                'invents experience. You approve every change.',
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              _SectionTitle(number: 1, title: 'The job posting'),
              const SizedBox(height: AppSpacing.xs),
              SegmentedButton<PostingSource>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: PostingSource.text, icon: Icon(Icons.notes_rounded), label: Text('Paste text')),
                  ButtonSegment(value: PostingSource.picture, icon: Icon(Icons.image_outlined), label: Text('Picture')),
                ],
                selected: {_postingSource},
                onSelectionChanged: (s) => setState(() => _postingSource = s.first),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_postingSource == PostingSource.text)
                TextField(
                  key: const ValueKey('posting-text'),
                  controller: _postingText,
                  minLines: 5,
                  maxLines: 10,
                  decoration: const InputDecoration(hintText: 'Paste the job posting here…'),
                )
              else if (_picture == null)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickPicture(PictureSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickPicture(PictureSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Camera'),
                      ),
                    ),
                  ],
                )
              else
                _PictureTile(picture: _picture!, onRemove: () => setState(() => _picture = null)),
              const SizedBox(height: AppSpacing.xl),
              _SectionTitle(number: 2, title: 'Your CV'),
              const SizedBox(height: AppSpacing.xs),
              SegmentedButton<CvSource>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: CvSource.note, label: Text('My notes')),
                  ButtonSegment(value: CvSource.paste, label: Text('Paste')),
                  ButtonSegment(value: CvSource.file, label: Text('Upload')),
                ],
                selected: {_cvSource},
                onSelectionChanged: (s) => setState(() => _cvSource = s.first),
              ),
              const SizedBox(height: AppSpacing.sm),
              switch (_cvSource) {
                CvSource.note => _ChosenTile(
                  icon: Icons.description_outlined,
                  title: _cvNote == null ? 'Choose the note with your CV' : _displayTitle(_cvNote!),
                  subtitle: _cvNote == null ? null : '${_cvNote!.content.trim().length} characters',
                  action: _cvNote == null ? 'Choose' : 'Change',
                  onTap: _pickNote,
                ),
                CvSource.paste => TextField(
                  key: const ValueKey('cv-text'),
                  controller: _cvText,
                  minLines: 6,
                  maxLines: 12,
                  decoration: const InputDecoration(hintText: 'Paste your CV here (Markdown or plain text)…'),
                ),
                CvSource.file => _ChosenTile(
                  icon: Icons.upload_file_outlined,
                  title: _cvFile?.name ?? 'Upload a PDF, DOCX or Markdown file',
                  subtitle: _cvFile == null ? 'Vori turns it into clean Markdown.' : _size(_cvFile!),
                  action: _cvFile == null ? 'Choose' : 'Change',
                  onTap: _pickFile,
                ),
              },
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (missing != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(missing, style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary)),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: missing == null ? _tailor : null,
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: const Text('Tailor my CV'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _displayTitle(Note note) => note.title.trim().isEmpty ? 'Untitled' : note.title.trim();

  static String _size(CvUpload file) {
    final kb = file.bytes.length / 1024;
    return kb < 1024 ? '${kb.ceil()} KB' : '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.number, required this.title});

  final int number;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
          child: Text(
            '$number',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: colors.onPrimary, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

/// A chosen (or still to choose) note or file, with a button to change it.
class _ChosenTile extends StatelessWidget {
  const _ChosenTile({
    required this.icon,
    required this.title,
    required this.action,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primaryLight,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, color: colors.onPrimaryLight, size: 20),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                    if (subtitle != null)
                      Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(action, style: theme.textTheme.labelLarge?.copyWith(color: colors.primaryText)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The chosen job posting picture, small, with a button to remove it.
class _PictureTile extends StatelessWidget {
  const _PictureTile({required this.picture, required this.onRemove});

  final CvUpload picture;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: colors.border),
      ),
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Image.memory(
              picture.bytes,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 64,
                height: 64,
                color: colors.surfaceMuted,
                child: Icon(Icons.image_outlined, color: colors.textSecondary),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  picture.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  'Vori reads the role and keywords from it.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(tooltip: 'Remove picture', onPressed: onRemove, icon: const Icon(Icons.close_rounded)),
        ],
      ),
    );
  }
}

/// While the AI reads: Vori looking down at the papers.
class _Working extends StatelessWidget {
  const _Working();

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FoxMascot(pose: FoxPose(lookY: 0.6), size: 120),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Vori is reading the posting and your CV…',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Only lines that already say something true get new words.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          const CircularProgressIndicator(),
        ],
      ),
    ),
  );
}

/// A simple list of the user's notes to pick the CV from.
class _NotePicker extends StatelessWidget {
  const _NotePicker({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xs),
              child: Text('Which note is your CV?', style: theme.textTheme.titleMedium),
            ),
            if (notes.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Text(
                  'You have no notes yet. Paste your CV or upload it instead.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
                ),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final note in notes)
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(
                          note.title.trim().isEmpty ? 'Untitled' : note.title.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: note.content.trim().isEmpty
                            ? null
                            : Text(note.content.trim(), maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () => Navigator.of(context).pop(note),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
