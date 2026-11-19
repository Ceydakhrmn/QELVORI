import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

void main() {
  testWidgets('Profile opens statistics with real counts', (tester) async {
    final now = DateTime.now();
    final notes = FakeNotesRepository([
      testNote(id: 'a', title: 'Today', favorite: true, createdAt: now),
      testNote(id: 'b', title: 'Also today', createdAt: now),
      testNote(id: 'c', title: 'Old', createdAt: now.subtract(const Duration(days: 200))),
      testNote(id: 'd', title: 'Archived', archived: true, createdAt: now.subtract(const Duration(days: 1))),
    ]);
    await pumpSignedInApp(tester, notes: notes);

    await goToTab(tester, 'Profile');
    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Notes: 3'), findsOneWidget);
    expect(find.bySemanticsLabel('Favorites: 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Archived: 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Folders: 0'), findsOneWidget);
    expect(find.text('3 new'), findsOneWidget);
    expect(find.text('2-day streak'), findsOneWidget);
    expect(find.bySemanticsLabel('3 notes in the last 16 weeks'), findsOneWidget);
  });

  testWidgets('shows a retry button when loading fails', (tester) async {
    final notes = FakeNotesRepository([testNote()]);
    await pumpSignedInApp(tester, notes: notes);
    await goToTab(tester, 'Profile');

    notes.failNext = true;
    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load your statistics.'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Notes: 1'), findsOneWidget);
  });
}
