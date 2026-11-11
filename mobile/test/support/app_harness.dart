import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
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
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedIn: testUser)),
        notesRepositoryProvider.overrideWithValue(notes),
        foldersRepositoryProvider.overrideWithValue(folders ?? FakeFoldersRepository()),
        tagsRepositoryProvider.overrideWithValue(tags ?? FakeTagsRepository()),
        searchRepositoryProvider.overrideWithValue(search ?? FakeSearchRepository()),
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openDrawer(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
}
