import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notes/domain/note.dart';
import '../data/folders_repository.dart';
import '../data/tags_repository.dart';
import '../domain/folder.dart';

int _byName(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());

/// The user's folders, sorted by name.
class FoldersController extends AsyncNotifier<List<Folder>> {
  @override
  Future<List<Folder>> build() async => _sorted(await ref.read(foldersRepositoryProvider).list());

  Future<Folder> create(String name) async {
    final folder = await ref.read(foldersRepositoryProvider).create(name);
    state = AsyncData(_sorted([...?state.value, folder]));
    return folder;
  }

  Future<Folder> rename(Folder folder, String name) async {
    final renamed = await ref.read(foldersRepositoryProvider).rename(folder, name);
    state = AsyncData(_sorted([for (final f in state.value ?? const <Folder>[]) f.id == folder.id ? renamed : f]));
    return renamed;
  }

  Future<void> delete(Folder folder) async {
    await ref.read(foldersRepositoryProvider).delete(folder.id);
    state = AsyncData([
      for (final f in state.value ?? const <Folder>[])
        if (f.id != folder.id) f,
    ]);
  }

  List<Folder> _sorted(List<Folder> folders) => folders..sort((a, b) => _byName(a.name, b.name));
}

/// The user's tags, sorted by name.
class TagsController extends AsyncNotifier<List<NoteTag>> {
  @override
  Future<List<NoteTag>> build() async => _sorted(await ref.read(tagsRepositoryProvider).list());

  Future<NoteTag> create(String name) async {
    final tag = await ref.read(tagsRepositoryProvider).create(name);
    state = AsyncData(_sorted([...?state.value, tag]));
    return tag;
  }

  Future<NoteTag> rename(NoteTag tag, String name) async {
    final renamed = await ref.read(tagsRepositoryProvider).rename(tag.id, name);
    state = AsyncData(_sorted([for (final t in state.value ?? const <NoteTag>[]) t.id == tag.id ? renamed : t]));
    return renamed;
  }

  Future<void> delete(NoteTag tag) async {
    await ref.read(tagsRepositoryProvider).delete(tag.id);
    state = AsyncData([
      for (final t in state.value ?? const <NoteTag>[])
        if (t.id != tag.id) t,
    ]);
  }

  List<NoteTag> _sorted(List<NoteTag> tags) => tags..sort((a, b) => _byName(a.name, b.name));
}

final foldersProvider = AsyncNotifierProvider<FoldersController, List<Folder>>(FoldersController.new);
final tagsProvider = AsyncNotifierProvider<TagsController, List<NoteTag>>(TagsController.new);
