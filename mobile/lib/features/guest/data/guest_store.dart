import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/guest_limits.dart';

/// What the device remembers about the guest trial. The start date and the token stay when the app is
/// closed; being "in" guest mode does not, so every start goes through the sign-in screen.
class GuestStore {
  const GuestStore();

  static const _startedAt = 'guest_started_at';
  static const _token = 'guest_token';
  static const _aiDate = 'guest_ai_date';
  static const _aiCount = 'guest_ai_count';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<DateTime?> startedAt() async {
    final value = (await _prefs).getString(_startedAt);
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<String?> token() async => (await _prefs).getString(_token);

  /// Keeps the first start date: starting again later never gives a fresh 7 days.
  Future<void> saveStart(DateTime startedAt, String token) async {
    final prefs = await _prefs;
    if (prefs.getString(_startedAt) == null) {
      await prefs.setString(_startedAt, startedAt.toUtc().toIso8601String());
    }
    await prefs.setString(_token, token);
  }

  /// After moving to an account the guest token is no longer needed. The start date stays, so the trial
  /// is not offered again on this device.
  Future<void> clearToken() async => (await _prefs).remove(_token);

  /// AI requests used today, counted on the device; reset when the date changes.
  Future<int> aiUsedToday([DateTime? now]) async {
    final prefs = await _prefs;
    return prefs.getString(_aiDate) == _day(now) ? (prefs.getInt(_aiCount) ?? 0) : 0;
  }

  Future<void> setAiUsedToday(int count, [DateTime? now]) async {
    final prefs = await _prefs;
    await prefs.setString(_aiDate, _day(now));
    await prefs.setInt(_aiCount, count.clamp(0, GuestLimits.aiPerDay));
  }

  static String _day(DateTime? now) {
    final d = (now ?? DateTime.now()).toUtc();
    return '${d.year}-${d.month}-${d.day}';
  }
}

/// Where the guest trial stands, for the sign-in button and the profile.
class GuestStatus {
  const GuestStatus({required this.startedAt, required this.now});

  /// `null` before the first guest visit on this device.
  final DateTime? startedAt;
  final DateTime now;

  bool get started => startedAt != null;

  Duration get _left => started
      ? startedAt!.add(const Duration(days: GuestLimits.days)).difference(now)
      : const Duration(days: GuestLimits.days);

  bool get expired => started && _left <= Duration.zero;

  /// Whole days left, counting a started day as a day: 6 days and an hour is "7 days left".
  int get daysLeft => expired ? 0 : ((_left.inMinutes + 24 * 60 - 1) ~/ (24 * 60)).clamp(1, GuestLimits.days);
}

final guestStoreProvider = Provider<GuestStore>((ref) => const GuestStore());

/// The trial's state on this device; refresh it after starting or leaving guest mode.
final guestStatusProvider = FutureProvider.autoDispose<GuestStatus>(
  (ref) async => GuestStatus(startedAt: await ref.watch(guestStoreProvider).startedAt(), now: DateTime.now()),
);
