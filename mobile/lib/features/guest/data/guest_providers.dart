import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../presentation/upgrade_prompt.dart';
import 'guest_api.dart';
import 'guest_ghosts.dart';
import 'guest_local_data.dart';
import 'guest_store.dart';
import 'local_repositories.dart';

/// Whether the app is being used as a guest right now.
final isGuestProvider = Provider<bool>((ref) => ref.watch(authControllerProvider).value?.isGuest ?? false);

/// A guest whose trial has ended: the notes can be read, but not changed, and AI is off.
final guestReadOnlyProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(isGuestProvider) && (ref.watch(guestStatusProvider).value?.expired ?? false),
);

OnGuestLimit _prompt(Ref ref) =>
    (feature) => ref.read(upgradePromptProvider.notifier).show(feature);

TrialEnded _ended(Ref ref) {
  final store = ref.watch(guestStoreProvider);
  return () async => GuestStatus(startedAt: await store.startedAt(), now: DateTime.now()).expired;
}

final localNotesRepositoryProvider = Provider<LocalNotesRepository>(
  (ref) => LocalNotesRepository(ref.watch(guestLocalDataProvider), _prompt(ref), ended: _ended(ref)),
);

final localFoldersRepositoryProvider = Provider<LocalFoldersRepository>(
  (ref) => LocalFoldersRepository(ref.watch(guestLocalDataProvider), _prompt(ref), ended: _ended(ref)),
);

final localTagsRepositoryProvider = Provider<LocalTagsRepository>(
  (ref) => LocalTagsRepository(ref.watch(guestLocalDataProvider), onLimit: _prompt(ref), ended: _ended(ref)),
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

final guestGhostRepositoryProvider = Provider<GuestGhostRepository>(
  (ref) => GuestGhostRepository(
    ref.watch(guestAiRepositoryProvider),
    ref.watch(guestLocalDataProvider),
    ref.watch(localNotesRepositoryProvider),
  ),
);
