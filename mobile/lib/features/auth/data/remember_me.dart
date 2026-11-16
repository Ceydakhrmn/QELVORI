import 'package:shared_preferences/shared_preferences.dart';

/// Whether the session should survive an app restart ("Remember me").
abstract final class RememberMe {
  static const _key = 'remember_me';

  static Future<bool> read() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(_key) ?? true;
    } catch (_) {
      // no stored preference available (e.g. in tests): keep the user signed in
      return true;
    }
  }

  static Future<void> write(bool remember) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(_key, remember);
    } catch (_) {
      // the session simply stays remembered
    }
  }
}
