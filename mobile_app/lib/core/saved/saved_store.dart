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

class SavedStore {
  SavedStore._();

  static final ValueNotifier<List<SavedAyah>> favorites =
      ValueNotifier<List<SavedAyah>>(<SavedAyah>[]);

  static final ValueNotifier<List<int>> bookmarks =
      ValueNotifier<List<int>>(<int>[]);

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
}
