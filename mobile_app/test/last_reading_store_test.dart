import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tatlu_quran/core/quran/last_reading_store.dart';
import 'package:tatlu_quran/core/storage/local_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStore.init();
  });

  test('last reading page is saved and restored', () async {
    await LastReadingStore.savePage(257);
    expect(LastReadingStore.page, 257);
  });

  test('last reading page is clamped to valid Mushaf range', () async {
    await LastReadingStore.savePage(900);
    expect(LastReadingStore.page, 604);

    await LastReadingStore.savePage(0);
    expect(LastReadingStore.page, 1);
  });

  test('last reading timestamp updates when a page is saved', () async {
    final before = DateTime.now().toUtc();
    await LastReadingStore.savePage(42);
    final updatedAt = LastReadingStore.lastUpdatedAt;
    final after = DateTime.now().toUtc();

    expect(LastReadingStore.page, 42);
    expect(updatedAt, isNot(DateTime.fromMillisecondsSinceEpoch(0)));
    expect(updatedAt.isBefore(before), isFalse);
    expect(updatedAt.isAfter(after), isFalse);
  });

  test('Quran font size is saved within supported range', () async {
    await LastReadingStore.saveFontSize(28);
    expect(LastReadingStore.fontSize, 28);

    await LastReadingStore.saveFontSize(40);
    expect(LastReadingStore.fontSize, 34);
  });
}
