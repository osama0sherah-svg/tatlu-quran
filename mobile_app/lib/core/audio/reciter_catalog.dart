import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../storage/local_store.dart';

/// قارئ واحد. رابط كل سورة يُبنى من القالب الموجود في ملف reciters.json.
class Reciter {
  const Reciter({
    required this.id,
    required this.name,
    required this.base,
    required this.pattern,
  });

  final String id;
  final String name;
  final String base;
  final String pattern;

  /// يبني رابط السورة. رقم السورة يُكتب بثلاث خانات، مثل 001.
  String surahUrl(int surah) {
    return pattern
        .replaceAll('{base}', base)
        .replaceAll('{surah}', surah.toString().padLeft(3, '0'));
  }

  factory Reciter.fromJson(Map<String, dynamic> json) {
    return Reciter(
      id: json['id'] as String,
      name: json['name'] as String,
      base: json['base'] as String,
      pattern: (json['pattern'] as String?) ?? '{base}{surah}.mp3',
    );
  }
}

class ReciterCatalog {
  const ReciterCatalog._();

  static const String assetPath = 'assets/audio/reciters.json';

  static List<Reciter>? _cache;

  /// القارئ المختار حاليًا. لا يُحفظ بين مرات فتح التطبيق بعد، ويُضاف حفظه مع الإعدادات.
  static final ValueNotifier<Reciter?> selected = ValueNotifier<Reciter?>(null);
  static const String _selectedKey = 'selected_reciter_id_v1';

  static Future<List<Reciter>> load() async {
    final cached = _cache;
    if (cached != null) return cached;

    final raw = await rootBundle.loadString(assetPath);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final list = (data['reciters'] as List<dynamic>? ?? const [])
        .map((e) => Reciter.fromJson(e as Map<String, dynamic>))
        .toList();

    _cache = list;
    return list;
  }

  static Future<void> restoreSelected() async {
    final reciters = await load();
    if (reciters.isEmpty) {
      selected.value = null;
      return;
    }
    final id = LocalStore.getString(_selectedKey);
    for (final reciter in reciters) {
      if (reciter.id == id) {
        selected.value = reciter;
        return;
      }
    }
    selected.value = reciters.first;
  }

  static Future<void> select(Reciter reciter) async {
    selected.value = reciter;
    await LocalStore.setString(_selectedKey, reciter.id);
  }
}
