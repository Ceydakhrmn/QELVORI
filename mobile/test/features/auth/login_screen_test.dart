import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/auth/presentation/mascot/fox_mascot.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';
import 'package:qelvori/shared/widgets/password_field.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

Future<void> _pumpApp(WidgetTester tester, FakeAuthRepository auth, [FakeNotesRepository? notes]) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        notesRepositoryProvider.overrideWithValue(notes ?? FakeNotesRepository()),
        foldersRepositoryProvider.overrideWithValue(FakeFoldersRepository()),
        tagsRepositoryProvider.overrideWithValue(FakeTagsRepository()),
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a signed-out user sees the login screen', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());

    expect(find.text('No account yet? Create one'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('shows validation errors before calling the server', (tester) async {
    final auth = FakeAuthRepository();
    await _pumpApp(tester, auth);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(auth.lastLoginEmail, isNull);
  });

  testWidgets('shows the server error when sign-in fails', (tester) async {
    final auth = FakeAuthRepository()..loginError = 'Invalid email or password.';
    await _pumpApp(tester, auth);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'wrong-password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(find.text('No account yet? Create one'), findsOneWidget);
  });

  testWidgets('signing in opens the notes', (tester) async {
    final auth = FakeAuthRepository();
    await _pumpApp(tester, auth, FakeNotesRepository([testNote(title: 'Spring Security')]));

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), ' ceyda@example.com ');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'supersecret1');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(auth.lastLoginEmail, 'ceyda@example.com');
    expect(find.text('What are we exploring today?'), findsOneWidget);
    await scrollTo(tester, find.text('Spring Security'));
  });

  testWidgets('register screen checks the password length', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    await tester.tap(find.text('No account yet? Create one'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'short');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(find.text('Enter your name'), findsOneWidget);
  });

  testWidgets('register asks for the password only once', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    await tester.tap(find.text('No account yet? Create one'));
    await tester.pumpAndSettle();

    expect(find.byType(PasswordField), findsOneWidget);
    expect(find.text('Confirm password'), findsNothing);
  });

  testWidgets('Vori follows the email, hides for the password and peeks when it is shown', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    FoxPose pose() => tester.widget<FoxMascot>(find.byType(FoxMascot)).pose;

    expect(pose().cover, 0);

    await tester.tap(find.widgetWithText(TextFormField, 'Email'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
    await tester.pump();
    expect(pose().lookX, greaterThan(-1));
    expect(pose().cover, 0);

    await tester.tap(find.widgetWithText(TextFormField, 'Password'));
    await tester.pump();
    expect(pose().cover, 1);
    expect(pose().peek, 0);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(pose().peek, 1);

    // the open eye follows the shown password as it grows
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'abc');
    await tester.pump();
    final short = pose().lookX;
    expect(pose().lookY, greaterThan(0));
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'a-much-longer-password');
    await tester.pump();
    expect(pose().lookX, greaterThan(short));
    expect(pose().peek, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('screen readers call the mascot Vori and say what Vori is doing', (tester) async {
    reduceMotion(tester);
    await _pumpApp(tester, FakeAuthRepository());

    expect(find.bySemanticsLabel('Vori, the QELVORI mascot'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextFormField, 'Password'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Vori is covering its eyes'), findsOneWidget);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Vori is peeking'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('fox', caseSensitive: false)), findsNothing);
  });

  testWidgets('Vori is built from layers: head, pupils, card, then the paws in front', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    Finder layer(String name) => find.image(AssetImage('assets/images/fox/$name.png'));
    double opacityOf(String name) =>
        tester.widget<Opacity>(find.ancestor(of: layer(name), matching: find.byType(Opacity)).first).opacity;

    // the head behind the card, and its chin again in front of the paws' tops; a blink can be under way
    // (its timing is random), and the eyelids are cut from the same picture, so they are left out
    final lids = find.descendant(of: find.byType(ShaderMask), matching: layer('fox_head'));
    expect(layer('fox_head').evaluate().length - lids.evaluate().length, 2);
    expect(find.byKey(const ValueKey('fox-chin')), findsOneWidget);
    expect(layer('fox_pupil'), findsNWidgets(2));
    // the idle paws are drawn after the card, so they sit in front of it
    final stack = find.ancestor(of: find.text('Sign in'), matching: find.byType(Stack)).first;
    final children = tester.widget<Stack>(stack).children;
    expect(children.length, 3);
    expect(find.descendant(of: find.byWidget(children.last), matching: layer('paw_idle_left')), findsWidgets);
    expect(opacityOf('paw_idle_left'), 1);

    // the password: both arms come up and the idle paws let go
    await tester.tap(find.widgetWithText(TextFormField, 'Password'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(opacityOf('paw_idle_left'), 0);
    double topOf(String name) => tester.getTopLeft(layer(name)).dy;
    final pupilTop = tester.getTopLeft(layer('fox_pupil').first).dy;
    // the arms rise in front of everything, the chin included
    expect(topOf('paw_cover_left'), lessThan(pupilTop));
    expect(topOf('paw_cover_right'), lessThan(pupilTop));

    // shown: the right arm goes back down and the right paw holds the card again
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(layer('paw_peek_right'), findsWidgets);
    expect(opacityOf('paw_peek_right'), 1);
    expect(topOf('paw_cover_left'), lessThan(pupilTop));
    expect(topOf('paw_cover_right'), greaterThan(pupilTop));
    await tester.pumpAndSettle();
  });

  testWidgets('the pupils follow the email as it is typed', (tester) async {
    reduceMotion(tester);
    await _pumpApp(tester, FakeAuthRepository());
    double pupilX() => tester.getTopLeft(find.image(const AssetImage('assets/images/fox/fox_pupil.png')).first).dx;

    await tester.tap(find.widgetWithText(TextFormField, 'Email'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'a');
    await tester.pumpAndSettle();
    final start = pupilX();
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'a-much-longer-email@example.com');
    await tester.pumpAndSettle();
    expect(pupilX(), greaterThan(start));
  });

  testWidgets('the right paw taps along while the email field has focus, then settles back', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    Finder paw(String name) => find.image(AssetImage('assets/images/fox/$name.png'));
    double angleOf(String name) {
      final turns = tester
          .widgetList<Transform>(find.ancestor(of: paw(name).last, matching: find.byType(Transform)))
          .map((t) => math.atan2(t.transform.entry(1, 0), t.transform.entry(0, 0)).abs());
      return turns.fold(0, math.max);
    }

    Future<List<double>> watch(String name, {int frames = 8}) async {
      final angles = <double>[];
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 90));
        angles.add(angleOf(name));
      }
      return angles;
    }

    expect(angleOf('paw_idle_right'), 0);
    // focusing the email is enough, before anything is typed
    await tester.tap(find.widgetWithText(TextFormField, 'Email'));
    await tester.pump();
    var angles = await watch('paw_idle_right');
    expect(angles.reduce(math.max), greaterThan(0.03));
    expect(angles.every((a) => a <= 8 * math.pi / 180 + 1e-6), isTrue);
    expect(angleOf('paw_idle_left'), 0);

    // typing, then a long pause: it keeps going for as long as the field has focus
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda');
    await tester.pump(const Duration(seconds: 3));
    angles = await watch('paw_idle_right');
    expect(angles.toSet().length, greaterThan(2));

    // leaving the field: it settles back onto the card and stays there
    await tester.tap(find.widgetWithText(TextFormField, 'Password'));
    await tester.pumpAndSettle();
    expect(angleOf('paw_peek_right'), 0);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(angleOf('paw_peek_right'), 0);
  });

  testWidgets('the idle fox breathes', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    final scale = find.ancestor(
      of: find.image(const AssetImage('assets/images/fox/fox_head.png')).first,
      matching: find.byType(ScaleTransition),
    );
    final values = <double>{};
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      values.add(tester.widget<ScaleTransition>(scale).scale.value);
    }
    expect(values.length, greaterThan(3));
    expect(values.every((v) => v >= 0.99 && v <= 1.01), isTrue);
  });

  testWidgets('Vori is sad after a failed sign-in', (tester) async {
    final auth = FakeAuthRepository()..loginError = 'Invalid email or password.';
    await _pumpApp(tester, auth);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'wrong-password');
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.widget<FoxMascot>(find.byType(FoxMascot)).pose.mood, -1);
    // and calm again a little later
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(tester.widget<FoxMascot>(find.byType(FoxMascot)).pose.mood, 0);
  });
}
