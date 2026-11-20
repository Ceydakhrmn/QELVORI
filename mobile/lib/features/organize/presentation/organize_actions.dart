import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../domain/folder.dart';
import 'dialogs.dart';
import 'organize_controllers.dart';
import '../../guest/domain/guest_limits.dart';
import '../../guest/presentation/guest_quota.dart';

/// Creating, renaming and deleting folders and tags, with the dialogs and error messages around it.
class OrganizeActions {
  const OrganizeActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  Future<T?> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      // a guest limit already opened the upgrade prompt
      if (context.mounted && e is! GuestLimitException) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
      }
      return null;
    }
  }

  void _notesChanged() => ref.read(notesChangedProvider.notifier).changed();

  Future<Folder?> createFolder() async {
    if (await guestAtLimit(ref, GuestFeature.folders) || !context.mounted) {
      return null;
    }
    final name = await askName(context, title: 'New folder', action: 'Create', maxLength: folderNameMaxLength);
    if (name == null || !context.mounted) {
      return null;
    }
    return _run(() => ref.read(foldersProvider.notifier).create(name));
  }

  Future<Folder?> renameFolder(Folder folder) async {
    final name = await askName(context, title: 'Rename folder', initial: folder.name, maxLength: folderNameMaxLength);
    if (name == null || name == folder.name || !context.mounted) {
      return null;
    }
    return _run(() => ref.read(foldersProvider.notifier).rename(folder, name));
  }

  /// Returns whether the folder was deleted.
  Future<bool> deleteFolder(Folder folder) async {
    final confirmed = await confirm(
      context,
      title: 'Delete "${folder.name}"?',
      message: 'The notes in this folder are kept; they just will not be in a folder any more.',
      action: 'Delete',
    );
    if (!confirmed || !context.mounted) {
      return false;
    }
    final deleted = await _run(() async {
      await ref.read(foldersProvider.notifier).delete(folder);
      return true;
    });
    if (deleted ?? false) {
      _notesChanged();
    }
    return deleted ?? false;
  }

  Future<NoteTag?> createTag() async {
    final name = await askName(context, title: 'New tag', action: 'Create', maxLength: tagNameMaxLength);
    if (name == null || !context.mounted) {
      return null;
    }
    return _run(() => ref.read(tagsProvider.notifier).create(name));
  }

  Future<NoteTag?> renameTag(NoteTag tag) async {
    final name = await askName(context, title: 'Rename tag', initial: tag.name, maxLength: tagNameMaxLength);
    if (name == null || name == tag.name || !context.mounted) {
      return null;
    }
    final renamed = await _run(() => ref.read(tagsProvider.notifier).rename(tag, name));
    if (renamed != null) {
      _notesChanged();
    }
    return renamed;
  }

  /// Returns whether the tag was deleted.
  Future<bool> deleteTag(NoteTag tag) async {
    final confirmed = await confirm(
      context,
      title: 'Delete "${tag.name}"?',
      message: 'The tag is removed from every note that has it. The notes themselves are kept.',
      action: 'Delete',
    );
    if (!confirmed || !context.mounted) {
      return false;
    }
    final deleted = await _run(() async {
      await ref.read(tagsProvider.notifier).delete(tag);
      return true;
    });
    if (deleted ?? false) {
      _notesChanged();
    }
    return deleted ?? false;
  }
}
