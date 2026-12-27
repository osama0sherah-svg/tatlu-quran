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

  Future<List<Ayah>> _load() async {
    try {
      final textContent = await rootBundle.loadString(textAssetPath);
      final xmlContent = await rootBundle.loadString(metadataAssetPath);

      final rows = _parseText(textContent);
      final starts = _parsePages(xmlContent);
      final ayahs = _assignPages(rows, starts);

      final byPage = <int, List<Ayah>>{};
      final bySurah = <int, List<Ayah>>{};
      for (final ayah in ayahs) {
        byPage.putIfAbsent(ayah.page, () => []).add(ayah);
        bySurah.putIfAbsent(ayah.surah, () => []).add(ayah);
      }

      if (byPage.length != pageCount) {
        throw StateError(
          'عدد الصفحات الموزعة ${byPage.length} والمتوقع $pageCount',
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

      rows.add((
        surah: surah,
        number: number,
        text: line.substring(second + 1),
      ));
    }

    if (rows.length != ayahCount) {
      throw StateError(
        'عدد آيات الملف ${rows.length} والمتوقع $ayahCount',
      );
    }
    return rows;
  }

  /// يقرأ بيانات الصفحات من ملف Tanzil Metadata
  static List<_PageStart> _parsePages(String xml) {
    final starts = <_PageStart>[];
    for (final match in _pageTag.allMatches(xml)) {
      starts.add(_PageStart(
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      ));
    }

    if (starts.length != pageCount) {
      throw StateError(
        'عدد بيانات الصفحات ${starts.length} والمتوقع $pageCount',
      );
    }

    starts.sort((a, b) => a.page.compareTo(b.page));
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
