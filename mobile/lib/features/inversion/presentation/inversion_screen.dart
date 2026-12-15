import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:markdown_widget/markdown_widget.dart';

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
import '../domain/inversion.dart';
import '../../premium/presentation/see_premium.dart';

/// The note and its Opposite Universe. Loaded once per visit; "Try again" asks for a new one.
final inversionProvider = FutureProvider.autoDispose.family<({Note note, Inversion inversion}), String>((
  ref,
  noteId,
) async {
  final note = await ref.read(notesRepositoryProvider).get(noteId);
  final inversion = await ref.read(aiRepositoryProvider).invert(note);
  return (note: note, inversion: inversion);
});

/// From this width the note and its inversion stand side by side.
const inversionSideBySideWidth = 720.0;

enum InversionView { split, original, inverted }

/// The Opposite Universe: the note with every assumption, thesis and cause and effect turned around,
/// shown next to the original. Nothing is saved until the user saves the inversion as a new note.
class InversionScreen extends ConsumerStatefulWidget {
  const InversionScreen({super.key, required this.noteId});

  final String noteId;

  @override
  ConsumerState<InversionScreen> createState() => _InversionScreenState();
}

class _InversionScreenState extends ConsumerState<InversionScreen> {
  InversionView _view = InversionView.split;
  bool _saving = false;

  Future<void> _save(Inversion inversion) async {
    if (await guestAtLimit(ref, GuestFeature.notes) || !mounted) {
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final draft = inversion.asNote;
      final note = await ref.read(notesRepositoryProvider).create(title: draft.title, content: draft.content);
      ref.read(notesChangedProvider.notifier).changed();
      messenger.showSnackBar(const SnackBar(content: Text('Saved as a new note')));
      if (mounted) {
        context.pushReplacement('/note/${note.id}');
      }
    } catch (e) {
      if (e is! GuestLimitException) {
        messenger.showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(inversionProvider(widget.noteId));
    final loaded = result.asData?.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Opposite universe'),
        actions: [
          if (loaded != null)
            IconButton(
              tooltip: 'Save as new note',
              icon: const Icon(Icons.bookmark_add_outlined),
              onPressed: _saving ? null : () => _save(loaded.inversion),
            ),
        ],
      ),
      body: switch (result) {
        AsyncData(:final value) => LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= inversionSideBySideWidth;
            return Column(
              children: [
                if (!wide)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, 0),
                    child: SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<InversionView>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: InversionView.split, label: Text('Split')),
                          ButtonSegment(value: InversionView.original, label: Text('Original')),
                          ButtonSegment(value: InversionView.inverted, label: Text('Inverted')),
                        ],
                        selected: {_view},
                        onSelectionChanged: (selection) => setState(() => _view = selection.first),
                      ),
                    ),
                  ),
                Expanded(
                  child: _Panes(note: value.note, inversion: value.inversion, wide: wide, view: _view),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.xs,
                      AppSpacing.screen,
                      AppSpacing.sm,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : () => _save(value.inversion),
                        icon: const Icon(Icons.note_add_outlined),
                        label: const Text('Save as new note'),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        AsyncError(:final error) => _Failed(
          message: ApiException.from(error).message,
          dailyLimit: isDailyAiLimit(error),
          onRetry: error is GuestLimitException ? null : () => ref.invalidate(inversionProvider(widget.noteId)),
        ),
        _ => const _Inverting(),
      },
    );
  }
}

/// The original next to (or above) its inversion; on a phone the user can also show only one of them.
class _Panes extends StatelessWidget {
  const _Panes({required this.note, required this.inversion, required this.wide, required this.view});

  final Note note;
  final Inversion inversion;
  final bool wide;
  final InversionView view;

  @override
  Widget build(BuildContext context) {
    final title = note.title.trim().isEmpty ? 'Untitled' : note.title.trim();
    final original = _Pane(
      key: const ValueKey('original-pane'),
      label: 'Original',
      icon: Icons.description_outlined,
      markdown: '# $title\n\n${note.content}',
      inverted: false,
    );
    final inverted = _Pane(
      key: const ValueKey('inverted-pane'),
      label: 'Opposite universe',
      icon: Icons.flip_outlined,
      markdown: inversion.invertedMarkdown,
      inverted: true,
    );
    const gap = SizedBox(width: AppSpacing.sm, height: AppSpacing.sm);
    final padding = const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, 0);
    if (wide) {
      return Padding(
        padding: padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: original),
            gap,
            Expanded(child: inverted),
          ],
        ),
      );
    }
    return Padding(
      padding: padding,
      child: switch (view) {
        InversionView.original => original,
        InversionView.inverted => inverted,
        InversionView.split => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 2, child: original),
            gap,
            Expanded(flex: 3, child: inverted),
          ],
        ),
      },
    );
  }
}

/// One side, scrolling on its own. The inversion is tinted with the accent so the two are never mixed up.
class _Pane extends StatelessWidget {
  const _Pane({super.key, required this.label, required this.icon, required this.markdown, required this.inverted});

  final String label;
  final IconData icon;
  final String markdown;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final base = theme.brightness == Brightness.dark ? MarkdownConfig.darkConfig : MarkdownConfig.defaultConfig;
    final accent = inverted ? colors.primaryText : colors.textSecondary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: inverted ? colors.primaryLight : colors.surfaceMuted,
        borderRadius: AppRadius.card,
        border: Border.all(color: inverted ? colors.primary.withValues(alpha: 0.35) : colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
            child: Row(
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(width: AppSpacing.xs),
                Text(label, style: theme.textTheme.labelLarge?.copyWith(color: accent)),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.md),
              child: MarkdownBlock(data: markdown, config: base),
            ),
          ),
        ],
      ),
    );
  }
}

/// While the AI is thinking: Vori, upside down in spirit, looking the other way.
class _Inverting extends StatelessWidget {
  const _Inverting();

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FoxMascot(pose: FoxPose(lookX: -0.6, lookY: -0.3), size: 120),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Vori is turning your note inside out…',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          const CircularProgressIndicator(),
        ],
      ),
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.message, required this.onRetry, this.dailyLimit = false});

  final String message;
  final VoidCallback? onRetry;

  /// Today's AI uses are spent: Premium instead of trying again.
  final bool dailyLimit;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FoxMascot(pose: FoxPose(mood: -1), size: 120),
          const SizedBox(height: AppSpacing.md),
          Text(message, textAlign: TextAlign.center),
          if (dailyLimit) ...[
            const SizedBox(height: AppSpacing.md),
            const SeePremiumButton(),
          ] else if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    ),
  );
}
