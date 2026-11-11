import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/notes_view.dart';
import 'notes_list_controller.dart';

/// Opens a note in the editor (or a new one, placed in [startIn]'s folder or tag) and reloads
/// every list afterwards, since the editor saves on its own.
Future<void> openNote(BuildContext context, WidgetRef ref, {String? id, NotesView? startIn}) async {
  await context.push(id == null ? '/note/new' : '/note/$id', extra: startIn);
  ref.read(notesChangedProvider.notifier).changed();
}
