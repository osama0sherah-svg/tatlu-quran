import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../quran/last_reading_store.dart';
import '../saved/saved_store.dart';
import '../storage/local_store.dart';
import '../theme/app_theme.dart';

class CloudSyncResult {
  const CloudSyncResult({
    required this.bookmarks,
    required this.favorites,
    required this.notes,
    required this.page,
  });

  final int bookmarks;
  final int favorites;
  final int notes;
  final int page;
}

/// Offline-first synchronization backed by a durable per-item change ledger.
class CloudSyncService {
  CloudSyncService._();

  static Future<CloudSyncResult> syncNow() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) throw StateError('سجّل الدخول أولًا.');
    final userId = user.id;

    // Preserve legacy cloud rows during the one-time transition to the ledger.
    final remoteBookmarks = await client
        .from('bookmarks')
        .select('page')
        .eq('user_id', userId);
    final remoteFavorites = await client
        .from('favorites')
        .select('surah,ayah,page,surah_name,text')
        .eq('user_id', userId);
    final remoteNotes = await client
        .from('notes')
        .select('local_id,title,body,surah,ayah,updated_at')
        .eq('user_id', userId);

    final remoteLedgerRows = await client
        .from('saved_item_changes')
        .select('item_type,item_key,operation,payload,changed_at')
        .eq('user_id', userId);

    final remoteChanges = <SavedItemChange>[
      for (final row in remoteLedgerRows)
        SavedItemChange(
          itemType: row['item_type'] as String,
          itemKey: row['item_key'] as String,
          operation: row['operation'] as String,
          payload: Map<String, dynamic>.from(row['payload'] as Map),
          changedAt: DateTime.parse(row['changed_at'].toString()).toUtc(),
        ),
    ];

    // Legacy rows are treated as baseline state, not newer edits. A durable
    // tombstone from a previous sync therefore always defeats stale legacy data.
    final baseline = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    for (final row in remoteBookmarks) {
      final page = (row['page'] as num).toInt();
      remoteChanges.add(SavedItemChange(
        itemType: 'bookmark',
        itemKey: '$page',
        operation: 'upsert',
        payload: {'page': page},
        changedAt: baseline,
      ));
    }
    for (final row in remoteFavorites) {
      final ayah = SavedAyah(
        surah: (row['surah'] as num).toInt(),
        number: (row['ayah'] as num).toInt(),
        page: (row['page'] as num).toInt(),
        surahName: row['surah_name'] as String? ?? '',
        text: row['text'] as String? ?? '',
      );
      remoteChanges.add(SavedItemChange(
        itemType: 'favorite',
        itemKey: '${ayah.surah}:${ayah.number}',
        operation: 'upsert',
        payload: ayah.toJson(),
        changedAt: baseline,
      ));
    }
    for (final row in remoteNotes) {
      final localId = int.tryParse(row['local_id']?.toString() ?? '');
      if (localId == null) continue;
      final updatedAt = DateTime.tryParse(row['updated_at']?.toString() ?? '') ??
          baseline;
      final note = AyahNote(
        id: localId,
        title: row['title'] as String? ?? '',
        body: row['body'] as String? ?? '',
        updatedAt: updatedAt,
        surah: row['surah'] is num ? (row['surah'] as num).toInt() : null,
        number: row['ayah'] is num ? (row['ayah'] as num).toInt() : null,
      );
      remoteChanges.add(SavedItemChange(
        itemType: 'note',
        itemKey: '$localId',
        operation: 'upsert',
        payload: note.toJson(),
        changedAt: updatedAt.toUtc(),
      ));
    }

    SavedStore.ensureInitialSyncChanges();
    SavedStore.mergeSyncChanges(remoteChanges);

    // Persist every latest operation, including deletions, before updating the
    // legacy materialized tables. Tombstones are never removed by this client.
    final ledgerRows = SavedStore.syncChanges.map((change) => {
          'user_id': userId,
          'item_type': change.itemType,
          'item_key': change.itemKey,
          'operation': change.operation,
          'payload': change.payload,
          'changed_at': change.changedAt.toUtc().toIso8601String(),
        }).toList();
    if (ledgerRows.isNotEmpty) {
      await client.from('saved_item_changes').upsert(
            ledgerRows,
            onConflict: 'user_id,item_type,item_key',
          );
    }

    // Keep the existing tables as active-item materialized views for older
    // app versions and the admin dashboard. The ledger remains authoritative.
    await client.from('bookmarks').delete().eq('user_id', userId);
    final bookmarkRows = SavedStore.bookmarks.value
        .map((page) => {'user_id': userId, 'page': page})
        .toList();
    if (bookmarkRows.isNotEmpty) {
      await client.from('bookmarks').upsert(
            bookmarkRows,
            onConflict: 'user_id,page',
          );
    }

    await client.from('favorites').delete().eq('user_id', userId);
    final favoriteRows = SavedStore.favorites.value
        .map((ayah) => {
              'user_id': userId,
              'surah': ayah.surah,
              'ayah': ayah.number,
              'page': ayah.page,
              'surah_name': ayah.surahName,
              'text': ayah.text,
            })
        .toList();
    if (favoriteRows.isNotEmpty) {
      await client.from('favorites').upsert(
            favoriteRows,
            onConflict: 'user_id,surah,ayah',
          );
    }

    await client.from('notes').delete().eq('user_id', userId);
    final noteRows = SavedStore.notes.value
        .map((note) => {
              'user_id': userId,
              'local_id': note.id.toString(),
              'surah': note.surah,
              'ayah': note.number,
              'title': note.title,
              'body': note.body,
              'updated_at': note.updatedAt.toUtc().toIso8601String(),
            })
        .toList();
    if (noteRows.isNotEmpty) {
      await client.from('notes').upsert(
            noteRows,
            onConflict: 'user_id,local_id',
          );
    }

    final remoteProgress = await client
        .from('reading_progress')
        .select('page,updated_at')
        .eq('user_id', userId)
        .maybeSingle();

    var page = LastReadingStore.page;
    final localUpdated = LastReadingStore.lastUpdatedAt;
    if (remoteProgress != null) {
      final remoteUpdated = DateTime.tryParse(
            remoteProgress['updated_at']?.toString() ?? '',
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      if (remoteUpdated.isAfter(localUpdated)) {
        page = (remoteProgress['page'] as num).toInt().clamp(1, 604).toInt();
        await LastReadingStore.savePage(page);
      }
    }

    await client.from('reading_progress').upsert({
      'user_id': userId,
      'page': page,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');

    final remoteKhatmah = await client
        .from('khatmah_progress')
        .select('start_date,target_days,last_page,updated_at')
        .eq('user_id', userId)
        .maybeSingle();

    var khatmahPage = LocalStore.getInt('khatma_last_page_v1') ?? 0;
    var khatmahDays = LocalStore.getInt('khatma_target_days_v1') ?? 30;
    var khatmahStart = LocalStore.getString('khatma_start_date_v1');
    var khatmahUpdated = DateTime.tryParse(
          LocalStore.getString('khatma_updated_at_v1') ?? '',
        ) ??
        DateTime.fromMillisecondsSinceEpoch(0);

    if (remoteKhatmah != null) {
      final remoteUpdated = DateTime.tryParse(
            remoteKhatmah['updated_at']?.toString() ?? '',
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      if (remoteUpdated.isAfter(khatmahUpdated)) {
        khatmahPage = (remoteKhatmah['last_page'] as num).toInt();
        khatmahDays = (remoteKhatmah['target_days'] as num).toInt();
        khatmahStart = remoteKhatmah['start_date']?.toString();
        khatmahUpdated = remoteUpdated;
        await LocalStore.setInt('khatma_last_page_v1', khatmahPage);
        await LocalStore.setInt('khatma_target_days_v1', khatmahDays);
        if (khatmahStart != null) {
          await LocalStore.setString('khatma_start_date_v1', khatmahStart);
        }
        await LocalStore.setString(
          'khatma_updated_at_v1',
          khatmahUpdated.toUtc().toIso8601String(),
        );
      }
    }

    final startDate =
        DateTime.tryParse(khatmahStart ?? '') ?? DateTime.now();
    await client.from('khatmah_progress').upsert({
      'user_id': userId,
      'start_date': startDate.toIso8601String().substring(0, 10),
      'target_days': khatmahDays,
      'last_page': khatmahPage.clamp(0, 604).toInt(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');

    final theme = switch (themeModeNotifier.value) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await client.from('user_settings').upsert({
      'user_id': userId,
      'theme': theme,
      'quran_font_size': LastReadingStore.fontSize.round(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');

    return CloudSyncResult(
      bookmarks: SavedStore.bookmarks.value.length,
      favorites: SavedStore.favorites.value.length,
      notes: SavedStore.notes.value.length,
      page: page,
    );
  }
}
