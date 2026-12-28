import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/features/quran/mushaf_page.dart';

void main() {
  test('mushaf page image URLs use the official 3-digit naming', () {
    expect(
      MushafPage.pageImageUrl(1),
      'https://files.quran.app/hafs/madani_1421/page001.png',
    );
    expect(
      MushafPage.pageImageUrl(604),
      'https://files.quran.app/hafs/madani_1421/page604.png',
    );
  });
}
