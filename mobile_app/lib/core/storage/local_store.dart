import 'package:shared_preferences/shared_preferences.dart';

class LocalStore {
  LocalStore._();

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static SharedPreferences get _instance {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError(
          'LocalStore.init() must be called before using LocalStore');
    }
    return prefs;
  }

  static String? getString(String key) => _instance.getString(key);

  static Future<bool> setString(String key, String value) =>
      _instance.setString(key, value);

  static int? getInt(String key) => _instance.getInt(key);

  static Future<bool> setInt(String key, int value) =>
      _instance.setInt(key, value);

  static Future<bool> remove(String key) => _instance.remove(key);
}
