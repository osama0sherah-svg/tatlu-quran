import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/core/audio/reciter_catalog.dart';

void main() {
  test('reciter builds a padded three-digit surah URL', () {
    const reciter = Reciter(
      id: 'test',
      name: 'قارئ تجريبي',
      base: 'https://example.com/audio/',
      pattern: '{base}{surah}.mp3',
    );

    expect(reciter.surahUrl(1), 'https://example.com/audio/001.mp3');
    expect(reciter.surahUrl(114), 'https://example.com/audio/114.mp3');
  });
}
