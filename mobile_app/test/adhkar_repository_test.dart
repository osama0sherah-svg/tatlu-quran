import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/core/adhkar/adhkar_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('parses repeat target and defaults it to one', () {
    final repeated = AdhkarItem.fromJson({'text': 'ذكر', 'repeatCount': 3});
    final single = AdhkarItem.fromJson({'text': 'ذكر'});

    expect(repeated.repeatCount, 3);
    expect(repeated.hasRepeatTarget, isTrue);
    expect(single.repeatCount, 1);
    expect(single.hasRepeatTarget, isFalse);
    final open = AdhkarItem.fromJson({'text': 'سبحان الله', 'isOpenCounter': true});
    expect(open.isOpenCounter, isTrue);
    expect(open.hasRepeatTarget, isFalse);
  });

  test('loads morning and evening adhkar from the bundled asset', () async {
    final collection = await AdhkarRepository.load();

    expect(collection.morning, isNotEmpty);
    expect(collection.evening, isNotEmpty);
    expect(collection.morning.length, 13);
    expect(collection.evening.length, 14);
    expect(collection.afterPrayer.length, 6);
    expect(collection.sleep.length, 1);
    expect(collection.waking.length, 1);
    expect(collection.homeEntry.length, 1);
    expect(collection.homeExit.length, 1);
    expect(collection.mosqueEntry.length, 1);
    expect(collection.mosqueExit.length, 1);
    expect(collection.food.length, 3);
    expect(collection.wudu.length, 1);
    expect(collection.toiletEntry.length, 1);
    expect(collection.toiletExit.length, 1);
    expect(collection.toiletEntry.single.source, contains('142'));
    expect(collection.toiletExit.single.text, 'غُفْرَانَكَ.');
    expect(collection.quranDuas.length, 5);
    expect(collection.tasbih.length, 6);
    expect(collection.tasbih.every((item) => item.isOpenCounter), isTrue);
    expect(collection.quranDuas.first.isQuran, isTrue);
    expect(collection.quranDuas.first.quranRef, '2:201');
    expect(collection.mosqueEntry.single.source, contains('713'));
    expect(collection.afterPrayer[2].repeatCount, 33);
    expect(collection.morning.take(3).every((item) => item.repeatCount == 3), isTrue);
    expect(collection.morning[6].repeatCount, 3);
    expect(collection.morning[9].repeatCount, 3);
    expect(collection.morning[10].repeatCount, 3);
    expect(collection.evening.take(3).every((item) => item.repeatCount == 3), isTrue);
    expect(collection.evening[6].repeatCount, 3);
    expect(collection.evening[9].repeatCount, 3);
    expect(collection.evening[10].repeatCount, 1);
    expect(collection.morning[11].repeatCount, 100);
    expect(collection.morning[12].repeatCount, 100);
    expect(collection.morning[0].repeatSource, contains('5082'));
    expect(collection.morning[0].hasSpecifiedRepeatCount, isTrue);
    expect(collection.morning[3].hasSpecifiedRepeatCount, isFalse);
    expect(collection.afterPrayer[2].repeatSource, contains('597'));
    expect(collection.morning.first.isQuran, isTrue);
    expect(collection.morning.first.quranRef, '112:1-4');
    expect(collection.allItems, isNotEmpty);
    expect(collection.validate, returnsNormally);
  });

  test('rejects malformed Quran references in adhkar content', () {
    final collection = AdhkarCollection(
      name: 'اختبار',
      morning: [
        AdhkarItem.fromJson({
          'text': null,
          'quranRef': '115:1',
          'source': 'القرآن الكريم',
        }),
      ],
      evening: const [],
    );

    expect(collection.validate, throwsFormatException);
  });

  test('requires each item to have either text or a Quran reference', () {
    final collection = AdhkarCollection(
      name: 'اختبار',
      morning: [
        AdhkarItem.fromJson({
          'text': 'ذكر',
          'quranRef': '2:201',
          'source': 'مصدر',
        }),
      ],
      evening: const [],
    );

    expect(collection.validate, throwsFormatException);
  });
}
