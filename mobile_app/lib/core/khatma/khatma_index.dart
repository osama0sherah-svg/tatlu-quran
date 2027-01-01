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
  });

  final int startUnit;
  final int endUnit;
  final KhatmaPosition start;
  final KhatmaPosition? endExclusive;

  int get startPage => start.page;
  int get endPage => endExclusive?.page ?? 604;
  bool get endsAtMushafEnd => endExclusive == null;
}

enum KhatmaDivision {
  page,
  quarterHizb,
  halfHizb,
  hizb,
}

/// يستخرج بدايات الوحدات من ملف Tanzil metadata الموجود في التطبيق.
/// لا ينشئ مواضع تقديرية؛ ويرفض الملف إذا نقصت العلامات أو اختل ترتيبها.
class KhatmaIndex {
  KhatmaIndex._({
    required this.pageStarts,
    required this.quarterStarts,
  });

  static final RegExp _markerPattern = RegExp(
    r'<(page|quarter)\s+index="(\d+)"\s+sura="(\d+)"\s+aya="(\d+)"\s*/>',
  );

  final List<KhatmaPosition> pageStarts;
  final List<KhatmaPosition> quarterStarts;

  factory KhatmaIndex.fromXml(String xml) {
    final rawPages = <({int index, int surah, int ayah})>[];
    final rawQuarters = <({int index, int surah, int ayah})>[];

    for (final match in _markerPattern.allMatches(xml)) {
      final marker = (
        index: int.parse(match.group(2)!),
        surah: int.parse(match.group(3)!),
        ayah: int.parse(match.group(4)!),
      );
      if (match.group(1) == 'page') {
        rawPages.add(marker);
      } else {
        rawQuarters.add(marker);
      }
    }

    _validateMarkers(rawPages, expectedCount: 604, name: 'page');
    _validateMarkers(rawQuarters, expectedCount: 240, name: 'quarter');

    final pages = rawPages.map((m) => KhatmaPosition(
      surah: m.surah,
      ayah: m.ayah,
      page: m.index,
    )).toList(growable: false);

    final quarters = <KhatmaPosition>[];
    var pageIndex = 0;
    for (final marker in rawQuarters) {
      while (pageIndex + 1 < pages.length &&
          _compare(pages[pageIndex + 1], marker.surah, marker.ayah) <= 0) {
        pageIndex++;
      }
      quarters.add(KhatmaPosition(
        surah: marker.surah,
        ayah: marker.ayah,
        page: pages[pageIndex].page,
      ));
    }

    if (pages.first.surah != 1 ||
        pages.first.ayah != 1 ||
        quarters.first.surah != 1 ||
        quarters.first.ayah != 1) {
      throw const FormatException('يجب أن يبدأ فهرس المصحف من الفاتحة 1:1');
    }

    return KhatmaIndex._(
      pageStarts: List.unmodifiable(pages),
      quarterStarts: List.unmodifiable(quarters),
    );
  }

  List<KhatmaPosition> startsFor(KhatmaDivision division) {
    return switch (division) {
      KhatmaDivision.page => pageStarts,
      KhatmaDivision.quarterHizb => quarterStarts,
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
    final units = startsFor(division);
    final first = dayIndex * unitsPerDay;
    if (first >= units.length) {
      throw RangeError('اكتملت وحدات الختمة');
    }
    final end = (first + unitsPerDay).clamp(0, units.length).toInt();
    return KhatmaRange(
      startUnit: first + 1,
      endUnit: end,
      start: units[first],
      endExclusive: end < units.length ? units[end] : null,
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
          _compare(
                (surah: markers[i - 1].surah, ayah: markers[i - 1].ayah),
                marker.surah,
                marker.ayah,
              ) >=
              0) {
        throw FormatException('ترتيب علامات $name غير صحيح');
      }
    }
  }

  static int _compare(dynamic previous, int surah, int ayah) {
    final previousSurah = previous.surah as int;
    final previousAyah = previous.ayah as int;
    if (previousSurah != surah) {
      return previousSurah.compareTo(surah);
    }
    return previousAyah.compareTo(ayah);
  }
}
