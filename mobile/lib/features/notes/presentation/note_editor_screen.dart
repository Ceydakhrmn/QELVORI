import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../ai/data/ai_repository.dart';
import '../../ai/domain/ai_operation.dart';
import '../../ai/presentation/ai_menu_sheet.dart';
import '../../ai/presentation/ai_result_sheet.dart';
import '../../ai/presentation/ai_text_edit.dart';
import '../../organize/presentation/organize_controllers.dart';
import '../../organize/presentation/organize_sheet.dart';
import '../data/note_sharer.dart';
import '../data/notes_repository.dart';
import '../domain/note.dart';
import '../domain/notes_view.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/context_blocks.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../guest/data/guest_providers.dart';
import '../../guest/domain/guest_limits.dart';
import '../../guest/presentation/upgrade_prompt.dart';
import '../../incubation/presentation/incubation_badge.dart';
import '../../telemetry/data/telemetry_store.dart';
import '../../telemetry/domain/writing_tracker.dart';
import '../../telemetry/presentation/writing_xray.dart';
import 'context_markdown.dart';
import 'notes_list_controller.dart';
import 'markdown_format.dart';
import 'note_autosaver.dart';
import '../../../core/theme/app_colors.dart';

/// Writes and edits a note in Markdown. Changes are saved automatically.
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, this.noteId, this.startIn});

  /// `null` for a new note.
  final String? noteId;

  /// The list the user came from; a new note started in a folder or tag view goes in that folder or gets that tag.
  final NotesView? startIn;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  final _contentFocus = FocusNode();
  NoteAutosaver? _autosaver;
  String? _loadError;
  _Mode _mode = _Mode.edit;
  bool _favorite = false;

  /// The writing X-ray of this note: kept on the device only.
  WritingTracker? _tracker;
  TelemetryStore _telemetry = const TelemetryStore();
  Timer? _telemetrySave;
  AppLifecycleListener? _lifecycle;

  /// Set while the app itself changes the text (an AI result, an inserted block), which is not
  /// hesitation or rewriting by the writer.
  bool _programmaticEdit = false;

  /// A guest whose trial has ended reads the note in preview only.
  bool get _readOnly => ref.read(guestReadOnlyProvider);

  bool get _preview => _mode != _Mode.edit || _readOnly;

  void _promptTrialEnded() => ref.read(upgradePromptProvider.notifier).show(GuestFeature.expired);

  /// The note as the server last described its incubation (stage, next layer).
  Note? _incubation;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = ref.read(notesRepositoryProvider);
    Note? note;
    if (widget.noteId != null) {
      try {
        note = await repository.get(widget.noteId!);
      } catch (e) {
        if (mounted) {
          setState(() => _loadError = ApiException.from(e).message);
        }
        return;
      }
    }
    if (!mounted) {
      return;
    }
    _title.text = note?.title ?? '';
    _content.text = note?.content ?? '';
    final startIn = widget.startIn;
    final startTag = startIn?.kind == NotesViewKind.tag
        ? NoteTag(
            id: startIn!.id!,
            name:
                startIn.name ??
                ref.read(tagsProvider).value?.where((t) => t.id == startIn.id).map((t) => t.name).firstOrNull ??
                '',
          )
        : null;
    final autosaver = NoteAutosaver(
      repository: repository,
      note: note,
      folderId: startIn?.kind == NotesViewKind.folder ? startIn!.id : null,
      tags: startTag == null ? const [] : [startTag],
    );
    _telemetry = ref.read(telemetryStoreProvider);
    final stored = note == null ? const <LineStats>[] : await _telemetry.load(note.id);
    if (!mounted) {
      return;
    }
    _tracker = WritingTracker(_content.text, stored: stored, now: ref.read(telemetryClockProvider));
    _title.addListener(_onChanged);
    _content.addListener(_onChanged);
    _content.addListener(_onContentChanged);
    // time spent outside the editor is not hesitation
    _contentFocus.addListener(() {
      if (!_contentFocus.hasFocus) {
        _tracker?.pause();
      }
    });
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _tracker?.pause();
        _saveTelemetry();
      },
    );
    setState(() {
      _autosaver = autosaver;
      _favorite = note?.favorite ?? false;
      _incubation = note;
    });
  }

  void _onChanged() => _autosaver?.changed(title: _title.text, content: _content.text);

  void _onContentChanged() {
    final tracker = _tracker;
    if (tracker == null) {
      return;
    }
    if (_programmaticEdit) {
      tracker.sync(_content.text);
      return;
    }
    tracker.onChanged(_content.text);
    if (tracker.hasChanges) {
      // written to the device at most every two seconds, not on every key
      _telemetrySave?.cancel();
      _telemetrySave = Timer(const Duration(seconds: 2), _saveTelemetry);
    }
  }

  /// Changes the text on the writer's behalf, without counting it in the X-ray.
  void _setContent(TextEditingValue value) {
    _programmaticEdit = true;
    _content.value = value;
    _programmaticEdit = false;
  }

  /// Stores the X-ray once the note has an id (a new note gets one with its first save).
  Future<void> _saveTelemetry() async {
    _telemetrySave?.cancel();
    final tracker = _tracker;
    final id = _autosaver?.note?.id;
    if (tracker == null || id == null || !tracker.hasChanges) {
      return;
    }
    tracker.markSaved();
    await _telemetry.save(id, tracker.recorded);
  }

  /// "Incubate (3 days)": Vori writes the first layer now; the next two come a day apart.
  Future<void> _startIncubation() async {
    final id = await _savedNoteId();
    if (id == null || !mounted) {
      return;
    }
    if (_content.text.trim().isEmpty) {
      _showMessage('Write the idea first, then let it incubate.');
      return;
    }
    final navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (context) => const _Incubating(),
    );
    try {
      final note = await ref.read(notesRepositoryProvider).startIncubation(id);
      navigator.pop();
      if (!mounted) {
        return;
      }
      _setContent(
        TextEditingValue(
          text: note.content,
          selection: TextSelection.collapsed(offset: note.content.length),
        ),
      );
      setState(() => _incubation = note);
      ref.read(notesChangedProvider.notifier).changed();
      _showMessage('Day 1 is in. Vori adds the next layer tomorrow.');
    } catch (e) {
      navigator.pop();
      // a guest sees the upgrade sheet instead
      if (e is! GuestLimitException && mounted) {
        _showMessage(ApiException.from(e).message);
      }
    }
  }

  /// Shares the note's title and text with another app (mail, messages, a job site).
  Future<void> _share() async {
    final content = _content.text.trim();
    if (content.isEmpty) {
      _showMessage('Write something first, then share it.');
      return;
    }
    final title = _title.text.trim();
    try {
      await ref.read(noteSharerProvider)(title: title, text: title.isEmpty ? content : '# $title\n\n$content');
    } catch (_) {
      _showMessage('Sharing is not available here. Copy the text instead.');
    }
  }

  /// "Opposite universe": shows the note with its logical polarity inverted, next to the original.
  Future<void> _openInversion() async {
    final id = await _savedNoteId();
    if (id == null || !mounted) {
      return;
    }
    if (_content.text.trim().isEmpty) {
      _showMessage('Write something first, then invert it.');
      return;
    }
    FocusScope.of(context).unfocus();
    await context.push('/invert/$id');
  }

  /// "Stress test": a demanding persona critiques the note and the user answers each critique.
  Future<void> _openStressTest() async {
    final id = await _savedNoteId();
    if (id == null || !mounted) {
      return;
    }
    if (_content.text.trim().isEmpty) {
      _showMessage('Write something first, then stress test it.');
      return;
    }
    FocusScope.of(context).unfocus();
    await context.push('/stress-test/$id');
  }

  Future<void> _stopIncubation() async {
    final id = _autosaver?.note?.id;
    if (id == null) {
      return;
    }
    try {
      final note = await ref.read(notesRepositoryProvider).stopIncubation(id);
      if (!mounted) {
        return;
      }
      setState(() => _incubation = note);
      ref.read(notesChangedProvider.notifier).changed();
      _showMessage('Incubation stopped. The layers so far stay in the note.');
    } catch (e) {
      if (e is! GuestLimitException && mounted) {
        _showMessage(ApiException.from(e).message);
      }
    }
  }

  /// The "Writing X-ray" switch in the menu: shows the heat map, or goes back to editing.
  void _toggleXray() {
    FocusScope.of(context).unfocus();
    _saveTelemetry();
    setState(() => _mode = _mode == _Mode.xray ? _Mode.edit : _Mode.xray);
  }

  Future<void> _clearXray() async {
    final id = _autosaver?.note?.id;
    setState(() => _tracker = WritingTracker(_content.text, now: ref.read(telemetryClockProvider)));
    if (id != null) {
      await _telemetry.delete(id);
    }
    if (mounted) {
      _showMessage('X-ray data cleared');
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  /// Runs an AI action on the selected text, or on the whole note when nothing is selected.
  /// [preset] skips the menu, for the quick actions. The result is previewed first; the note only
  /// changes when the user inserts or replaces it.
  Future<void> _openAi([AiOperation? preset]) async {
    final autosaver = _autosaver;
    if (autosaver == null) {
      return;
    }
    final selection = _preview ? null : _content.selection;
    final selectedText = selection != null && selection.isValid && !selection.isCollapsed
        ? selection.textInside(_content.text)
        : null;
    final hasSelection = selectedText != null && selectedText.trim().isNotEmpty;
    if (!hasSelection && _content.text.trim().isEmpty) {
      _showMessage('Write something first, then ask AI about it.');
      return;
    }

    final operation = preset ?? await showAiMenu(context, hasSelection: hasSelection);
    if (operation == null || !mounted) {
      return;
    }
    String? question;
    if (operation == AiOperation.ask) {
      question = await askQuestion(context);
      if (question == null) {
        return;
      }
    } else if (!hasSelection && !operation.producesAnswer) {
      if (!await confirmWholeNote(context, operation)) {
        return;
      }
    }

    // the server reads the note, so it has to be saved first
    await autosaver.flush();
    final noteId = autosaver.note?.id;
    if (!mounted) {
      return;
    }
    if (noteId == null) {
      _showMessage(autosaver.error ?? 'Save the note first.');
      return;
    }

    final repository = ref.read(aiRepositoryProvider);
    final decision = await showAiResult(
      context,
      operation: operation,
      request: () => repository.execute(
        operation: operation,
        noteId: noteId,
        selectedText: hasSelection ? selectedText : null,
        question: question,
      ),
    );
    if (decision == null || !mounted) {
      return;
    }
    // the sheet is modal, so the text cannot have changed while it was open
    _setContent(applyAiResult(_content.value, hasSelection ? selection : null, decision));
    if (_preview) {
      setState(() {});
    }
  }

  void _organize() {
    final autosaver = _autosaver;
    if (autosaver == null) {
      return;
    }
    FocusScope.of(context).unfocus();
    showOrganizeSheet(context, folderId: autosaver.folderId, tags: autosaver.tags, onChanged: autosaver.organize);
  }

  /// The note has to exist on the server before it can be starred, archived or trashed.
  Future<String?> _savedNoteId() async {
    final autosaver = _autosaver!;
    await autosaver.flush();
    final id = autosaver.note?.id;
    if (id == null && mounted) {
      _showMessage(autosaver.error ?? 'Write something first.');
    }
    return id;
  }

  Future<void> _toggleFavorite() async {
    final id = await _savedNoteId();
    if (id == null || !mounted) {
      return;
    }
    final favorite = !_favorite;
    setState(() => _favorite = favorite);
    try {
      await ref.read(notesRepositoryProvider).setFavorite(id, favorite);
    } catch (e) {
      if (mounted) {
        setState(() => _favorite = !favorite);
        _showMessage(ApiException.from(e).message);
      }
    }
  }

  Future<void> _archiveOrTrash({required bool trash}) async {
    final id = await _savedNoteId();
    if (id == null || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final title = _autosaver!.note!.title;
    try {
      final repository = ref.read(notesRepositoryProvider);
      trash ? await repository.moveToTrash(id) : await repository.setArchived(id, true);
    } catch (e) {
      _showMessage(ApiException.from(e).message);
      return;
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
    messenger.showSnackBar(SnackBar(content: Text(trash ? '"$title" moved to trash' : '"$title" archived')));
  }

  Future<void> _close() async {
    await _autosaver?.flush();
    await _saveTelemetry();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _telemetrySave?.cancel();
    _tracker?.pause();
    // a last save; the store survives the screen
    final tracker = _tracker;
    final id = _autosaver?.note?.id;
    if (tracker != null && id != null && tracker.hasChanges) {
      _telemetry.save(id, tracker.recorded);
    }
    _autosaver?.dispose();
    _title.dispose();
    _content.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  void _format(TextEditingValue Function(TextEditingValue) change) {
    _content.value = change(_content.value);
  }

  /// Asks which time the block is for, then puts the selection (or a placeholder) inside it.
  Future<void> _insertTimeBlock() async {
    final before = _content.value;
    final chosen = await showModalBottomSheet<NoteContext>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => const _TimeBlockPicker(),
    );
    if (chosen == null || !mounted) {
      return;
    }
    _setContent(insertContextBlock(before, chosen));
    _contentFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final autosaver = _autosaver;
    final colors = context.colors;
    final readOnly = ref.watch(guestReadOnlyProvider);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _close();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _close),
          titleSpacing: 0,
          title: autosaver == null
              ? null
              : ListenableBuilder(listenable: autosaver, builder: (context, _) => _SaveStatusLabel(autosaver)),
          actions: [
            if (autosaver != null && readOnly)
              IconButton(
                tooltip: 'Writing X-ray',
                isSelected: _mode == _Mode.xray,
                icon: const Icon(Icons.thermostat_rounded),
                onPressed: _toggleXray,
              ),
            if (autosaver != null && !readOnly) ...[
              IconButton(
                tooltip: _favorite ? 'Remove from favorites' : 'Add to favorites',
                icon: Icon(
                  _favorite ? Icons.star_rounded : Icons.star_border_rounded,
                  color: _favorite ? colors.favorite : null,
                ),
                onPressed: _toggleFavorite,
              ),
              SegmentedButton<_Mode>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: _Mode.edit, icon: Icon(Icons.edit_outlined, size: 18), tooltip: 'Edit'),
                  ButtonSegment(
                    value: _Mode.preview,
                    icon: Icon(Icons.visibility_outlined, size: 18),
                    tooltip: 'Preview',
                  ),
                ],
                // the X-ray is switched on from the menu; then neither side is selected
                emptySelectionAllowed: true,
                selected: {if (_mode != _Mode.xray) _mode},
                onSelectionChanged: (selection) {
                  if (selection.isEmpty) {
                    return;
                  }
                  FocusScope.of(context).unfocus();
                  _saveTelemetry();
                  setState(() => _mode = selection.first);
                },
              ),
              PopupMenuButton<String>(
                tooltip: 'More options',
                // wide enough for "Writing X-ray" and its switch on one line
                constraints: const BoxConstraints(minWidth: 264),
                onSelected: (action) => switch (action) {
                  'xray' => _toggleXray(),
                  'incubate' => _startIncubation(),
                  'invert' => _openInversion(),
                  'stress' => _openStressTest(),
                  'share' => _share(),
                  'stop-incubation' => _stopIncubation(),
                  _ => _archiveOrTrash(trash: action == 'trash'),
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'xray',
                    child: ListTile(
                      leading: const Icon(Icons.thermostat_rounded),
                      title: const Text('Writing X-ray', maxLines: 1, softWrap: false),
                      // shows the state; the whole row is the switch
                      trailing: IgnorePointer(
                        child: Switch(value: _mode == _Mode.xray, onChanged: (_) {}),
                      ),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'invert',
                    child: ListTile(leading: Icon(Icons.flip_outlined), title: Text('Opposite universe')),
                  ),
                  const PopupMenuItem(
                    value: 'stress',
                    child: ListTile(leading: Icon(Icons.gavel_rounded), title: Text('Stress test')),
                  ),
                  if (_incubation?.incubationStage == null)
                    const PopupMenuItem(
                      value: 'incubate',
                      child: ListTile(leading: Icon(Icons.egg_outlined), title: Text('Incubate (3 days)')),
                    )
                  else if (_incubation!.isIncubating)
                    const PopupMenuItem(
                      value: 'stop-incubation',
                      child: ListTile(leading: Icon(Icons.egg_alt_outlined), title: Text('Stop incubation')),
                    ),
                  const PopupMenuItem(
                    value: 'share',
                    child: ListTile(leading: Icon(Icons.ios_share_rounded), title: Text('Share')),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'archive',
                    child: ListTile(leading: Icon(Icons.archive_outlined), title: Text('Archive')),
                  ),
                  const PopupMenuItem(
                    value: 'trash',
                    child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Move to trash')),
                  ),
                ],
              ),
            ],
          ],
        ),
        backgroundColor: colors.surface,
        body: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loadError != null) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(24), child: Text(_loadError!)),
      );
    }
    if (_autosaver == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // a failed save gets a full-width strip, so the retry button is never squeezed by the top bar actions
          _SaveErrorStrip(_autosaver!),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _title,
                    readOnly: _preview,
                    autofocus: widget.noteId == null,
                    maxLength: 200,
                    style: theme.textTheme.headlineSmall,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'Title',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      counterText: '',
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: _autosaver!,
                    builder: (context, _) =>
                        _OrganizeBar(autosaver: _autosaver!, onTap: _readOnly ? _promptTrialEnded : _organize),
                  ),
                  if (_incubation case final note? when note.incubationStage != null)
                    IncubationStrip(note: note, now: DateTime.now()),
                  const Divider(height: 1),
                  Expanded(
                    child: _mode == _Mode.xray
                        ? WritingXray(lines: _tracker?.lines ?? const [], onClear: _clearXray)
                        : _preview
                        ? (_content.text.trim().isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Text('Nothing to preview yet.', style: theme.textTheme.bodyMedium),
                                )
                              : ContextMarkdown(data: _content.text, padding: const EdgeInsets.symmetric(vertical: 16)))
                        : TextField(
                            controller: _content,
                            focusNode: _contentFocus,
                            expands: true,
                            maxLines: null,
                            keyboardType: TextInputType.multiline,
                            textAlignVertical: TextAlignVertical.top,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              hintText: 'Write in Markdown…\n\n# Heading\n- list item\n**bold** *italic*',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          // while writing: formatting tools above the keyboard; otherwise the AI panel
          ListenableBuilder(
            listenable: _contentFocus,
            builder: (context, _) => _contentFocus.hasFocus && !_preview
                ? _MarkdownToolbar(onFormat: _format, onTimeBlock: _insertTimeBlock, onAi: _openAi)
                : _AiPanel(onAction: _readOnly ? ([_]) => _promptTrialEnded() : _openAi),
          ),
        ],
      ),
    );
  }
}

