import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../storage/local_store.dart';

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

  Map<String, dynamic> toJson() => {
        'surah': surah,
        'number': number,
        'page': page,
        'surahName': surahName,
        'text': text,
      };

  factory SavedAyah.fromJson(Map<String, dynamic> json) {
    return SavedAyah(
      surah: json['surah'] as int,
      number: json['number'] as int,
      page: json['page'] as int,
      surahName: json['surahName'] as String,
      text: json['text'] as String,
    );
  }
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AyahNote.fromJson(Map<String, dynamic> json) {
    return AyahNote(
      id: json['id'] as int,
      title: json['title'] as String,
      body: json['body'] as String,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class SavedStore {
  SavedStore._();

  static const String _favoritesKey = 'saved_favorites_v1';
  static const String _bookmarksKey = 'saved_bookmarks_v1';
  static const String _notesKey = 'saved_notes_v1';

  static final ValueNotifier<List<SavedAyah>> favorites =
      ValueNotifier<List<SavedAyah>>(<SavedAyah>[]);

  static final ValueNotifier<List<int>> bookmarks =
      ValueNotifier<List<int>>(<int>[]);

  static final ValueNotifier<List<AyahNote>> notes =
      ValueNotifier<List<AyahNote>>(<AyahNote>[]);

  /// يُستدعى مرة واحدة عند بدء التطبيق بعد LocalStore.init().
  static Future<void> load() async {
    favorites.value = _decodeList<SavedAyah>(
      LocalStore.getString(_favoritesKey),
      SavedAyah.fromJson,
    );
    bookmarks.value = _decodeInts(LocalStore.getString(_bookmarksKey));
    notes.value = _decodeList<AyahNote>(
      LocalStore.getString(_notesKey),
      AyahNote.fromJson,
    );
  }

  static bool isFavorite(int surah, int number) {
    return favorites.value.any((a) => a.surah == surah && a.number == number);
  }

  static void toggleFavorite(SavedAyah ayah) {
    if (isFavorite(ayah.surah, ayah.number)) {
      removeFavorite(ayah.surah, ayah.number);
      return;
    }
    favorites.value = [...favorites.value, ayah];
    _saveFavorites();
  }

  static void removeFavorite(int surah, int number) {
    favorites.value = favorites.value
        .where((a) => !(a.surah == surah && a.number == number))
        .toList();
    _saveFavorites();
  }

  static void addBookmark(int page) {
    if (bookmarks.value.contains(page)) return;
    final updated = <int>[...bookmarks.value, page]..sort();
    bookmarks.value = updated;
    _saveBookmarks();
  }

  static void removeBookmark(int page) {
    bookmarks.value = bookmarks.value.where((p) => p != page).toList();
    _saveBookmarks();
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
    _saveNotes();
  }

  static void updateNote(int id,
      {required String title, required String body}) {
    notes.value = notes.value.map((n) {
      if (n.id != id) return n;
      return AyahNote(
        id: n.id,
        title: title.trim(),
        body: body.trim(),
        updatedAt: DateTime.now(),
      );
    }).toList();
    _saveNotes();
  }

  static void removeNote(int id) {
    notes.value = notes.value.where((n) => n.id != id).toList();
    _saveNotes();
  }

  // ---------- الحفظ ----------

  static void _saveFavorites() {
    final raw = jsonEncode(favorites.value.map((a) => a.toJson()).toList());
    LocalStore.setString(_favoritesKey, raw);
  }

  static void _saveBookmarks() {
    LocalStore.setString(_bookmarksKey, jsonEncode(bookmarks.value));
  }

  static void _saveNotes() {
    final raw = jsonEncode(notes.value.map((n) => n.toJson()).toList());
    LocalStore.setString(_notesKey, raw);
  }

  // ---------- القراءة ----------

  static List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    if (raw == null || raw.isEmpty) return <T>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <T>[];
      final result = <T>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          try {
            result.add(fromJson(item));
          } catch (_) {
            // نتجاهل العنصر التالف ونكمل بقية البيانات.
          }
        }
      }
      return result;
    } catch (_) {
      return <T>[];
    }
  }

  static List<int> _decodeInts(String? raw) {
    if (raw == null || raw.isEmpty) return <int>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <int>[];
      return decoded.whereType<int>().toList()..sort();
    } catch (_) {
      return <int>[];
    }
  }
}
