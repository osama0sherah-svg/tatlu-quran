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
}
