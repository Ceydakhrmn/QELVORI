import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/notes_list_controller.dart';

/// Asks the server for incubation layers that came due while it was off: the server is not always
/// running, so the app nudges it when the notes are loaded. Each note is asked about once per app
/// session; the server adds a layer only when it is really due.
class IncubationRunner {
  IncubationRunner(this._ref, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Ref _ref;
  final DateTime Function() _now;
  final _asked = <String>{};

  Future<void> runDue(List<Note> notes) async {
    var added = false;
    for (final note in notes) {
      if (!note.incubationDueAt(_now()) || !_asked.add(note.id)) {
        continue;
      }
      try {
        final after = await _ref.read(notesRepositoryProvider).incubateStep(note.id);
        if ((after.incubationStage ?? 0) > (note.incubationStage ?? 0)) {
          added = true;
        }
      } catch (_) {
        // over the AI limit, no AI, offline: the hourly job on the server tries again
      }
    }
    if (added) {
      _ref.read(notesChangedProvider.notifier).changed();
    }
  }
}

final incubationRunnerProvider = Provider<IncubationRunner>((ref) => IncubationRunner(ref));
