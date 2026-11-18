import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notes/data/notes_repository.dart';
import '../../notes/domain/notes_view.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../../organize/presentation/organize_controllers.dart';

/// How many weeks the activity heatmap covers.
const heatmapWeeks = 16;

class NoteStatistics {
  const NoteStatistics({
    required this.notes,
    required this.archived,
    required this.favorites,
    required this.folders,
    required this.perDay,
    required this.today,
  });

  final int notes;
  final int archived;
  final int favorites;
  final int folders;

  /// Notes created on each day, keyed by local midnight.
  final Map<DateTime, int> perDay;
  final DateTime today;

  int createdOn(DateTime day) => perDay[day] ?? 0;

  /// The last seven days, oldest first, ending today.
  List<DateTime> get week => [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];

  int get createdThisWeek => week.fold(0, (sum, day) => sum + createdOn(day));

  /// Days in a row, ending today or yesterday, with at least one new note.
  int get streak {
    var day = createdOn(today) > 0 ? today : today.subtract(const Duration(days: 1));
    var count = 0;
    while (createdOn(day) > 0) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }
}

DateTime _midnight(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

final statisticsProvider = FutureProvider.autoDispose<NoteStatistics>((ref) async {
  ref.watch(notesChangedProvider);
  final notes = ref.read(notesRepositoryProvider);
  final today = _midnight(DateTime.now());
  // The heatmap starts on the Monday heatmapWeeks - 1 weeks before this week's Monday.
  final since = today.subtract(Duration(days: today.weekday - 1 + (heatmapWeeks - 1) * 7));
  final results = await Future.wait([
    notes.count(NotesView.all),
    notes.count(NotesView.archive),
    notes.count(NotesView.favorites),
    notes.createdSince(since),
    notes.createdSince(since, view: NotesView.archive),
  ]);
  final folders = await ref.watch(foldersProvider.future);
  final perDay = <DateTime, int>{};
  for (final created in [...results[3] as List<DateTime>, ...results[4] as List<DateTime>]) {
    final day = _midnight(created);
    perDay[day] = (perDay[day] ?? 0) + 1;
  }
  return NoteStatistics(
    notes: results[0] as int,
    archived: results[1] as int,
    favorites: results[2] as int,
    folders: folders.length,
    perDay: perDay,
    today: today,
  );
});
