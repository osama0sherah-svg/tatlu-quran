import 'dart:convert';

import '../storage/local_store.dart';

class AdhkarProgressStore {
  AdhkarProgressStore._();

  static const _key = 'adhkar_progress_v1';

  static Map<String, int> _read() {
    final raw = LocalStore.getString(_key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map<String, int>((key, value) {
        return MapEntry(key.toString(), value is int ? value : 0);
      });
    } catch (_) {
      return {};
    }
  }

  static int get(String section, int index) {
    return _read()['$section:$index'] ?? 0;
  }

  static Future<void> set(String section, int index, int value) async {
    final values = _read()..['$section:$index'] = value;
    await LocalStore.setString(_key, jsonEncode(values));
  }

  static Future<void> reset(String section) async {
    final values = _read()
      ..removeWhere((key, _) => key.startsWith('$section:'));
    await LocalStore.setString(_key, jsonEncode(values));
  }
}
