import 'package:flutter_test/flutter_test.dart';
import 'package:tatlu_quran/core/khatma/khatma_plan.dart';

void main() {
  group('KhatmaPlan', () {
    test('creates page-based daily ranges without gaps or overlaps', () {
      final plan = KhatmaPlan(
        division: KhatmaDivision.page,
        unitStartPages: List<int>.generate(604, (index) => index + 1),
      );

      final first = plan.rangeForDay(dayIndex: 0, unitsPerDay: 20);
      final second = plan.rangeForDay(dayIndex: 1, unitsPerDay: 20);
      final last = plan.rangeForDay(dayIndex: 30, unitsPerDay: 20);

      expect((first.startPage, first.endPage), (1, 20));
      expect((second.startPage, second.endPage), (21, 40));
      expect((last.startPage, last.endPage), (601, 604));
    });

    test('uses supplied verified boundaries for hizb divisions', () {
      final starts = List<int>.generate(60, (index) => index * 10 + 1);
      final plan = KhatmaPlan(
        division: KhatmaDivision.hizb,
        unitStartPages: starts,
      );

      final range = plan.rangeForDay(dayIndex: 0, unitsPerDay: 2);
      expect(range.startPage, 1);
      expect(range.endPage, 20);
      expect(range.unitCount, 2);
    });


    test('accepts exactly thirty juz boundaries', () {
      final plan = KhatmaPlan(
        division: KhatmaDivision.juz,
        unitStartPages: List<int>.generate(30, (index) => index * 20 + 1),
      );
      final range = plan.rangeForDay(dayIndex: 0, unitsPerDay: 3);
      expect(range.startPage, 1);
      expect(range.endPage, 60);
      expect(range.unitCount, 3);
    });

    test('rejects missing or invalid unit boundary data', () {
      expect(
        () => KhatmaPlan(
          division: KhatmaDivision.hizb,
          unitStartPages: [1, 2],
        ),
        throwsArgumentError,
      );
      expect(
        () => KhatmaPlan(
          division: KhatmaDivision.hizb,
          unitStartPages: [1, ...List<int>.generate(59, (i) => i + 1)],
        ),
        throwsArgumentError,
      );
    });

    test('rejects a day beyond the end of the khatma', () {
      final plan = KhatmaPlan(
        division: KhatmaDivision.page,
        unitStartPages: List<int>.generate(604, (index) => index + 1),
      );
      expect(
        () => plan.rangeForDay(dayIndex: 604, unitsPerDay: 1),
        throwsRangeError,
      );
    });
  });
}
