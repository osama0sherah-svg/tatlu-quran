import 'dart:convert';

import 'package:flutter/services.dart';

/// نص التفسير الميسّر، مرتبط برقم السورة والآية.
/// مصدر البيانات: إصدار ar.muyassar من AlQuran.cloud،
/// عن مجمع الملك فهد لطباعة المصحف الشريف.
class TafsirRepository {
  TafsirRepository._();

  static const String assetPath =
      'assets/tafsir/tafseer-muyassar.json';
  static const String attribution =
      'التفسير الميسّر — مجمع الملك فهد لطباعة المصحف الشريف';

  static Future<Map<int, List<String>>>? _pending;
  static Map<int, List<String>>? _cache;

  static Future<String?> forAyah(int surah, int ayah) async {
    if (surah < 1 || surah > 114 || ayah < 1) return null;
    final data = _cache ?? await (_pending ??= _load());
    final verses = data[surah];
    if (verses == null || ayah > verses.length) return null;
    final text = verses[ayah - 1].trim();
    return text.isEmpty ? null : text;
  }

  static Future<Map<int, List<String>>> _load() async {
    try {
      final raw = await rootBundle.loadString(assetPath);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final meta = decoded['meta'] as Map<String, dynamic>;
      if (meta['totalAyat'] != 6236) {
        throw const FormatException('عدد آيات بيانات التفسير غير صحيح');
      }

      final sourceSurahs = decoded['surahs'] as List<dynamic>;
      if (sourceSurahs.length != 114) {
        throw const FormatException('يجب أن يحتوي التفسير على 114 سورة');
      }

      final result = <int, List<String>>{};
      var totalAyat = 0;
      for (var i = 0; i < sourceSurahs.length; i++) {
        final item = sourceSurahs[i] as Map<String, dynamic>;
        final number = item['number'] as int;
        final ayat = (item['ayat'] as List<dynamic>)
            .map((value) => value as String)
            .toList(growable: false);
        if (number != i + 1 || ayat.any((value) => value.trim().isEmpty)) {
          throw FormatException('بيانات التفسير غير مكتملة في السورة ${i + 1}');
        }
        result[number] = ayat;
        totalAyat += ayat.length;
      }

      if (totalAyat != 6236) {
        throw FormatException('عدد نصوص التفسير $totalAyat بدلًا من 6236');
      }
      _cache = result;
      return result;
    } catch (_) {
      _pending = null;
      rethrow;
    }
  }
}
