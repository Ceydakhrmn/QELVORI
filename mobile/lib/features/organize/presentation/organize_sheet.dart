import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../notes/domain/note.dart';
import '../domain/folder.dart';
import 'dialogs.dart';
import 'organize_controllers.dart';
import '../../guest/domain/guest_limits.dart';
import '../../guest/presentation/guest_quota.dart';

typedef OrganizeChanged = void Function({required String? folderId, required List<NoteTag> tags});

/// Picks a note's folder and tags. Every change is passed to [onChanged] right away.
Future<void> showOrganizeSheet(
  BuildContext context, {
  required String? folderId,
  required List<NoteTag> tags,
  required OrganizeChanged onChanged,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _OrganizeSheet(folderId: folderId, tags: tags, onChanged: onChanged),
);

class _OrganizeSheet extends ConsumerStatefulWidget {
  const _OrganizeSheet({required this.folderId, required this.tags, required this.onChanged});

  final String? folderId;
  final List<NoteTag> tags;
  final OrganizeChanged onChanged;

  @override
  ConsumerState<_OrganizeSheet> createState() => _OrganizeSheetState();
}

class _OrganizeSheetState extends ConsumerState<_OrganizeSheet> {
  late String? _folderId = widget.folderId;
  late List<NoteTag> _tags = List.of(widget.tags);

  void _update({required String? folderId, required List<NoteTag> tags}) {
    setState(() {
      _folderId = folderId;
      _tags = tags;
    });
    widget.onChanged(folderId: folderId, tags: tags);
  }

  void _toggleTag(NoteTag tag) {
    final selected = _tags.any((t) => t.id == tag.id);
    _update(
      folderId: _folderId,
      tags: selected
          ? [
              for (final t in _tags)
                if (t.id != tag.id) t,
            ]
          : [..._tags, tag],
    );
  }

  void _showError(Object error) {
    // a guest limit already opened the upgrade prompt
    if (error is GuestLimitException) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiException.from(error).message)));
  }

  Future<void> _newFolder() async {
    if (await guestAtLimit(ref, GuestFeature.folders) || !mounted) {
      return;
    }
    final name = await askName(context, title: 'New folder', action: 'Create', maxLength: folderNameMaxLength);
    if (name == null || !mounted) {
      return;
    }
    try {
      final folder = await ref.read(foldersProvider.notifier).create(name);
      _update(folderId: folder.id, tags: _tags);
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _newTag() async {
    final name = await askName(context, title: 'New tag', action: 'Create', maxLength: tagNameMaxLength);
    if (name == null || !mounted) {
      return;
    }
    try {
      final tag = await ref.read(tagsProvider.notifier).create(name);
      _update(folderId: _folderId, tags: [..._tags, tag]);
    } catch (e) {
      _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final folders = ref.watch(foldersProvider);
    final tags = ref.watch(tagsProvider);

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    Widget loadingOrError<T>(AsyncValue<List<T>> value, VoidCallback onRetry, Widget Function(List<T>) build) =>
        value.when(
          loading: () => const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator()),
          error: (error, _) => Row(
            children: [
              Expanded(child: Text(ApiException.from(error).message)),
              TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
          data: build,
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heading('Folder'),
            loadingOrError<Folder>(
              folders,
              () => ref.invalidate(foldersProvider),
              (list) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('No folder'),
                    selected: _folderId == null,
                    onSelected: (_) => _update(folderId: null, tags: _tags),
                  ),
                  for (final folder in list)
                    ChoiceChip(
                      label: Text(folder.name),
                      selected: _folderId == folder.id,
                      onSelected: (_) => _update(folderId: folder.id, tags: _tags),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: const Text('New folder'),
                    onPressed: _newFolder,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            heading('Tags'),
            loadingOrError<NoteTag>(
              tags,
              () => ref.invalidate(tagsProvider),
              (list) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in list)
                    FilterChip(
                      label: Text(tag.name),
                      selected: _tags.any((t) => t.id == tag.id),
                      onSelected: (_) => _toggleTag(tag),
                    ),
                  ActionChip(avatar: const Icon(Icons.add, size: 18), label: const Text('New tag'), onPressed: _newTag),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
            ),
          ],
        ),
      ),
    );
  }
}
