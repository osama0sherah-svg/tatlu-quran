import 'package:flutter/services.dart' show rootBundle;

/// نتيجة الفحص: سطور للعرض، وحالة النجاح الإجمالية.
class QuranCheckResult {
  final List<String> lines;
  final bool passed;

  const QuranCheckResult(this.lines, this.passed);
}

/// فحص سلامة نص القرآن وبيانات البنية (الخطوة 45).
/// يقرأ الملفات المحلية فقط، ولا يرسل أي شيء إلى الإنترنت.
/// الفحص يتحقق من الأعداد والتسلسل، ولا يتحقق من أرقام الصفحات لكل آية.
class QuranIntegrityCheck {
  static const String textPath = 'assets/quran/quran-uthmani.txt';
  static const String metadataPath = 'assets/quran/quran-data.xml';

  static const int expectedSurahs = 114;
  static const int expectedAyat = 6236;
  static const int expectedJuz = 30;
  static const int expectedHizb = 60;
  static const int expectedPages = 604;

  static Future<String?> _load(String path) async {
    try {
      return await rootBundle.loadString(path);
    } catch (_) {
      return null;
    }
  }

  static Future<QuranCheckResult> run() async {
    final lines = <String>[];
    var passed = true;

    void ok(String msg) => lines.add('نجاح: $msg');
    void fail(String msg) {
      passed = false;
      lines.add('خطأ: $msg');
    }

    // 1) نص القرآن
    final raw = await _load(textPath);
    if (raw == null) {
      return QuranCheckResult(['خطأ: تعذّر قراءة ملف النص'], false);
    }

    final perSurah = <int, List<int>>{};
    var malformed = 0;
    var emptyText = 0;
    var total = 0;

    for (final line in raw.split('\n')) {
      final l = line.trimRight();
      if (l.isEmpty || l.startsWith('#')) continue;
      final first = l.indexOf('|');
      final second = first < 0 ? -1 : l.indexOf('|', first + 1);
      if (first < 0 || second < 0) {
        malformed++;
        continue;
      }
      final surah = int.tryParse(l.substring(0, first));
      final ayah = int.tryParse(l.substring(first + 1, second));
      if (surah == null || ayah == null) {
        malformed++;
        continue;
      }
      if (l.substring(second + 1).trim().isEmpty) emptyText++;
      total++;
      perSurah.putIfAbsent(surah, () => <int>[]).add(ayah);
    }

    if (total == expectedAyat) {
      ok('عدد الآيات $total');
    } else {
      fail('عدد الآيات $total والمتوقع $expectedAyat');
    }

    if (perSurah.length == expectedSurahs) {
      ok('عدد السور ${perSurah.length}');
    } else {
      fail('عدد السور ${perSurah.length} والمتوقع $expectedSurahs');
    }

    if (malformed == 0) {
      ok('لا توجد سطور بتنسيق خاطئ');
    } else {
      fail('سطور بتنسيق خاطئ: $malformed');
    }

    if (emptyText == 0) {
      ok('لا توجد آيات فارغة');
    } else {
      fail('آيات فارغة: $emptyText');
    }

    final broken = <int>[];
    perSurah.forEach((surah, ayat) {
      for (var i = 0; i < ayat.length; i++) {
        if (ayat[i] != i + 1) {
          broken.add(surah);
          break;
        }
      }
    });
    if (broken.isEmpty) {
      ok('أرقام الآيات متسلسلة في كل سورة');
    } else {
      fail('تسلسل مكسور في السور: ${broken.join('، ')}');
    }

    // 2) بيانات البنية
    final meta = await _load(metadataPath);
    if (meta == null) {
      fail('تعذّر قراءة ملف البيانات');
      return QuranCheckResult(lines, false);
    }

    var metaSuras = 0;
    var metaAyatSum = 0;
    final mismatch = <String>[];

    for (final m in RegExp(r'<sura\s[^>]*>').allMatches(meta)) {
      final tag = m.group(0)!;
      final idx = int.tryParse(
          RegExp(r'index="(\d+)"').firstMatch(tag)?.group(1) ?? '');
      final ayas = int.tryParse(
          RegExp(r'ayas="(\d+)"').firstMatch(tag)?.group(1) ?? '');
      if (idx == null || ayas == null) continue;
      metaSuras++;
      metaAyatSum += ayas;
      final textCount = perSurah[idx]?.length ?? 0;
      if (textCount != ayas) mismatch.add('$idx');
    }

    if (metaSuras == expectedSurahs) {
      ok('عدد السور في البيانات $metaSuras');
    } else {
      fail('عدد السور في البيانات $metaSuras والمتوقع $expectedSurahs');
    }

    if (metaAyatSum == expectedAyat) {
      ok('مجموع الآيات في البيانات $metaAyatSum');
    } else {
      fail('مجموع الآيات في البيانات $metaAyatSum والمتوقع $expectedAyat');
    }

    if (mismatch.isEmpty) {
      ok('عدد آيات كل سورة يطابق النص');
    } else {
      fail('سور لا تطابق النص: ${mismatch.join('، ')}');
    }

    void countCheck(String label, String pattern, int expected) {
      final n = RegExp(pattern).allMatches(meta).length;
      if (n == expected) {
        ok('$label: $n');
      } else {
        fail('$label: $n والمتوقع $expected (ربما يختلف اسم العنصر في الملف)');
      }
    }

    countCheck('الأجزاء', r'<juz[\s/>]', expectedJuz);
    countCheck('الأحزاب', r'<hizb[\s/>]', expectedHizb);
    countCheck('الصفحات', r'<page[\s/>]', expectedPages);

    return QuranCheckResult(lines, passed);
  }
}
