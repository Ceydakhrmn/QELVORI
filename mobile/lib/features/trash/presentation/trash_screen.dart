import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/relative_time.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../../organize/presentation/dialogs.dart';
import '../../telemetry/data/telemetry_store.dart';

class TrashController extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() => ref.read(notesRepositoryProvider).listTrash();

  Future<void> restore(Note note) async {
    await _remove(note, () => ref.read(notesRepositoryProvider).restore(note.id));
    ref.read(notesChangedProvider.notifier).changed();
  }

  /// A note deleted for good takes its writing X-ray with it.
  Future<void> deleteForever(Note note) async {
    await _remove(note, () => ref.read(notesRepositoryProvider).deleteForever(note.id));
    await ref.read(telemetryStoreProvider).delete(note.id);
  }

  Future<void> empty() async {
    final ids = [for (final note in state.value ?? const <Note>[]) note.id];
    await ref.read(notesRepositoryProvider).emptyTrash();
    state = const AsyncData([]);
    await ref.read(telemetryStoreProvider).deleteAll(ids);
  }

  Future<void> _remove(Note note, Future<void> Function() request) async {
    await request();
    state = AsyncData([
      for (final n in state.value ?? const <Note>[])
        if (n.id != note.id) n,
    ]);
  }
}

final trashProvider = AsyncNotifierProvider.autoDispose<TrashController, List<Note>>(TrashController.new);

class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  Future<void> _run(BuildContext context, Future<void> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
    }
  }

  Future<void> _deleteForever(BuildContext context, WidgetRef ref, Note note) async {
    final confirmed = await confirm(
      context,
      title: 'Delete "${note.title}" for good?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (confirmed && context.mounted) {
      await _run(context, () => ref.read(trashProvider.notifier).deleteForever(note), '"${note.title}" deleted');
    }
  }

  Future<void> _empty(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirm(
      context,
      title: 'Empty the trash?',
      message: 'Every note in the trash is deleted for good. This cannot be undone.',
      action: 'Empty trash',
    );
    if (confirmed && context.mounted) {
      await _run(context, () => ref.read(trashProvider.notifier).empty(), 'Trash emptied');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trash = ref.watch(trashProvider);
    final hasNotes = trash.value?.isNotEmpty ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trash'),
        actions: [if (hasNotes) TextButton(onPressed: () => _empty(context, ref), child: const Text('Empty trash'))],
      ),
      body: trash.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(ApiException.from(error).message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                OutlinedButton(onPressed: () => ref.invalidate(trashProvider), child: const Text('Try again')),
              ],
            ),
          ),
        ),
        data: (notes) => RefreshIndicator(
          onRefresh: () => ref.refresh(trashProvider.future),
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Text(
                  'Notes in the trash are deleted for good after 30 days.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (notes.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Column(
                    children: [Icon(Icons.delete_outline, size: 64), SizedBox(height: 16), Text('The trash is empty')],
                  ),
                ),
              for (final note in notes)
                ListTile(
                  title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('Deleted ${relativeTime(note.deletedAt ?? note.updatedAt)}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Restore',
                        icon: const Icon(Icons.restore),
                        onPressed: () => _run(
                          context,
                          () => ref.read(trashProvider.notifier).restore(note),
                          '"${note.title}" restored',
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete for good',
                        icon: const Icon(Icons.delete_forever_outlined),
                        onPressed: () => _deleteForever(context, ref, note),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
