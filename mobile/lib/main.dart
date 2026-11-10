import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/network/api_client.dart';
import 'features/auth/presentation/auth_controller.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        // a rejected refresh token signs the user out and the router shows the login screen
        sessionExpiredCallbackProvider.overrideWith(
          (ref) =>
              () => ref.read(authControllerProvider.notifier).sessionExpired(),
        ),
      ],
      child: const QelvoriApp(),
    ),
  );
}
