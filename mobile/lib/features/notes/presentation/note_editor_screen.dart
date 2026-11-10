import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:markdown_widget/markdown_widget.dart';

import '../../../core/network/api_exception.dart';
import '../data/notes_repository.dart';
import '../domain/note.dart';
import 'note_autosaver.dart';

/// Writes and edits a note in Markdown. Changes are saved automatically.
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, this.noteId});

  /// `null` for a new note.
  final String? noteId;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  NoteAutosaver? _autosaver;
  String? _loadError;
  bool _preview = false;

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
    final autosaver = NoteAutosaver(repository: repository, note: note);
    _title.addListener(_onChanged);
    _content.addListener(_onChanged);
    setState(() => _autosaver = autosaver);
  }

  void _onChanged() => _autosaver?.changed(title: _title.text, content: _content.text);

  Future<void> _close() async {
    await _autosaver?.flush();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _autosaver?.dispose();
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final autosaver = _autosaver;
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
          title: autosaver == null
              ? null
              : ListenableBuilder(listenable: autosaver, builder: (context, _) => _SaveStatusLabel(autosaver)),
          actions: [
            if (autosaver != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, icon: Icon(Icons.edit_outlined), tooltip: 'Edit'),
                    ButtonSegment(value: true, icon: Icon(Icons.visibility_outlined), tooltip: 'Preview'),
                  ],
                  selected: {_preview},
                  onSelectionChanged: (selection) {
                    FocusScope.of(context).unfocus();
                    setState(() => _preview = selection.first);
                  },
                ),
              ),
          ],
        ),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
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
              decoration: const InputDecoration(hintText: 'Title', border: InputBorder.none, counterText: ''),
            ),
            const Divider(height: 1),
            Expanded(
              child: _preview
                  ? (_content.text.trim().isEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text('Nothing to preview yet.', style: theme.textTheme.bodyMedium),
                          )
                        : MarkdownWidget(data: _content.text, padding: const EdgeInsets.symmetric(vertical: 16)))
                  : TextField(
                      controller: _content,
                      expands: true,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      textAlignVertical: TextAlignVertical.top,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                      decoration: const InputDecoration(
                        hintText: 'Write in Markdown…\n\n# Heading\n- list item\n**bold** *italic*',
                        border: InputBorder.none,
                      ),
                    ),
            ),
          ],
        ),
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
    final style = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return switch (autosaver.status) {
      SaveStatus.idle => const SizedBox.shrink(),
      SaveStatus.pending || SaveStatus.saving => Text('Saving…', style: style),
      SaveStatus.saved => Text('Saved', style: style),
      SaveStatus.failed => TextButton.icon(
        onPressed: autosaver.flush,
        icon: Icon(Icons.error_outline, color: theme.colorScheme.error, size: 18),
        label: Text("Couldn't save · Retry", style: TextStyle(color: theme.colorScheme.error)),
      ),
    };
  }
}
