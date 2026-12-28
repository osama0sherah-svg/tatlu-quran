import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/features/tafsir/tafsir_page.dart';

void main() {
  test('tafseer URLs point to the selected Quran ayah', () {
    expect(
      TafsirPage.buildUri(2, 255).toString(),
      'https://quran.com/2/255/tafsirs',
    );
  });
}
