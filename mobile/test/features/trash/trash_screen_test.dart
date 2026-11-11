import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

Future<FakeNotesRepository> _openTrash(WidgetTester tester, List<String> trashed) async {
  final notes = FakeNotesRepository(
    [testNote(id: 'keep', title: 'Active note')],
    [
      for (final title in trashed)
        testNote(id: title, title: title, deletedAt: DateTime.now().subtract(const Duration(hours: 2))),
    ],
  );
  await pumpSignedInApp(tester, notes: notes);
  await openDrawer(tester);
  await tester.tap(find.text('Trash'));
  await tester.pumpAndSettle();
  return notes;
}

void main() {
  testWidgets('lists trashed notes with when they were deleted', (tester) async {
    await _openTrash(tester, ['Old idea']);

    expect(find.widgetWithText(AppBar, 'Trash'), findsOneWidget);
    expect(find.text('Old idea'), findsOneWidget);
    expect(find.text('Deleted 2 h ago'), findsOneWidget);
    expect(find.text('Notes in the trash are deleted for good after 30 days.'), findsOneWidget);
  });

  testWidgets('restoring a note brings it back to the list', (tester) async {
    final notes = await _openTrash(tester, ['Old idea']);

    await tester.tap(find.byTooltip('Restore'));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('restore:Old idea'));
    expect(find.text('The trash is empty'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Old idea'), findsOneWidget);
    expect(find.text('Active note'), findsOneWidget);
  });

  testWidgets('deleting for good asks first', (tester) async {
    final notes = await _openTrash(tester, ['Old idea']);

    await tester.tap(find.byTooltip('Delete for good'));
    await tester.pumpAndSettle();
    expect(find.text('Delete "Old idea" for good?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(notes.calls, isNot(contains('deleteForever:Old idea')));

    await tester.tap(find.byTooltip('Delete for good'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(notes.calls, contains('deleteForever:Old idea'));
    expect(find.text('The trash is empty'), findsOneWidget);
  });

  testWidgets('empties the trash after confirming', (tester) async {
    final notes = await _openTrash(tester, ['One', 'Two']);

    await tester.tap(find.text('Empty trash'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Empty trash'));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('emptyTrash'));
    expect(find.text('The trash is empty'), findsOneWidget);
    expect(find.text('Empty trash'), findsNothing);
  });
}
