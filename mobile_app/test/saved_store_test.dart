import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tatlu_quran/core/saved/saved_store.dart';
import 'package:tatlu_quran/core/storage/local_store.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStore.init();
  });

  test('rejects saved ayahs outside Quran ranges', () {
    expect(
      () => SavedAyah.fromJson({
        'surah': 115,
        'number': 1,
        'page': 1,
        'surahName': 'اختبار',
        'text': 'نص',
      }),
      throwsFormatException,
    );
    expect(
      () => SavedAyah.fromJson({
        'surah': 1,
        'number': 1,
        'page': 605,
        'surahName': 'الفاتحة',
        'text': 'نص',
      }),
      throwsFormatException,
    );
  });

  test('accepts valid ayah-linked notes and rejects partial links', () {
    final note = AyahNote.fromJson({
      'id': 1,
      'title': 'تدبر',
      'body': 'ملاحظة',
      'updatedAt': '2026-12-31T00:00:00.000',
      'surah': 2,
      'number': 255,
    });
    expect(note.isLinkedToAyah, isTrue);
    expect(
      () => AyahNote.fromJson({
        'id': 2,
        'title': '',
        'body': 'ملاحظة',
        'updatedAt': '2026-12-31T00:00:00.000',
        'surah': 2,
      }),
      throwsFormatException,
    );
  });

  test('linked notes keep their ayah reference when edited', () {
    SavedStore.notes.value = [];
    SavedStore.addAyahNote(
      surah: 2,
      number: 255,
      title: 'تدبر',
      body: 'الملاحظة الأولى',
    );
    final original = SavedStore.notes.value.single;

    expect(SavedStore.notesForAyah(2, 255), hasLength(1));
    SavedStore.updateNote(
      original.id,
      title: 'تدبر محدث',
      body: 'الملاحظة بعد التعديل',
    );

    final updated = SavedStore.notes.value.single;
    expect(updated.title, 'تدبر محدث');
    expect(updated.body, 'الملاحظة بعد التعديل');
    expect(updated.isLinkedToAyah, isTrue);
    expect(updated.surah, 2);
    expect(updated.number, 255);
    expect(SavedStore.notesForAyah(2, 255), hasLength(1));
  });

  test('bookmarks accept only unique pages from 1 to 604', () async {
    SavedStore.bookmarks.value = [];
    SavedStore.addBookmark(0);
    SavedStore.addBookmark(605);
    SavedStore.addBookmark(12);
    SavedStore.addBookmark(12);
    SavedStore.addBookmark(604);
    expect(SavedStore.bookmarks.value, [12, 604]);
  });
}