/// A floating pill above the keyboard with formatting buttons and the AI button.
class _MarkdownToolbar extends StatelessWidget {
  const _MarkdownToolbar({required this.onFormat, required this.onTimeBlock, required this.onAi});

  final void Function(TextEditingValue Function(TextEditingValue)) onFormat;
  final VoidCallback onTimeBlock;
  final VoidCallback onAi;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget tool(String tooltip, Widget icon, TextEditingValue Function(TextEditingValue) change) =>
        IconButton(tooltip: tooltip, icon: icon, color: colors.textPrimary, onPressed: () => onFormat(change));
    Widget letter(String text, {FontWeight weight = FontWeight.w800, FontStyle? style}) => Text(
      text,
      style: TextStyle(fontSize: 18, fontWeight: weight, fontStyle: style, color: colors.textPrimary),
    );
    // taps here count as taps inside the text field, so it keeps its focus and selection
    return TextFieldTapRegion(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.xxs, AppSpacing.sm, AppSpacing.xs),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: colors.border),
            boxShadow: Theme.of(context).brightness == Brightness.light ? AppShadows.soft : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: AppSpacing.xxs),
                  child: Row(
                    children: [
                      tool('Heading', letter('#'), (v) => toggleLinePrefix(v, '# ')),
                      tool('Bold', letter('B'), (v) => wrapSelection(v, '**')),
                      tool(
                        'Italic',
                        letter('I', weight: FontWeight.w500, style: FontStyle.italic),
                        (v) => wrapSelection(v, '*'),
                      ),
                      tool(
                        'Bulleted list',
                        const Icon(Icons.format_list_bulleted_rounded),
                        (v) => toggleLinePrefix(v, '- '),
                      ),
                      tool('Code', const Icon(Icons.code_rounded), toggleCode),
                      IconButton(
                        tooltip: 'Insert smart time block',
                        icon: const Icon(Icons.schedule_rounded),
                        color: colors.textPrimary,
                        onPressed: onTimeBlock,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(5),
                child: Tooltip(
                  message: 'AI',
                  child: Material(
                    color: colors.primary,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: onAi,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            Icon(Icons.auto_awesome, size: 18, color: colors.onPrimary),
                            const SizedBox(width: 6),
                            Text(
                              'AI',
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: colors.onPrimary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quick AI actions under the note, and a button for the full list.
class _AiPanel extends StatelessWidget {
  const _AiPanel({required this.onAction});

  final void Function([AiOperation? preset]) onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget quick(IconData icon, String label, AiOperation? operation) => Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: () => onAction(operation),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: colors.primaryText),
              const SizedBox(height: 4),
              Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.textPrimary)),
            ],
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(color: colors.primaryLight, borderRadius: BorderRadius.circular(AppRadius.md)),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                quick(Icons.short_text, 'Summarize', AiOperation.summarize),
                quick(Icons.autorenew, 'Rewrite', AiOperation.rewrite),
                quick(Icons.school_outlined, 'Explain', AiOperation.explain),
                quick(Icons.more_horiz, 'More', null),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.icon(
            onPressed: () => onAction(),
            icon: const Icon(Icons.auto_awesome, size: 20),
            label: const Text('Edit with AI'),
          ),
        ],
      ),
    );
  }
}

