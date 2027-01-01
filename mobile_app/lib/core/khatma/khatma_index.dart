/// موضع قرآني دقيق مرتبط بصفحة المصحف.
class KhatmaPosition {
  const KhatmaPosition({
    required this.surah,
    required this.ayah,
    required this.page,
  });

  final int surah;
  final int ayah;
  final int page;

  @override
  String toString() => '$surah:$ayah (صفحة $page)';
}

/// نطاق الورد: البداية شاملة والنهاية غير شاملة.
/// endExclusive == null يعني نهاية المصحف.
class KhatmaRange {
  const KhatmaRange({
    required this.startUnit,
    required this.endUnit,
    required this.start,
    required this.endExclusive,
    required this.endPage,
  });

  final int startUnit;
  final int endUnit;
  final KhatmaPosition start;
  final KhatmaPosition? endExclusive;
  final int endPage;

  int get startPage => start.page;
  bool get endsAtMushafEnd => endExclusive == null;
}

enum KhatmaDivision {
  page,
  quarterHizb,
  juz,
  halfHizb,
  hizb,
}

/// يستخرج بدايات الوحدات من ملف Tanzil metadata الموجود في التطبيق.
/// لا ينشئ مواضع تقديرية؛ ويرفض الملف إذا نقصت العلامات أو اختل ترتيبها.
class KhatmaIndex {
  KhatmaIndex._({
    required this.pageStarts,
    required this.quarterStarts,
    required this.juzStarts,
  });

  static final RegExp _surahPattern = RegExp(
    r'<sura\s+index="(\d+)"\s+ayas="(\d+)"',
  );
  static final RegExp _markerPattern = RegExp(
    r'<(page|quarter|juz)\s+index="(\d+)"\s+sura="(\d+)"\s+aya="(\d+)"\s*/>',
  );

  final List<KhatmaPosition> pageStarts;
  final List<KhatmaPosition> quarterStarts;
  final List<KhatmaPosition> juzStarts;

  factory KhatmaIndex.fromXml(String xml) {
    final surahCounts = <int, int>{
      for (final match in _surahPattern.allMatches(xml))
        int.parse(match.group(1)!): int.parse(match.group(2)!),
    };
    if (surahCounts.length != 114) {
      throw const FormatException('بيانات عدد آيات السور غير مكتملة');
    }
    final rawPages = <({int index, int surah, int ayah})>[];
    final rawQuarters = <({int index, int surah, int ayah})>[];
    final rawJuz = <({int index, int surah, int ayah})>[];

    for (final match in _markerPattern.allMatches(xml)) {
      final marker = (
        index: int.parse(match.group(2)!),
        surah: int.parse(match.group(3)!),
        ayah: int.parse(match.group(4)!),
      );
      if (match.group(1) == 'page') {
        rawPages.add(marker);
      } else if (match.group(1) == 'quarter') {
        rawQuarters.add(marker);
      } else {
        rawJuz.add(marker);
      }
    }

    _validateMarkers(rawPages, expectedCount: 604, name: 'page');
    _validateMarkers(rawQuarters, expectedCount: 240, name: 'quarter');
    _validateMarkers(rawJuz, expectedCount: 30, name: 'juz');
    for (final marker in [...rawPages, ...rawQuarters, ...rawJuz]) {
      final ayahCount = surahCounts[marker.surah];
      if (ayahCount == null || marker.ayah > ayahCount) {
        throw FormatException(
          'موضع قرآني خارج نطاق الآيات: ${marker.surah}:${marker.ayah}',
        );
      }
    }

    final pages = rawPages.map((m) => KhatmaPosition(
      surah: m.surah,
      ayah: m.ayah,
      page: m.index,
    )).toList(growable: false);

    final quarters = <KhatmaPosition>[];
    final juz = <KhatmaPosition>[];
    var pageIndex = 0;
    for (final marker in rawQuarters) {
      while (pageIndex + 1 < pages.length &&
          _comparePosition(pages[pageIndex + 1], marker.surah, marker.ayah) <= 0) {
        pageIndex++;
      }
      quarters.add(KhatmaPosition(
        surah: marker.surah,
        ayah: marker.ayah,
        page: pages[pageIndex].page,
      ));
    }

    var juzPageIndex = 0;
    for (final marker in rawJuz) {
      while (juzPageIndex + 1 < pages.length &&
          _comparePosition(
                pages[juzPageIndex + 1],
                marker.surah,
                marker.ayah,
              ) <=
              0) {
        juzPageIndex++;
      }
      juz.add(KhatmaPosition(
        surah: marker.surah,
        ayah: marker.ayah,
        page: pages[juzPageIndex].page,
      ));
    }

    if (pages.first.surah != 1 ||
        pages.first.ayah != 1 ||
        quarters.first.surah != 1 ||
        quarters.first.ayah != 1 ||
        juz.first.surah != 1 ||
        juz.first.ayah != 1) {
      throw const FormatException('يجب أن يبدأ فهرس المصحف من الفاتحة 1:1');
    }

    return KhatmaIndex._(
      pageStarts: List.unmodifiable(pages),
      quarterStarts: List.unmodifiable(quarters),
      juzStarts: List.unmodifiable(juz),
    );
  }

