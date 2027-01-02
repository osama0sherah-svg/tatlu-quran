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

class SavedItemChange {
  const SavedItemChange({
    required this.itemType,
    required this.itemKey,
    required this.operation,
    required this.payload,
    required this.changedAt,
  });

  final String itemType;
  final String itemKey;
  final String operation;
  final Map<String, dynamic> payload;
  final DateTime changedAt;

  String get key => '$itemType:$itemKey';

  Map<String, dynamic> toJson() => {
        'itemType': itemType,
        'itemKey': itemKey,
        'operation': operation,
        'payload': payload,
        'changedAt': changedAt.toUtc().toIso8601String(),
      };

  factory SavedItemChange.fromJson(Map<String, dynamic> json) {
    final type = json['itemType'] as String;
    final operation = json['operation'] as String;
    final payload = json['payload'];
    if (!const {'bookmark', 'favorite', 'note'}.contains(type) ||
        !const {'upsert', 'delete'}.contains(operation) ||
        payload is! Map) {
      throw const FormatException('سجل مزامنة غير صالح');
    }
    return SavedItemChange(
      itemType: type,
      itemKey: json['itemKey'] as String,
      operation: operation,
      payload: Map<String, dynamic>.from(payload),
      changedAt: DateTime.parse(json['changedAt'] as String),
    );
  }
}

class SavedStore {
  SavedStore._();

  static const String _favoritesKey = 'saved_favorites_v1';
  static const String _bookmarksKey = 'saved_bookmarks_v1';
  static const String _notesKey = 'saved_notes_v1';
  static const String _syncChangesKey = 'saved_item_changes_v1';
  static final Map<String, SavedItemChange> _syncChanges = {};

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
    _syncChanges
      ..clear()
      ..addEntries(_decodeList<SavedItemChange>(
        LocalStore.getString(_syncChangesKey),
        SavedItemChange.fromJson,
      ).map((change) => MapEntry(change.key, change)));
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
    _recordChange('favorite', '${ayah.surah}:${ayah.number}', 'upsert', ayah.toJson());
  }

  static void removeFavorite(int surah, int number) {
    favorites.value = favorites.value
        .where((a) => !(a.surah == surah && a.number == number))
        .toList();
    _saveFavorites();
    _recordChange('favorite', '$surah:$number', 'delete', const {});
  }

  static void addBookmark(int page) {
    if (page < 1 || page > 604 || bookmarks.value.contains(page)) return;
    final updated = <int>[...bookmarks.value, page]..sort();
    bookmarks.value = updated;
    _saveBookmarks();
    _recordChange('bookmark', '$page', 'upsert', {'page': page});
  }

  static void removeBookmark(int page) {
    bookmarks.value = bookmarks.value.where((p) => p != page).toList();
    _saveBookmarks();
    _recordChange('bookmark', '$page', 'delete', const {});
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
    _recordChange('note', '${note.id}', 'upsert', note.toJson());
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
    for (final updated in notes.value) {
      if (updated.id == id) {
        _recordChange('note', '$id', 'upsert', updated.toJson());
        break;
      }
    }
  }

  static void removeNote(int id) {
    notes.value = notes.value.where((n) => n.id != id).toList();
    _saveNotes();
    _recordChange('note', '$id', 'delete', const {});
  }

  /// Returns the locally persisted latest operation for each saved item.
  static List<SavedItemChange> get syncChanges =>
      List.unmodifiable(_syncChanges.values);

  /// Migrates pre-ledger local records as old baseline additions. The epoch
  /// timestamp ensures a real, newer cloud tombstone always wins over stale data.
  static void ensureInitialSyncChanges() {
    final baseline = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    for (final page in bookmarks.value) {
      final key = 'bookmark:$page';
      _syncChanges.putIfAbsent(
        key,
        () => SavedItemChange(
          itemType: 'bookmark',
          itemKey: '$page',
          operation: 'upsert',
          payload: {'page': page},
          changedAt: baseline,
        ),
      );
    }
    for (final ayah in favorites.value) {
      final itemKey = '${ayah.surah}:${ayah.number}';
      _syncChanges.putIfAbsent(
        'favorite:$itemKey',
        () => SavedItemChange(
          itemType: 'favorite',
          itemKey: itemKey,
          operation: 'upsert',
          payload: ayah.toJson(),
          changedAt: baseline,
        ),
      );
    }
    for (final note in notes.value) {
      _syncChanges.putIfAbsent(
        'note:${note.id}',
        () => SavedItemChange(
          itemType: 'note',
          itemKey: '${note.id}',
          operation: 'upsert',
          payload: note.toJson(),
          changedAt: note.updatedAt.toUtc(),
        ),
      );
    }
    _saveSyncChanges();
  }

  /// Merges per-item operations. On equal timestamps, deletion wins safely.
  static void mergeSyncChanges(Iterable<SavedItemChange> remoteChanges) {
    for (final remote in remoteChanges) {
      final local = _syncChanges[remote.key];
      if (local == null ||
          remote.changedAt.isAfter(local.changedAt) ||
          (remote.changedAt.isAtSameMomentAs(local.changedAt) &&
              remote.operation == 'delete' &&
              local.operation != 'delete')) {
        _syncChanges[remote.key] = remote;
      }
    }

    final mergedBookmarks = <int>{};
    final mergedFavorites = <String, SavedAyah>{};
    final mergedNotes = <int, AyahNote>{};
    for (final change in _syncChanges.values) {
      if (change.operation == 'delete') continue;
      switch (change.itemType) {
        case 'bookmark':
          final page = (change.payload['page'] as num?)?.toInt();
          if (page != null && page >= 1 && page <= 604) {
            mergedBookmarks.add(page);
          }
          break;
        case 'favorite':
          try {
            final ayah = SavedAyah.fromJson(change.payload);
            mergedFavorites['${ayah.surah}:${ayah.number}'] = ayah;
          } catch (_) {
            // Ignore malformed remote records without discarding other items.
          }
          break;
        case 'note':
          try {
            final note = AyahNote.fromJson(change.payload);
            mergedNotes[note.id] = note;
          } catch (_) {
            // Ignore malformed remote records without discarding other items.
          }
          break;
      }
    }

    bookmarks.value = mergedBookmarks.toList()..sort();
    favorites.value = mergedFavorites.values.toList();
    notes.value = mergedNotes.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _saveBookmarks();
    _saveFavorites();
    _saveNotes();
    _saveSyncChanges();
  }

  static void _recordChange(
    String type,
    String key,
    String operation,
    Map<String, dynamic> payload,
  ) {
    final change = SavedItemChange(
      itemType: type,
      itemKey: key,
      operation: operation,
      payload: payload,
      changedAt: DateTime.now().toUtc(),
    );
    _syncChanges[change.key] = change;
    _saveSyncChanges();
  }

  static void _saveSyncChanges() {
    LocalStore.setString(
      _syncChangesKey,
      jsonEncode(_syncChanges.values.map((change) => change.toJson()).toList()),
    );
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