/// Shows the note's folder and tags; tapping opens the picker.
class _OrganizeBar extends ConsumerWidget {
  const _OrganizeBar({required this.autosaver, required this.onTap});

  final NoteAutosaver autosaver;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folderId = autosaver.folderId;
    final folders = ref.watch(foldersProvider).value ?? const [];
    final folderName = folderId == null
        ? 'No folder'
        : folders.where((f) => f.id == folderId).map((f) => f.name).firstOrNull ?? 'Folder';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          ActionChip(
            avatar: Icon(folderId == null ? Icons.folder_off_outlined : Icons.folder_outlined, size: 18),
            label: Text(folderName),
            onPressed: onTap,
          ),
          for (final tag in autosaver.tags) ActionChip(label: Text('#${tag.name}'), onPressed: onTap),
          ActionChip(
            avatar: const Icon(Icons.label_outline, size: 18),
            label: Text(autosaver.tags.isEmpty ? 'Add tags' : 'Edit tags'),
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}

class _SaveStatusLabel extends StatelessWidget {
  const _SaveStatusLabel(this.autosaver);

  final NoteAutosaver autosaver;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final style = theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary);
    return switch (autosaver.status) {
      SaveStatus.idle => const SizedBox.shrink(),
      SaveStatus.pending || SaveStatus.saving => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 12,
            child: CircularProgressIndicator(strokeWidth: 1.5, color: colors.textSecondary),
          ),
          const SizedBox(width: 6),
          Text('Saving…', style: style),
        ],
      ),
      SaveStatus.saved => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 16, color: colors.textDisabled),
          const SizedBox(width: 4),
          Text('Saved', style: style),
        ],
      ),
      SaveStatus.failed => const SizedBox.shrink(),
    };
  }
}

