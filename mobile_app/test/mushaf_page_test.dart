import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/features/quran/mushaf_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mushaf page assets use the bundled 3-digit naming', () {
    expect(
      MushafPage.pageAssetPath(1),
      'assets/mushaf/001.png',
    );
    expect(
      MushafPage.pageAssetPath(604),
      'assets/mushaf/604.png',
    );
  });

  test('first and last Mushaf pages are bundled PNG images', () async {
    for (final page in [1, MushafPage.totalPages]) {
      final data = await rootBundle.load(MushafPage.pageAssetPath(page));
      final bytes = data.buffer.asUint8List();
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
    }
  });
}
