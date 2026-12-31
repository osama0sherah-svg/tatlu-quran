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
    final surah = json['surah'] as int;
    final number = json['number'] as int;
    final page = json['page'] as int;
    final surahName = json['surahName'] as String;
    final text = json['text'] as String;
    if (surah < 1 || surah > 114 || number < 1 ||
        page < 1 || page > 604 || text.trim().isEmpty) {
      throw const FormatException('بيانات الآية المحفوظة خارج النطاق');
    }
    return SavedAyah(
      surah: surah,
      number: number,
      page: page,
      surahName: surahName,
      text: text,
    );
  }
}

class AyahNote {
  const AyahNote({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
    this.surah,
    this.number,
  });

  final int id;
  final String title;
  final String body;
  final DateTime updatedAt;

  /// رقم السورة المرتبطة بالملاحظة. null للملاحظات القديمة أو العامة.
  final int? surah;

  /// رقم الآية المرتبطة بالملاحظة. null للملاحظات القديمة أو العامة.
  final int? number;

  bool get isLinkedToAyah => surah != null && number != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'updatedAt': updatedAt.toIso8601String(),
        if (surah != null) 'surah': surah,
        if (number != null) 'number': number,
      };

  factory AyahNote.fromJson(Map<String, dynamic> json) {
    final rawSurah = json['surah'];
    final rawNumber = json['number'];
    if ((rawSurah == null) != (rawNumber == null) ||
        (rawSurah != null &&
            (rawSurah is! int || rawSurah < 1 || rawSurah > 114)) ||
        (rawNumber != null && (rawNumber is! int || rawNumber < 1))) {
      throw const FormatException('ربط الملاحظة بالآية غير صالح');
    }
    return AyahNote(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      surah: rawSurah as int?,
      number: rawNumber as int?,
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
    if (page < 1 || page > 604 || bookmarks.value.contains(page)) return;
    final updated = <int>[...bookmarks.value, page]..sort();
    bookmarks.value = updated;
    _saveBookmarks();
  }

  static void removeBookmark(int page) {
    bookmarks.value = bookmarks.value.where((p) => p != page).toList();
    _saveBookmarks();
  }

  /// ملاحظة عامة، أو ملاحظة مرتبطة بآية إذا مُرّر surah و number.
  static void addNote({
    required String title,
    required String body,
    int? surah,
    int? number,
  }) {
    if ((surah == null) != (number == null) ||
        (surah != null && (surah < 1 || surah > 114)) ||
        (number != null && number < 1)) {
      throw ArgumentError('يجب تحديد سورة وآية صحيحتين معًا');
    }
    final now = DateTime.now();
    final note = AyahNote(
      id: now.microsecondsSinceEpoch,
      title: title.trim(),
      body: body.trim(),
      updatedAt: now,
      surah: surah,
      number: number,
    );
    notes.value = [note, ...notes.value];
    _saveNotes();
  }

  /// اختصار لإضافة ملاحظة مرتبطة بآية محددة.
  static void addAyahNote({
    required int surah,
    required int number,
    required String title,
    required String body,
  }) {
    addNote(title: title, body: body, surah: surah, number: number);
  }

  /// يرجع ملاحظات آية معينة، الأحدث أولًا.
  static List<AyahNote> notesForAyah(int surah, int number) {
    return notes.value
        .where((n) => n.surah == surah && n.number == number)
        .toList();
  }

  /// يعدّل نص الملاحظة، ويحتفظ بربطها بالآية إن وُجد.
  static void updateNote(
    int id, {
    required String title,
    required String body,
  }) {
    notes.value = notes.value.map((n) {
      if (n.id != id) return n;
      return AyahNote(
        id: n.id,
        title: title.trim(),
        body: body.trim(),
        updatedAt: DateTime.now(),
        surah: n.surah,
        number: n.number,
      );
    }).toList();
    _saveNotes();
  }

  static void removeNote(int id) {
    notes.value = notes.value.where((n) => n.id != id).toList();
    _saveNotes();
  }

  /// يدمج بيانات الحساب السحابية مع البيانات المحلية دون حذف عناصر أي جهاز.
  static void mergeCloudData({
    required List<int> cloudBookmarks,
    required List<SavedAyah> cloudFavorites,
    required List<AyahNote> cloudNotes,
  }) {
    final mergedBookmarks = <int>{...bookmarks.value, ...cloudBookmarks}.toList()
      ..sort();
    final favoriteMap = <String, SavedAyah>{
      for (final item in favorites.value)
        '${item.surah}:${item.number}': item,
      for (final item in cloudFavorites)
        '${item.surah}:${item.number}': item,
    };
    final noteMap = <int, AyahNote>{};
    for (final note in [...notes.value, ...cloudNotes]) {
      final existing = noteMap[note.id];
      if (existing == null || note.updatedAt.isAfter(existing.updatedAt)) {
        noteMap[note.id] = note;
      }
    }

    bookmarks.value = mergedBookmarks;
    favorites.value = favoriteMap.values.toList();
    notes.value = noteMap.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _saveBookmarks();
    _saveFavorites();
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
      return decoded
          .whereType<int>()
          .where((page) => page >= 1 && page <= 604)
          .toSet()
          .toList()
        ..sort();
    } catch (_) {
      return <int>[];
    }
  }
}
