import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/core/adhkar/adhkar_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads morning and evening adhkar from the bundled asset', () async {
    final collection = await AdhkarRepository.load();

    expect(collection.morning, isNotEmpty);
    expect(collection.evening, isNotEmpty);
    expect(collection.morning.length, 13);
    expect(collection.evening.length, 14);
    expect(collection.morning.first.isQuran, isTrue);
    expect(collection.morning.first.quranRef, '112:1-4');
  });

  test('adhkar count defaults to one and rejects invalid values', () {
    const valid = AdhkarItem(
      text: 'ذكر',
      quranRef: null,
      narrator: null,
      source: '',
      count: 3,
    );
    expect(valid.count, 3);

    final loaded = AdhkarItem.fromJson(const {
      'text': 'ذكر',
      'quranRef': null,
      'narrator': null,
      'source': '',
      'count': 0,
    });
    expect(loaded.count, 1);
  });

  test('bundled adhkar includes supported repetition counts', () async {
    final collection = await AdhkarRepository.load();
    final morningBismillah = collection.morning
        .where((item) => item.text?.startsWith('بِسْمِ') == true);
    expect(morningBismillah.single.count, 3);

    final morningHundred =
        collection.morning.where((item) => item.count == 100);
    expect(morningHundred, hasLength(2));

    final eveningHundred =
        collection.evening.where((item) => item.count == 100);
    expect(eveningHundred, hasLength(2));
  });
}
