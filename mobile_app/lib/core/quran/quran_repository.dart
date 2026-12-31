import 'dart:convert';

import 'package:flutter/services.dart';

/// آية واحدة من القرآن الكريم (رواية حفص عن عاصم، الرسم العثماني).
/// المصدر: Tanzil Project (https://tanzil.net) بترخيص CC BY 3.0.
class Ayah {
  const Ayah({
    required this.surah,
    required this.number,
    required this.page,
    required this.text,
  });

  final int surah;
  final int number;
  final int page;
  final String text;
}

class _PageStart {
  const _PageStart(this.page, this.surah, this.aya);

  final int page;
  final int surah;
  final int aya;
}

class QuranRepository {
  static const String textAssetPath = 'assets/quran/quran-uthmani.txt';
  static const String metadataAssetPath = 'assets/quran/quran-data.xml';
  static const String pageMapAssetPath = 'assets/mushaf/pages/page-map.json';
  static const String attribution =
      'Tanzil Project - https://tanzil.net - Creative Commons Attribution 3.0';

  static const int ayahCount = 6236;
  static const int pageCount = 604;

  static List<Ayah>? _ayahs;
  static Map<int, List<Ayah>> _byPage = {};
  static Map<int, List<Ayah>> _bySurah = {};
  static Future<List<Ayah>>? _pending;

  static final RegExp _pageTag = RegExp(
    r'<page\s+index="(\d+)"\s+sura="(\d+)"\s+aya="(\d+)"',
  );

  bool get isImported => _ayahs != null;

  Future<List<Ayah>> loadAyahs() {
    final cached = _ayahs;
    if (cached != null) return Future.value(cached);
    return _pending ??= _load();
  }

  List<Ayah> ayahsOfPage(int page) => _byPage[page] ?? const [];

  List<Ayah> ayahsOfSurah(int surah) => _bySurah[surah] ?? const [];

  Ayah? ayahByReference(int surah, int number) {
    for (final ayah in ayahsOfSurah(surah)) {
      if (ayah.number == number) return ayah;
    }
    return null;
  }

  Future<List<Ayah>> _load() async {
    try {
      final textContent = await rootBundle.loadString(textAssetPath);
      final pageMapContent = await rootBundle.loadString(pageMapAssetPath);

      final rows = _parseText(textContent);
      final starts = _parsePages(pageMapContent);
      final ayahs = _assignPages(rows, starts);

      final byPage = <int, List<Ayah>>{};
      final bySurah = <int, List<Ayah>>{};
      for (final ayah in ayahs) {
        byPage.putIfAbsent(ayah.page, () => []).add(ayah);
        bySurah.putIfAbsent(ayah.surah, () => []).add(ayah);
      }

      // لا يكفي أن يكون عدد مفاتيح الصفحات 604؛ يجب أن تكون
      // جميع الصفحات من 1 إلى 604 موجودة بلا فجوات.
      final expectedPages = List<int>.generate(pageCount, (i) => i + 1);
      if (byPage.length != pageCount ||
          expectedPages.any((page) => !byPage.containsKey(page))) {
        throw StateError(
          'توزيع الصفحات غير مكتمل: وُجدت ${byPage.length} صفحة من أصل $pageCount',
        );
      }

      _byPage = byPage;
      _bySurah = bySurah;
      _ayahs = ayahs;
      return ayahs;
    } catch (_) {
      _pending = null;
      rethrow;
    }
  }

