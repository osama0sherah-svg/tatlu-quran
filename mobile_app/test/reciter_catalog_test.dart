import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/core/audio/reciter_catalog.dart';

void main() {
  test('parses a reciter entry and builds a padded surah URL', () {
    final reciter = Reciter.fromJson({
      'id': 'test-1',
      'name': 'قارئ تجريبي',
      'base': 'https://example.com/audio/',
      'pattern': '{base}{surah}.mp3',
      'surahList': [1, 2, 114],
      'rewayah': 'حفص عن عاصم',
    });

    expect(reciter.surahUrl(1), 'https://example.com/audio/001.mp3');
    expect(reciter.surahUrl(114), 'https://example.com/audio/114.mp3');
    expect(reciter.hasSurah(2), isTrue);
    expect(reciter.availableSurahCount, 3);
    expect(reciter.hasSurah(3), isFalse);
    expect(() => reciter.surahUrl(3), throwsArgumentError);
  });

  test('an unspecified surah list represents all 114 surahs', () {
    final reciter = Reciter.fromJson({
      'id': 'test-all',
      'name': 'قارئ شامل',
      'base': 'https://example.com/audio/',
    });

    expect(reciter.availableSurahCount, 114);
    expect(reciter.hasSurah(114), isTrue);
  });
}


  test('parses the documented MP3Quran v3 reciter response', () {
    final reciters = ReciterCatalog.parseApiResponse({
      'reciters': [
        {
          'id': 1,
          'name': 'إبراهيم الأخضر',
          'moshaf': [
            {
              'id': 1,
              'name': 'حفص عن عاصم - مرتل',
              'server': 'https://server6.mp3quran.net/akdr',
              'surah_total': 3,
              'surah_list': '1,2,114',
            },
            {
              'id': 2,
              'name': 'رواية أخرى',
              'server': 'https://server.example/other/',
              'surah_list': '2,18',
            },
          ],
        },
        {
          'id': 2,
          'name': 'قارئ بلا بيانات صالحة',
          'moshaf': [
            {
              'id': 3,
              'name': 'غير مكتمل',
              'server': '',
              'surah_list': '1,2',
            },
          ],
        },
      ],
    });

    expect(reciters, hasLength(2));
    expect(reciters[0].name, 'إبراهيم الأخضر');
    expect(reciters[0].id, '1-1');
    expect(reciters[0].surahUrl(1),
        'https://server6.mp3quran.net/akdr/001.mp3');
    expect(reciters[0].hasSurah(114), isTrue);
    expect(reciters[0].hasSurah(3), isFalse);
    expect(reciters[1].id, '1-2');
    expect(reciters[1].surahUrl(18),
        'https://server.example/other/018.mp3');
  });

  test('ignores malformed or unavailable recitation entries', () {
    final reciters = ReciterCatalog.parseApiResponse({
      'reciters': [
        {
          'id': 1,
          'name': 'قارئ',
          'moshaf': [
            {
              'id': 1,
              'name': 'بدون قائمة سور',
              'server': 'https://server.example/',
              'surah_list': '',
            },
          ],
        },
      ],
    });

    expect(reciters, isEmpty);
  });
