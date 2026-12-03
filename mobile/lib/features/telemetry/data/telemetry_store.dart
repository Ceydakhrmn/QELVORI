import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/writing_tracker.dart';

/// Keeps the writing X-ray of each note on this device only, as a small JSON value under
/// `telemetry_<noteId>`. Nothing is sent to the server. Works on mobile, desktop and the web.
class TelemetryStore {
  const TelemetryStore();

  static const _prefix = 'telemetry_';

  static String keyFor(String noteId) => '$_prefix$noteId';

  Future<List<LineStats>> load(String noteId) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(keyFor(noteId));
      if (raw == null) {
        return const [];
      }
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return [for (final line in json['lines'] as List? ?? const []) LineStats.fromJson(line as Map<String, dynamic>)];
    } catch (_) {
      // unreadable or no storage: start over rather than break the editor
      return const [];
    }
  }

  Future<void> save(String noteId, List<LineStats> lines) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (lines.isEmpty) {
        await prefs.remove(keyFor(noteId));
      } else {
        await prefs.setString(
          keyFor(noteId),
          jsonEncode({
            'v': 1,
            'lines': [for (final line in lines) line.toJson()],
          }),
        );
      }
    } catch (_) {
      // the X-ray is a nice-to-have; a failed write must never stop the writing
    }
  }

  Future<void> delete(String noteId) => save(noteId, const []);

  Future<void> deleteAll(Iterable<String> noteIds) async {
    for (final id in noteIds) {
      await delete(id);
    }
  }
}

final telemetryStoreProvider = Provider<TelemetryStore>((ref) => const TelemetryStore());

/// The clock the writing X-ray measures pauses with; replaced in tests.
final telemetryClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
