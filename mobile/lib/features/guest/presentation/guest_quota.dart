import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notes/presentation/notes_list_controller.dart';
import '../data/guest_providers.dart';
import '../data/guest_store.dart';
import '../domain/guest_limits.dart';
import 'upgrade_prompt.dart';

/// What a guest has used: days left, notes on the device and AI requests today.
class GuestQuota {
  const GuestQuota({required this.status, required this.notes, required this.aiUsedToday});

  final GuestStatus status;
  final int notes;
  final int aiUsedToday;

  /// "Guest mode: 5 days left • 4/15 notes • 2/3 AI today"
  String get summary =>
      'Guest mode: ${status.daysLeft} ${status.daysLeft == 1 ? 'day' : 'days'} left'
      ' • $notes/${GuestLimits.notes} notes'
      ' • $aiUsedToday/${GuestLimits.aiPerDay} AI today';
}

final guestQuotaProvider = FutureProvider.autoDispose<GuestQuota>((ref) async {
  // reloaded after every change to the notes
  ref.watch(notesChangedProvider);
  final store = ref.watch(guestStoreProvider);
  return GuestQuota(
    status: GuestStatus(startedAt: await store.startedAt(), now: DateTime.now()),
    notes: await ref.watch(localNotesRepositoryProvider).stored(),
    aiUsedToday: await store.aiUsedToday(),
  );
});

/// For a guest at [feature]'s limit, or whose trial has ended: opens the upgrade prompt and returns `true`,
/// so the caller stops.
/// For everyone else it returns `false` straight away.
Future<bool> guestAtLimit(WidgetRef ref, GuestFeature feature) async {
  if (!ref.read(isGuestProvider)) {
    return false;
  }
  final store = ref.read(guestStoreProvider);
  if (GuestStatus(startedAt: await store.startedAt(), now: DateTime.now()).expired) {
    ref.read(upgradePromptProvider.notifier).show(GuestFeature.expired);
    return true;
  }
  final atLimit = switch (feature) {
    GuestFeature.notes => await ref.read(localNotesRepositoryProvider).stored() >= GuestLimits.notes,
    GuestFeature.folders => (await ref.read(localFoldersRepositoryProvider).list()).length >= GuestLimits.folders,
    GuestFeature.ai => await ref.read(guestStoreProvider).aiUsedToday() >= GuestLimits.aiPerDay,
    _ => true,
  };
  if (atLimit) {
    ref.read(upgradePromptProvider.notifier).show(feature);
  }
  return atLimit;
}