  /// يقرأ ملف Tanzil بصيغة: سورة|آية|نص
  /// ويتجاهل الأسطر الفارغة وأسطر الترخيص التي تبدأ بـ #
  static List<({int surah, int number, String text})> _parseText(
    String content,
  ) {
    final source =
        content.startsWith('\uFEFF') ? content.substring(1) : content;
    final rows = <({int surah, int number, String text})>[];

    for (final raw in source.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;

      final first = line.indexOf('|');
      final second = first < 0 ? -1 : line.indexOf('|', first + 1);
      if (second < 0) {
        throw FormatException('سطر غير صالح في ملف القرآن: $line');
      }

      final surah = int.tryParse(line.substring(0, first));
      final number = int.tryParse(line.substring(first + 1, second));
      if (surah == null || number == null) {
        throw FormatException('رقم غير صالح في ملف القرآن: $line');
      }

      final text = line.substring(second + 1);
      if (surah < 1 || surah > 114 || number < 1 || text.trim().isEmpty) {
        throw FormatException('بيانات آية غير صالحة في السطر: $line');
      }

      // يمنع فقدان آية أو تكرارها أو تبديل ترتيب السور والآيات.
      if (rows.isEmpty) {
        if (surah != 1 || number != 1) {
          throw const FormatException('يجب أن يبدأ النص بالسورة 1 والآية 1');
        }
      } else {
        final previous = rows.last;
        final isNextAyah =
            surah == previous.surah && number == previous.number + 1;
        final isNextSurah =
            surah == previous.surah + 1 && number == 1;
        if (!isNextAyah && !isNextSurah) {
          throw FormatException(
            'انقطاع أو تكرار في تسلسل الآيات عند $surah:$number',
          );
        }
      }

      rows.add((surah: surah, number: number, text: text));
    }

    if (rows.length != ayahCount) {
      throw StateError(
        'عدد آيات الملف ${rows.length} والمتوقع $ayahCount',
      );
    }
    return rows;
  }

  /// يقرأ بدايات الصفحات من خريطة الطبعة المعتمدة للمصحف المصوّر.
  static List<_PageStart> _parsePages(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! List) {
      throw const FormatException('ملف خريطة صفحات المصحف غير صالح');
    }

    final starts = <_PageStart>[];
    for (final raw in decoded) {
      if (raw is! Map<String, dynamic> ||
          raw['page'] is! int ||
          raw['surah'] is! int ||
          raw['aya'] is! int) {
        throw const FormatException('بيانات بداية صفحة غير مكتملة');
      }
      starts.add(_PageStart(
        raw['page'] as int,
        raw['surah'] as int,
        raw['aya'] as int,
      ));
    }

    if (starts.length != pageCount) {
      throw StateError(
        'عدد بدايات الصفحات ${starts.length} والمتوقع $pageCount',
      );
    }

    for (var i = 0; i < starts.length; i++) {
      final start = starts[i];
      if (start.page != i + 1) {
        throw StateError('ترقيم الصفحات غير متصل عند الصفحة ${i + 1}');
      }
      if (start.surah < 1 || start.surah > 114 || start.aya < 1) {
        throw StateError('موضع بداية غير صالح للصفحة ${start.page}');
      }
      if (i > 0 && !_isAtOrBefore(starts[i - 1], start.surah, start.aya)) {
        throw StateError('ترتيب بدايات الصفحات غير صحيح عند الصفحة ${start.page}');
      }
    }

    final first = starts.first;
    if (first.page != 1 || first.surah != 1 || first.aya != 1) {
      throw StateError('الصفحة الأولى يجب أن تبدأ بالفاتحة 1:1');
    }
    return starts;
  }

  /// يعطي كل آية رقم الصفحة التي تبدأ عندها آخر مرة قبلها أو عندها
  static List<Ayah> _assignPages(
    List<({int surah, int number, String text})> rows,
    List<_PageStart> starts,
  ) {
    final result = <Ayah>[];
    final availablePositions =
        rows.map((row) => '${row.surah}:${row.number}').toSet();
    for (final start in starts) {
      if (!availablePositions.contains('${start.surah}:${start.aya}')) {
        throw StateError(
          'بداية الصفحة ${start.page} تشير إلى آية غير موجودة: ${start.surah}:${start.aya}',
        );
      }
    }

    var p = 0;
    for (final row in rows) {
      while (p + 1 < starts.length &&
          _isAtOrBefore(starts[p + 1], row.surah, row.number)) {
        p++;
      }
      result.add(Ayah(
        surah: row.surah,
        number: row.number,
        page: starts[p].page,
        text: row.text,
      ));
    }

    if (result.last.page != pageCount) {
      throw StateError('آخر آية (الناس 114:6) يجب أن تكون في الصفحة 604');
    }
    return result;
  }

  static bool _isAtOrBefore(_PageStart start, int surah, int aya) {
    return start.surah < surah || (start.surah == surah && start.aya <= aya);
  }
}
