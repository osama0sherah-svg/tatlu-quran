import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/core/quran/quran_repository.dart';

void main() {
  test('Quran repository constants match the standard Mushaf', () {
    expect(QuranRepository.ayahCount, 6236);
    expect(QuranRepository.pageCount, 604);
  });
}
