/// تقسيم الختمة إلى وحدات ذات حدود موثوقة في صفحات مصحف المدينة.
enum KhatmaDivision {
  page,
  quarterHizb,
  juz,
  halfHizb,
  hizb,
}

class KhatmaRange {
  const KhatmaRange({
    required this.startUnit,
    required this.endUnit,
    required this.startPage,
    required this.endPage,
  });

  final int startUnit;
  final int endUnit;
  final int startPage;
  final int endPage;

  int get unitCount => endUnit - startUnit + 1;
  int get pageCount => endPage - startPage + 1;
}

/// لا ينشئ حدودًا تقديرية للأحزاب؛ يجب تمرير فهرس بدايات الوحدات
/// المستخرج من مصدر قرآني موثوق ومراجع.
class KhatmaPlan {
  KhatmaPlan({
    required this.division,
    required List<int> unitStartPages,
  }) : unitStartPages = List<int>.unmodifiable(unitStartPages) {
    final expectedCount = switch (division) {
      KhatmaDivision.page => 604,
      KhatmaDivision.quarterHizb => 240,
      KhatmaDivision.juz => 30,
      KhatmaDivision.halfHizb => 120,
      KhatmaDivision.hizb => 60,
    };
    if (this.unitStartPages.length != expectedCount) {
      throw ArgumentError(
        'Expected $expectedCount unit starts for $division, '
        'got ${this.unitStartPages.length}.',
      );
    }
    if (this.unitStartPages.isEmpty || this.unitStartPages.first != 1) {
      throw ArgumentError('The first unit must start at page 1.');
    }
    for (var i = 0; i < this.unitStartPages.length; i++) {
      final page = this.unitStartPages[i];
      if (page < 1 || page > 604) {
        throw ArgumentError('Unit page must be between 1 and 604.');
      }
      if (i > 0 && page <= this.unitStartPages[i - 1]) {
        throw ArgumentError('Unit start pages must be strictly increasing.');
      }
    }
  }

  final KhatmaDivision division;
  final List<int> unitStartPages;

  int get totalUnits => unitStartPages.length;

  KhatmaRange rangeForDay({
    required int dayIndex,
    required int unitsPerDay,
  }) {
    if (dayIndex < 0) throw ArgumentError.value(dayIndex, 'dayIndex');
    if (unitsPerDay < 1) {
      throw ArgumentError.value(unitsPerDay, 'unitsPerDay');
    }
    final startIndex = dayIndex * unitsPerDay;
    if (startIndex >= totalUnits) {
      throw RangeError('The khatma plan is already complete.');
    }
    final endExclusive =
        (startIndex + unitsPerDay).clamp(0, totalUnits).toInt();
    final startPage = unitStartPages[startIndex];
    final endPage = endExclusive < totalUnits
        ? unitStartPages[endExclusive] - 1
        : 604;
    return KhatmaRange(
      startUnit: startIndex + 1,
      endUnit: endExclusive,
      startPage: startPage,
      endPage: endPage,
    );
  }
}