  List<KhatmaPosition> startsFor(KhatmaDivision division) {
    return switch (division) {
      KhatmaDivision.page => pageStarts,
      KhatmaDivision.quarterHizb => quarterStarts,
      KhatmaDivision.juz => juzStarts,
      KhatmaDivision.halfHizb => List.unmodifiable([
          for (var i = 0; i < quarterStarts.length; i += 2)
            quarterStarts[i],
        ]),
      KhatmaDivision.hizb => List.unmodifiable([
          for (var i = 0; i < quarterStarts.length; i += 4)
            quarterStarts[i],
        ]),
    };
  }

  KhatmaRange rangeForDay({
    required KhatmaDivision division,
    required int dayIndex,
    required int unitsPerDay,
  }) {
    if (dayIndex < 0) throw ArgumentError.value(dayIndex, 'dayIndex');
    if (unitsPerDay < 1) {
      throw ArgumentError.value(unitsPerDay, 'unitsPerDay');
    }
    return rangeFromUnit(
      division: division,
      startIndex: dayIndex * unitsPerDay,
      unitsCount: unitsPerDay,
    );
  }

  /// Builds the next range from the exact completed-unit position, even when
  /// the user changes the daily amount midway through a khatma.
  KhatmaRange rangeFromUnit({
    required KhatmaDivision division,
    required int startIndex,
    required int unitsCount,
  }) {
    if (startIndex < 0) throw ArgumentError.value(startIndex, 'startIndex');
    if (unitsCount < 1) {
      throw ArgumentError.value(unitsCount, 'unitsCount');
    }
    final units = startsFor(division);
    if (startIndex >= units.length) {
      throw RangeError('اكتملت وحدات الختمة');
    }
    final end = (startIndex + unitsCount).clamp(0, units.length).toInt();
    final endExclusive = end < units.length ? units[end] : null;
    var endPage = 604;
    if (endExclusive != null) {
      final pageStart = pageStarts[endExclusive.page - 1];
      final boundaryStartsPage = pageStart.surah == endExclusive.surah &&
          pageStart.ayah == endExclusive.ayah;
      endPage = boundaryStartsPage ? endExclusive.page - 1 : endExclusive.page;
      if (endPage < units[startIndex].page) {
        endPage = units[startIndex].page;
      }
    }
    return KhatmaRange(
      startUnit: startIndex + 1,
      endUnit: end,
      start: units[startIndex],
      endExclusive: endExclusive,
      endPage: endPage,
    );
  }

  static void _validateMarkers(
    List<({int index, int surah, int ayah})> markers, {
    required int expectedCount,
    required String name,
  }) {
    if (markers.length != expectedCount) {
      throw FormatException(
        'عدد علامات $name هو ${markers.length} والمتوقع $expectedCount',
      );
    }
    for (var i = 0; i < markers.length; i++) {
      final marker = markers[i];
      if (marker.index != i + 1 ||
          marker.surah < 1 ||
          marker.surah > 114 ||
          marker.ayah < 1) {
        throw FormatException('علامة $name غير صالحة عند الموضع ${i + 1}');
      }
      if (i > 0 &&
          _compareValues(
                markers[i - 1].surah,
                markers[i - 1].ayah,
                marker.surah,
                marker.ayah,
              ) >=
              0) {
        throw FormatException('ترتيب علامات $name غير صحيح');
      }
    }
  }

  static int _comparePosition(KhatmaPosition previous, int surah, int ayah) =>
      _compareValues(previous.surah, previous.ayah, surah, ayah);

  static int _compareValues(
    int previousSurah,
    int previousAyah,
    int surah,
    int ayah,
  ) {
    if (previousSurah != surah) return previousSurah.compareTo(surah);
    return previousAyah.compareTo(ayah);
  }
}
