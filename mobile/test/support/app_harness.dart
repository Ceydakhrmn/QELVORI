import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/ai/data/ai_repository.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/ghost_notes/data/ghost_repository.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';
import 'package:qelvori/features/search/data/search_repository.dart';

import 'fakes.dart';

/// Starts the app signed in, with every repository replaced by an in-memory fake.
Future<void> pumpSignedInApp(
  WidgetTester tester, {
  required FakeNotesRepository notes,
  FakeFoldersRepository? folders,
  FakeTagsRepository? tags,
  FakeSearchRepository? search,
  FakeAiRepository? ai,
  FakeGhostRepository? ghosts,
  List overrides = const [],
}) async {
  // a phone-sized screen
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedIn: testUser)),
        notesRepositoryProvider.overrideWithValue(notes),
        foldersRepositoryProvider.overrideWithValue(folders ?? FakeFoldersRepository()),
        tagsRepositoryProvider.overrideWithValue(tags ?? FakeTagsRepository()),
        searchRepositoryProvider.overrideWithValue(search ?? FakeSearchRepository()),
        aiRepositoryProvider.overrideWithValue(ai ?? FakeAiRepository()),
        ghostRepositoryProvider.overrideWithValue(ghosts ?? FakeGhostRepository(notes: notes)),
        ...overrides,
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Switches to a tab of the bottom bar: Home, Knowledge, Favorites or Profile.
Future<void> goToTab(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await tester.pumpAndSettle();
}

Future<void> openTrash(WidgetTester tester) async {
  await goToTab(tester, 'Profile');
  await tester.tap(find.text('Trash'));
  await tester.pumpAndSettle();
}

/// Taps something that may be below the visible part of a list.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The screen's main vertical list (not the horizontal strips inside it).
Finder get mainScrollable =>
    find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

/// Scrolls the current screen until [finder] is on screen.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: mainScrollable);
  await tester.pumpAndSettle();
}

/// Scrolls to a note card and opens it.
Future<void> openNoteCard(WidgetTester tester, String title) async {
  await scrollTo(tester, find.text(title));
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

/// Turns on the device's "reduce motion" setting for this test. Vori then keeps still: no blinking,
/// breathing or tapping paw, so pumpAndSettle can settle while a text field it reads along has focus.
void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}
