import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/core/adhkar/adhkar_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('parses repeat target and defaults it to one', () {
    final repeated = AdhkarItem.fromJson({'text': 'ذكر', 'repeatCount': 3});
    final single = AdhkarItem.fromJson({'text': 'ذكر'});

    expect(repeated.repeatCount, 3);
    expect(single.repeatCount, 1);
  });

  test('loads morning and evening adhkar from the bundled asset', () async {
    final collection = await AdhkarRepository.load();

    expect(collection.morning, isNotEmpty);
    expect(collection.evening, isNotEmpty);
    expect(collection.morning.length, 13);
    expect(collection.evening.length, 14);
    expect(collection.morning.first.isQuran, isTrue);
    expect(collection.morning.first.quranRef, '112:1-4');
  });
}