/// Shown under the top bar while the last save failed; tapping it saves again.
class _SaveErrorStrip extends StatelessWidget {
  const _SaveErrorStrip(this.autosaver);

  final NoteAutosaver autosaver;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: autosaver,
      builder: (context, _) {
        if (autosaver.status != SaveStatus.failed) {
          return const SizedBox.shrink();
        }
        final colors = context.colors;
        return Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xs),
          child: Material(
            color: colors.primaryLight,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: autosaver.flush,
              child: SizedBox(
                height: 36,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_off_rounded, size: 16, color: colors.primaryText),
                    const SizedBox(width: 6),
                    Text(
                      "Couldn't save · Retry",
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.primaryText),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// "Insert smart time block": which time of day or week the new block is for.
class _TimeBlockPicker extends StatelessWidget {
  const _TimeBlockPicker();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Insert smart time block', style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'In preview, the block is open only at this time; otherwise it is folded.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final option in NoteContext.values)
              ListTile(
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: colors.primaryLight,
                  child: Icon(contextIcon(option), size: 18, color: colors.onPrimaryLight),
                ),
                title: Text(option.label),
                subtitle: Text(option.hours),
                onTap: () => Navigator.of(context).pop(option),
              ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ),
      ),
    );
  }
}

/// What the note screen shows: the text to edit, the rendered note, or the writing X-ray.
enum _Mode { edit, preview, xray }

/// While Vori writes the first incubation layer.
class _Incubating extends StatelessWidget {
  const _Incubating();

  @override
  Widget build(BuildContext context) => Dialog(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FoxMascot(pose: FoxPose(lookY: -0.3), size: 96),
          const SizedBox(height: AppSpacing.md),
          Text('Vori is thinking about your idea…', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Day 1: the problem and who it is for.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          const LinearProgressIndicator(),
        ],
      ),
    ),
  );
}
