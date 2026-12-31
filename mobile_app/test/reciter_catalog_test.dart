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
