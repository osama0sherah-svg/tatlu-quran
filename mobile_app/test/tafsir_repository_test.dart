import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/core/quran/tafsir_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads the Muyassar tafsir for individual ayahs', () async {
    final first = await TafsirRepository.forAyah(1, 1);
    final last = await TafsirRepository.forAyah(114, 6);

    expect(first, isNotNull);
    expect(first, isNotEmpty);
    expect(last, isNotNull);
    expect(last, isNotEmpty);
  });

  test('returns null for invalid or unavailable ayah references', () async {
    expect(await TafsirRepository.forAyah(0, 1), isNull);
    expect(await TafsirRepository.forAyah(115, 1), isNull);
    expect(await TafsirRepository.forAyah(1, 999), isNull);
  });
}
