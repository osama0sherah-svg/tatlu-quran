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

  test('an unspecified surah list does not assume all surahs exist', () {
    final reciter = Reciter.fromJson({
      'id': 'test-unknown',
      'name': 'قارئ غير محدد',
      'base': 'https://example.com/audio/',
    });

    expect(reciter.availableSurahCount, 0);
    expect(reciter.hasSurah(114), isFalse);
    expect(() => reciter.surahUrl(1), throwsArgumentError);
  });

  test('rejects a non-HTTPS final audio URL', () {
    final reciter = Reciter.fromJson({
      'id': 'test-insecure',
      'name': 'قارئ غير آمن',
      'base': 'http://example.com/audio/',
      'surahList': [1],
    });

    expect(() => reciter.surahUrl(1), throwsFormatException);
  });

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

  test('ignores malformed rows and non-HTTPS audio servers', () {
    final reciters = ReciterCatalog.parseApiResponse({
      'reciters': [
        'invalid row',
        {
          'id': 7,
          'name': 'قارئ صالح',
          'moshaf': [
            null,
            {
              'id': 1,
              'name': 'خادم غير آمن',
              'server': 'http://server.example/',
              'surah_list': '1,2',
            },
            {
              'id': 2,
              'name': 'تلاوة صالحة',
              'server': 'https://server.example/audio',
              'surah_list': '1,2,114',
            },
          ],
        },
      ],
    });

    expect(reciters, hasLength(1));
    expect(reciters.single.id, '7-2');
    expect(reciters.single.surahUrl(114),
        'https://server.example/audio/114.mp3');
  });

  test('returns an empty list for an API error envelope', () {
    expect(
      ReciterCatalog.parseApiResponse({'Errors': ['temporary error']}),
      isEmpty,
    );
    expect(ReciterCatalog.parseApiResponse({'reciters': 'invalid'}), isEmpty);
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
}
