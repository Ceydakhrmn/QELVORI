import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/auth/data/remember_me.dart';
import 'package:qelvori/features/auth/presentation/auth_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  ProviderContainer containerWith(FakeAuthRepository auth) {
    final container = ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(auth)]);
    addTearDown(container.dispose);
    return container;
  }

  test('a remembered session is kept when the app starts again', () async {
    final auth = FakeAuthRepository();
    await containerWith(auth)
        .read(authControllerProvider.notifier)
        .login('ceyda@example.com', 'secret', remember: true);
    expect(await RememberMe.read(), isTrue);

    expect(await containerWith(auth).read(authControllerProvider.future), testUser);
  });

  test('without "Remember me" the next app start signs the user out', () async {
    final auth = FakeAuthRepository();
    await containerWith(auth)
        .read(authControllerProvider.notifier)
        .login('ceyda@example.com', 'secret', remember: false);
    expect(await RememberMe.read(), isFalse);

    // a new app start
    expect(await containerWith(auth).read(authControllerProvider.future), isNull);
    expect(auth.signedIn, isNull);
  });
}
