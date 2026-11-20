import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../presentation/upgrade_prompt.dart';
import 'guest_api.dart';
import 'guest_local_data.dart';
import 'guest_store.dart';
import 'local_repositories.dart';

/// Whether the app is being used as a guest right now (not remembered between starts).
final isGuestProvider = Provider<bool>((ref) => ref.watch(authControllerProvider).value?.isGuest ?? false);

OnGuestLimit _prompt(Ref ref) =>
    (feature) => ref.read(upgradePromptProvider.notifier).show(feature);

final localNotesRepositoryProvider = Provider<LocalNotesRepository>(
  (ref) => LocalNotesRepository(ref.watch(guestLocalDataProvider), _prompt(ref)),
);

final localFoldersRepositoryProvider = Provider<LocalFoldersRepository>(
  (ref) => LocalFoldersRepository(ref.watch(guestLocalDataProvider), _prompt(ref)),
);

final localTagsRepositoryProvider = Provider<LocalTagsRepository>(
  (ref) => LocalTagsRepository(ref.watch(guestLocalDataProvider)),
);

final localSearchRepositoryProvider = Provider<LocalSearchRepository>(
  (ref) => LocalSearchRepository(ref.watch(guestLocalDataProvider)),
);

final guestAiRepositoryProvider = Provider<GuestAiRepository>(
  (ref) => GuestAiRepository(
    ref.watch(guestDioProvider),
    ref.watch(guestStoreProvider),
    ref.watch(localNotesRepositoryProvider),
    _prompt(ref),
  ),
);
