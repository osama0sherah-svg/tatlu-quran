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
  test('saved-item deletions persist as sync tombstones', () async {
    SavedStore.bookmarks.value = [];
    SavedStore.addBookmark(503);
    SavedStore.removeBookmark(503);

    var change = SavedStore.syncChanges
        .singleWhere((item) => item.key == 'bookmark:503');
    expect(change.operation, 'delete');

    await SavedStore.load();
    change = SavedStore.syncChanges
        .singleWhere((item) => item.key == 'bookmark:503');
    expect(change.operation, 'delete');
    expect(SavedStore.bookmarks.value, isNot(contains(503)));
  });

  test('a newer remote tombstone defeats a stale local bookmark', () {
    SavedStore.bookmarks.value = [];
    SavedStore.addBookmark(502);
    final deletion = SavedItemChange(
      itemType: 'bookmark',
      itemKey: '502',
      operation: 'delete',
      payload: const {},
      changedAt: DateTime.now().toUtc().add(const Duration(minutes: 1)),
    );

    SavedStore.mergeSyncChanges([deletion]);

    expect(SavedStore.bookmarks.value, isNot(contains(502)));
    expect(
      SavedStore.syncChanges
          .singleWhere((item) => item.key == 'bookmark:502')
          .operation,
      'delete',
    );
  });

  test('a later explicit re-add supersedes an earlier tombstone', () {
    final deletion = SavedItemChange(
      itemType: 'bookmark',
      itemKey: '501',
      operation: 'delete',
      payload: const {},
      changedAt: DateTime.now().toUtc(),
    );
    final reAdd = SavedItemChange(
      itemType: 'bookmark',
      itemKey: '501',
      operation: 'upsert',
      payload: const {'page': 501},
      changedAt: DateTime.now().toUtc().add(const Duration(minutes: 1)),
    );

    SavedStore.mergeSyncChanges([deletion, reAdd]);

    expect(SavedStore.bookmarks.value, contains(501));
    expect(
      SavedStore.syncChanges
          .singleWhere((item) => item.key == 'bookmark:501')
          .operation,
      'upsert',
    );
  });

  test('favorite and note removals are retained in the sync ledger', () {
    final ayah = SavedAyah(
      surah: 2,
      number: 255,
      page: 42,
      surahName: 'البقرة',
      text: 'آية اختبار',
    );
    SavedStore.toggleFavorite(ayah);
    SavedStore.removeFavorite(2, 255);
    expect(
      SavedStore.syncChanges
          .singleWhere((item) => item.key == 'favorite:2:255')
          .operation,
      'delete',
    );

    SavedStore.addNote(title: 'تدبر', body: 'نص الملاحظة');
    final noteId = SavedStore.notes.value.first.id;
    SavedStore.removeNote(noteId);
    expect(
      SavedStore.syncChanges
          .singleWhere((item) => item.key == 'note:$noteId')
          .operation,
      'delete',
    );
  });

  test('deletion wins when two operations have the same timestamp', () {
    final timestamp = DateTime.utc(2027, 1, 2, 12);
    final addition = SavedItemChange(
      itemType: 'bookmark',
      itemKey: '500',
      operation: 'upsert',
      payload: const {'page': 500},
      changedAt: timestamp,
    );
    final deletion = SavedItemChange(
      itemType: 'bookmark',
      itemKey: '500',
      operation: 'delete',
      payload: const {},
      changedAt: timestamp,
    );

    SavedStore.mergeSyncChanges([addition, deletion]);

    expect(SavedStore.bookmarks.value, isNot(contains(500)));
    expect(
      SavedStore.syncChanges
          .singleWhere((item) => item.key == 'bookmark:500')
          .operation,
      'delete',
    );
  });

}
