import 'package:flutter/services.dart' show rootBundle;

import 'quran_repository.dart';

/// بداية كل جزء وكل حزب (الخطوة 15).
///
/// المصدر: ملف البيانات quran-data.xml (مشروع تنزيل).
/// - الأجزاء: وسوم <juz> وفيها السورة والآية التي يبدأ بها الجزء.
/// - الأحزاب: وسوم <quarter>، وكل حزب = 4 أرباع،
///   فبداية الحزب h هي بداية الربع رقم 4(h-1)+1.
/// كل موضع يُحوَّل إلى رقم صفحة من نص القرآن نفسه.
class QuranStructure {
  QuranStructure._();

  static final RegExp _juzTag = RegExp(r'<juz\s[^>]*>');
  static final RegExp _quarterTag = RegExp(r'<quarter\s[^>]*>');

  static const int juzTotal = 30;
  static const int hizbTotal = 60;

  static final Map<int, int> _juzPage = {};
  static final Map<int, int> _hizbPage = {};
  static bool _loaded = false;

  static bool get isLoaded => _loaded;

  /// يقرأ قيمة رقمية مثل index="5" من وسم XML.
  static int? _attr(String tag, String name) {
    final m = RegExp(name + r'="(\d+)"').firstMatch(tag);
    return m == null ? null : int.tryParse(m.group(1)!);
  }

  /// رقم صفحة آية معيّنة من نص القرآن.
  static int? _pageOf(QuranRepository repo, int surah, int aya) {
    for (final ayah in repo.ayahsOfSurah(surah)) {
      if (ayah.number == aya) return ayah.page;
    }
    return null;
  }

  /// يحمّل المواضع مرة واحدة، وآمن للاستدعاء أكثر من مرة.
  static Future<void> load(QuranRepository repo) async {
    if (_loaded) return;
    await repo.loadAyahs();
    final xml = await rootBundle.loadString(QuranRepository.metadataAssetPath);

    for (final m in _juzTag.allMatches(xml)) {
      final tag = m.group(0)!;
      final idx = _attr(tag, 'index');
      final s = _attr(tag, 'sura');
      final a = _attr(tag, 'aya');
      if (idx == null || s == null || a == null) continue;
      final page = _pageOf(repo, s, a);
      if (page != null) _juzPage[idx] = page;
    }

    final quarterPage = <int, int>{};
    for (final m in _quarterTag.allMatches(xml)) {
      final tag = m.group(0)!;
      final idx = _attr(tag, 'index');
      final s = _attr(tag, 'sura');
      final a = _attr(tag, 'aya');
      if (idx == null || s == null || a == null) continue;
      final page = _pageOf(repo, s, a);
      if (page != null) quarterPage[idx] = page;
    }

    for (var h = 1; h <= hizbTotal; h++) {
      final page = quarterPage[4 * (h - 1) + 1];
      if (page != null) _hizbPage[h] = page;
    }

    _loaded = true;
  }

  static int juzStartPage(int juz) => _juzPage[juz] ?? 1;

  static int hizbStartPage(int hizb) => _hizbPage[hizb] ?? 1;
}
