import 'dart:math' show min;\n\nimport 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatlu_quran/core/khatma/khatma_index.dart';

String fixture() {
  final suras = List<String>.generate(
    114,
    (i) => '<sura index="${i + 1}" ayas="10000" />',
  ).join('\\n');
  final pages = List<String>.generate(
    604,
    (i) => '<page index="${i + 1}" sura="1" aya="${(i * 10) + 1}" />',
  ).join('\n');
  final quarters = List<String>.generate(
    240,
    (i) => '<quarter index="${i + 1}" sura="1" aya="${i + 1}" />',
  ).join('\n');
  final juz = List<String>.generate(
    30,
    (i) => '<juz index="${i + 1}" sura="1" aya="${(i * 10) + 1}" />',
  ).join('\n');
  return '<quran><suras>$suras</suras><pages>$pages</pages><quarters>$quarters</quarters><juzs>$juz</juzs></quran>';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('KhatmaIndex', () {
    test('loads the real Quran metadata shipped with the app', () async {
      final xml = await rootBundle.loadString('assets/quran/quran-data.xml');
      final index = KhatmaIndex.fromXml(xml);
      expect(index.pageStarts, hasLength(604));
      expect(index.quarterStarts, hasLength(240));
      expect(index.juzStarts, hasLength(30));
      expect(index.startsFor(KhatmaDivision.juz), hasLength(30));
      expect(index.startsFor(KhatmaDivision.halfHizb), hasLength(120));
      expect(index.startsFor(KhatmaDivision.hizb), hasLength(60));
    });

    test('all real Quran divisions cover consecutive units without gaps', () async {
      final xml = await rootBundle.loadString('assets/quran/quran-data.xml');
      final index = KhatmaIndex.fromXml(xml);
      for (final division in KhatmaDivision.values) {
        final starts = index.startsFor(division);
        expect(starts.first.surah, 1);
        expect(starts.first.ayah, 1);
        for (var unit = 0; unit < starts.length; unit++) {
          final range = index.rangeFromUnit(
            division: division,
            startIndex: unit,
            unitsCount: 1,
          );
          expect(range.start.surah, starts[unit].surah);
          expect(range.start.ayah, starts[unit].ayah);
          expect(range.endPage, greaterThanOrEqualTo(range.startPage));
          if (unit + 1 < starts.length) {
            expect(range.endExclusive?.surah, starts[unit + 1].surah);
            expect(range.endExclusive?.ayah, starts[unit + 1].ayah);
          } else {
            expect(range.endExclusive, isNull);
            expect(range.endPage, 604);
          }
        }
      }
    });

    test('three juz start at the first juz and stop at the fourth juz marker', () async {
      final xml = await rootBundle.loadString('assets/quran/quran-data.xml');
      final index = KhatmaIndex.fromXml(xml);
      final range = index.rangeFromUnit(
        division: KhatmaDivision.juz,
        startIndex: 0,
        unitsCount: 3,
      );
      expect(range.start.surah, index.juzStarts.first.surah);
      expect(range.start.ayah, index.juzStarts.first.ayah);
      expect(range.endExclusive?.surah, index.juzStarts[3].surah);
      expect(range.endExclusive?.ayah, index.juzStarts[3].ayah);
      expect(range.startPage, index.juzStarts.first.page);
      expect(range.endPage, lessThanOrEqualTo(index.juzStarts[3].page));
    });

    test('loads 604 page starts and 240 quarter starts', () {
      final index = KhatmaIndex.fromXml(fixture());
      expect(index.pageStarts, hasLength(604));
      expect(index.quarterStarts, hasLength(240));
      expect(index.startsFor(KhatmaDivision.halfHizb), hasLength(120));
      expect(index.startsFor(KhatmaDivision.hizb), hasLength(60));
    });

    test('page-based daily ranges end before the next page starts', () {
      final index = KhatmaIndex.fromXml(fixture());
      final range = index.rangeForDay(
        division: KhatmaDivision.page,
        dayIndex: 0,
        unitsPerDay: 20,
      );
      expect(range.startPage, 1);
      expect(range.endPage, 20);
    });

    test('keeps exact Quran positions for daily quarter ranges', () {
      final index = KhatmaIndex.fromXml(fixture());
      final range = index.rangeForDay(
        division: KhatmaDivision.quarterHizb,
        dayIndex: 0,
        unitsPerDay: 3,
      );
      expect(range.startUnit, 1);
      expect(range.endUnit, 3);
      expect(range.start.surah, 1);
      expect(range.endExclusive?.surah, 1);
      expect(range.endExclusive?.ayah, 4);
    });


    test('three daily juz resolve to their exact Quran position and pages', () {
      final index = KhatmaIndex.fromXml(fixture());
      final range = index.rangeForDay(
        division: KhatmaDivision.juz,
        dayIndex: 0,
        unitsPerDay: 3,
      );
      expect(range.startUnit, 1);
      expect(range.endUnit, 3);
      expect(range.start.ayah, 1);
      expect(range.endExclusive?.ayah, 31);
      expect(range.startPage, 1);
      expect(range.endPage, 3);
    });


    test('changing daily amount continues after the exact completed unit', () {
      final index = KhatmaIndex.fromXml(fixture());
      final range = index.rangeFromUnit(
        division: KhatmaDivision.quarterHizb,
        startIndex: 3,
        unitsCount: 4,
      );
      expect(range.startUnit, 4);
      expect(range.endUnit, 7);
      expect(range.start.ayah, 4);
      expect(range.endExclusive?.ayah, 8);
    });

    test('allows multiple unit boundaries on the same Mushaf page', () {
      final xml = fixture().replaceAll(
        '<quarter index="2" sura="1" aya="2" />',
        '<quarter index="2" sura="1" aya="2" />',
      );
      final index = KhatmaIndex.fromXml(xml);
      expect(index.quarterStarts[0].page, index.quarterStarts[1].page);
    });

    test('rejects incomplete or out-of-order metadata', () {
      expect(
        () => KhatmaIndex.fromXml('<quran><page index="1" sura="1" aya="1" /></quran>'),
        throwsFormatException,
      );
      final invalid = fixture().replaceFirst(
        '<quarter index="2" sura="1" aya="2" />',
        '<quarter index="2" sura="1" aya="1" />',
      );
      expect(() => KhatmaIndex.fromXml(invalid), throwsFormatException);
    });

    test('daily chunks partition every unit exactly once for every division', () async {
      final xml = await rootBundle.loadString('assets/quran/quran-data.xml');
      final index = KhatmaIndex.fromXml(xml);
      for (final division in KhatmaDivision.values) {
        final total = index.startsFor(division).length;
        for (final unitsPerDay in [1, 3, 7, total + 5]) {
          var nextUnit = 0;
          while (nextUnit < total) {
            final range = index.rangeFromUnit(
              division: division,
              startIndex: nextUnit,
              unitsCount: unitsPerDay,
            );
            expect(range.startUnit, nextUnit + 1);
            expect(range.endUnit, min(nextUnit + unitsPerDay, total));
            nextUnit = range.endUnit;
          }
          expect(nextUnit, total);
        }
      }
    });

    test('ends before a boundary at the start of a page, but includes a page when the boundary is mid-page', () {
      final index = KhatmaIndex.fromXml(fixture());
      final atPageStart = index.rangeFromUnit(
        division: KhatmaDivision.quarterHizb,
        startIndex: 0,
        unitsCount: 10,
      );
      final midPage = index.rangeFromUnit(
        division: KhatmaDivision.quarterHizb,
        startIndex: 0,
        unitsCount: 11,
      );
      expect(atPageStart.endExclusive?.ayah, 11);
      expect(atPageStart.endPage, 1);
      expect(midPage.endExclusive?.ayah, 12);
      expect(midPage.endPage, 2);
    });

    test('rejects a range starting after all units have been completed', () {
      final index = KhatmaIndex.fromXml(fixture());
      expect(
        () => index.rangeFromUnit(
          division: KhatmaDivision.hizb,
          startIndex: 60,
          unitsCount: 1,
        ),
        throwsRangeError,
      );
    });

    test('returns null end position for the final unit', () {
      final index = KhatmaIndex.fromXml(fixture());
      final range = index.rangeForDay(
        division: KhatmaDivision.hizb,
        dayIndex: 59,
        unitsPerDay: 1,
      );
      expect(range.endExclusive, isNull);
      expect(range.endsAtMushafEnd, isTrue);
    });
  });
}
