import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/auth/presentation/mascot/fox_gaze.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

Future<void> _pumpLogin(WidgetTester tester) async {
  // still: no blinking or tapping paw to wait for
  reduceMotion(tester);
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        notesRepositoryProvider.overrideWithValue(FakeNotesRepository()),
        foldersRepositoryProvider.overrideWithValue(FakeFoldersRepository()),
        tagsRepositoryProvider.overrideWithValue(FakeTagsRepository()),
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _pupils => find.image(const AssetImage('assets/images/fox/fox_pupil.png'));

/// Where the left and right pupils are now.
List<Offset> _pupilsAt(WidgetTester tester) => [tester.getTopLeft(_pupils.at(0)), tester.getTopLeft(_pupils.at(1))];

void main() {
  test('a pupil turns toward the pointer and never further than the limit', () {
    const eye = Offset(100, 100);
    expect(pupilTowards(eye, eye, 4.5), Offset.zero);
    final far = pupilTowards(eye, const Offset(1000, 100), 4.5);
    expect(far.dx, closeTo(4.5, 1e-9));
    expect(far.dy, closeTo(0, 1e-9));
    final up = pupilTowards(eye, const Offset(100, -500), 4.5);
    expect(up.dy, closeTo(-4.5, 1e-9));
    // diagonal: the same length, split between the two directions
    expect(pupilTowards(eye, const Offset(600, 600), 4.5).distance, closeTo(4.5, 1e-9));
    // close by, it only glances
    expect(pupilTowards(eye, const Offset(110, 100), 4.5).distance, lessThan(1));
  });

  testWidgets('the pupils follow the mouse, give way to typing and glide back when it leaves', (tester) async {
    await _pumpLogin(tester);
    final rest = _pupilsAt(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(5, 5));
    addTearDown(mouse.removePointer);

    // far to the right: both pupils move right, by at most 4.5 px
    await mouse.moveTo(const Offset(385, 300));
    await tester.pumpAndSettle();
    var now = _pupilsAt(tester);
    for (var i = 0; i < 2; i++) {
      expect(now[i].dx, greaterThan(rest[i].dx + 2));
      expect((now[i] - rest[i]).distance, lessThanOrEqualTo(4.5 + 1e-6));
    }

    // far to the left and above
    await mouse.moveTo(const Offset(5, 5));
    await tester.pumpAndSettle();
    now = _pupilsAt(tester);
    for (var i = 0; i < 2; i++) {
      expect(now[i].dx, lessThan(rest[i].dx));
      expect(now[i].dy, lessThan(rest[i].dy));
    }

    // typing: the eyes go back to reading the text (down, along the line)
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'a-long-email-address@example.com');
    await tester.pumpAndSettle();
    now = _pupilsAt(tester);
    expect(now[0].dy, greaterThan(rest[0].dy));
    expect(now[0].dx, greaterThan(rest[0].dx));

    // the mouse moves again: it leads
    await mouse.moveTo(const Offset(5, 300));
    await tester.pumpAndSettle();
    expect(_pupilsAt(tester)[0].dx, lessThan(rest[0].dx));

    // it leaves the window: the eyes glide back to where the text is, over 250 ms
    Duration glide() => tester
        .widget<AnimatedPositioned>(find.ancestor(of: _pupils.at(0), matching: find.byType(AnimatedPositioned)))
        .duration;
    expect(glide(), const Duration(milliseconds: 120));
    await mouse.removePointer();
    await tester.pump();
    expect(glide(), const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    now = _pupilsAt(tester);
    expect(now[0].dx, greaterThan(rest[0].dx), reason: 'back on the end of the typed line');
  });

  testWidgets('covered eyes do not follow, and when peeking only the right one does', (tester) async {
    await _pumpLogin(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(200, 600));
    addTearDown(mouse.removePointer);

    await tester.tap(find.widgetWithText(TextFormField, 'Password'));
    await tester.pumpAndSettle();
    final covered = _pupilsAt(tester);
    await mouse.moveTo(const Offset(385, 100));
    await tester.pumpAndSettle();
    expect(_pupilsAt(tester), covered);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    // the open eye reads the empty password line (to the left) until the mouse moves
    final peeking = _pupilsAt(tester);
    await mouse.moveTo(const Offset(385, 300));
    await tester.pumpAndSettle();
    final now = _pupilsAt(tester);
    expect(now[0], peeking[0], reason: 'the left eye is behind the paw');
    expect(now[1].dx, greaterThan(peeking[1].dx), reason: 'the open right eye looks at the mouse');
  });
}
