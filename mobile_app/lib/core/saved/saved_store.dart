import 'package:flutter/foundation.dart';

class SavedAyah {
  const SavedAyah({
    required this.surah,
    required this.number,
    required this.page,
    required this.surahName,
    required this.text,
  });

  final int surah;
  final int number;
  final int page;
  final String surahName;
  final String text;
}

class AyahNote {
  const AyahNote({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String body;
  final DateTime updatedAt;
}

class SavedStore {
  SavedStore._();

  static final ValueNotifier<List<SavedAyah>> favorites =
      ValueNotifier<List<SavedAyah>>(<SavedAyah>[]);

  static final ValueNotifier<List<int>> bookmarks =
      ValueNotifier<List<int>>(<int>[]);

  static final ValueNotifier<List<AyahNote>> notes =
      ValueNotifier<List<AyahNote>>(<AyahNote>[]);

  static bool isFavorite(int surah, int number) {
    return favorites.value.any((a) => a.surah == surah && a.number == number);
  }

  static void toggleFavorite(SavedAyah ayah) {
    if (isFavorite(ayah.surah, ayah.number)) {
      removeFavorite(ayah.surah, ayah.number);
      return;
    }
    favorites.value = [...favorites.value, ayah];
  }

  static void removeFavorite(int surah, int number) {
    favorites.value = favorites.value
        .where((a) => !(a.surah == surah && a.number == number))
        .toList();
  }

  static void addBookmark(int page) {
    if (bookmarks.value.contains(page)) return;
    final updated = <int>[...bookmarks.value, page]..sort();
    bookmarks.value = updated;
  }

  static void removeBookmark(int page) {
    bookmarks.value = bookmarks.value.where((p) => p != page).toList();
  }

  static void addNote({required String title, required String body}) {
    final now = DateTime.now();
    final note = AyahNote(
      id: now.microsecondsSinceEpoch,
      title: title.trim(),
      body: body.trim(),
      updatedAt: now,
    );
    notes.value = [note, ...notes.value];
  }

  static void updateNote(int id, {required String title, required String body}) {
    notes.value = notes.value.map((n) {
      if (n.id != id) return n;
      return AyahNote(
        id: n.id,
        title: title.trim(),
        body: body.trim(),
        updatedAt: DateTime.now(),
      );
    }).toList();
  }

  static void removeNote(int id) {
    notes.value = notes.value.where((n) => n.id != id).toList();
  }
}
