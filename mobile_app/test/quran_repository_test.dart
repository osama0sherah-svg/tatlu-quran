import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/core/quran/quran_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Quran repository constants match the standard Mushaf', () {
    expect(QuranRepository.ayahCount, 6236);
    expect(QuranRepository.pageCount, 604);
  });

  test('loads all ayahs and maps every page without gaps', () async {
    final repository = QuranRepository();
    final ayahs = await repository.loadAyahs();

    expect(ayahs, hasLength(6236));
    expect(ayahs.first.surah, 1);
    expect(ayahs.first.number, 1);
    expect(ayahs.last.surah, 114);
    expect(ayahs.last.number, 6);
    expect(ayahs.last.page, 604);

    expect(repository.ayahsOfPage(120).last.number, 77);
    expect(repository.ayahsOfPage(121).first.number, 78);

    for (var page = 1; page <= QuranRepository.pageCount; page++) {
      expect(
        repository.ayahsOfPage(page),
        isNotEmpty,
        reason: 'الصفحة $page يجب أن تحتوي على آيات',
      );
    }
  });

  test('ayah reference lookup returns the exact ayah and rejects invalid references', () async {
    final repository = QuranRepository();
    await repository.loadAyahs();

    final ayah = repository.ayahByReference(2, 255);
    expect(ayah, isNotNull);
    expect(ayah!.surah, 2);
    expect(ayah.number, 255);
    expect(ayah.page, inInclusiveRange(1, 604));
    expect(repository.ayahsOfPage(ayah.page), contains(ayah));
    expect(repository.ayahByReference(0, 1), isNull);
    expect(repository.ayahByReference(115, 1), isNull);
    expect(repository.ayahByReference(2, 300), isNull);
  });

  test('surah ayah numbering is sequential and page mapping is valid', () async {
    final repository = QuranRepository();
    await repository.loadAyahs();

    for (var surah = 1; surah <= 114; surah++) {
      final ayahs = repository.ayahsOfSurah(surah);
      expect(ayahs, isNotEmpty, reason: 'السورة $surah يجب أن تكون موجودة');

      for (var index = 0; index < ayahs.length; index++) {
        expect(
          ayahs[index].number,
          index + 1,
          reason: 'ترقيم آيات السورة $surah يجب أن يكون متسلسلًا',
        );
        expect(ayahs[index].page, inInclusiveRange(1, 604));
      }
    }
  });
}
