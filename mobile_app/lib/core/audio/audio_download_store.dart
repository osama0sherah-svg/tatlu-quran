import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reciter_catalog.dart';

class DownloadedSurah {
  const DownloadedSurah({
    required this.reciterId,
    required this.reciterName,
    required this.surah,
    required this.surahName,
    required this.path,
    required this.downloadedAt,
    required this.bytes,
  });

  final String reciterId;
  final String reciterName;
  final int surah;
  final String surahName;
  final String path;
  final DateTime downloadedAt;
  final int bytes;

  Map<String, dynamic> toJson() => {
        'reciterId': reciterId,
        'reciterName': reciterName,
        'surah': surah,
        'surahName': surahName,
        'path': path,
        'downloadedAt': downloadedAt.toIso8601String(),
        'bytes': bytes,
      };

  factory DownloadedSurah.fromJson(Map<String, dynamic> json) {
    final reciterId = json['reciterId'];
    final reciterName = json['reciterName'];
    final surah = json['surah'];
    final surahName = json['surahName'];
    final path = json['path'];
    final downloadedAt = json['downloadedAt'];
    final bytes = json['bytes'] ?? 0;

    if (reciterId is! String || reciterId.trim().isEmpty ||
        reciterName is! String || reciterName.trim().isEmpty ||
        surah is! int || surah < 1 || surah > 114 ||
        surahName is! String || surahName.trim().isEmpty ||
        path is! String || path.trim().isEmpty ||
        downloadedAt is! String ||
        bytes is! int || bytes < 0) {
      throw const FormatException('Invalid downloaded-surah record.');
    }

    return DownloadedSurah(
      reciterId: reciterId,
      reciterName: reciterName,
      surah: surah,
      surahName: surahName,
      path: path,
      downloadedAt: DateTime.parse(downloadedAt),
      bytes: bytes,
    );
  }
}

/// يدير نسخ التلاوات المحفوظة داخل مساحة التطبيق الخاصة دون صلاحية تخزين عامة.
class AudioDownloadStore {
  AudioDownloadStore._();

  static const String _indexKey = 'tatlu_audio_downloads_v1';
  static const String _folderName = 'tatlu_audio';

  static final Map<String, Future<void>> _downloadQueues = {};
  static Future<void> _indexQueue = Future<void>.value();

  static String _key(String reciterId, int surah) => '$reciterId:$surah';

  static Future<T> _withKeyLock<T>(
    String key,
    Future<T> Function() action,
  ) async {
    final previous = _downloadQueues[key] ?? Future<void>.value();
    final release = Completer<void>();
    final queued = previous.then((_) => release.future);
    _downloadQueues[key] = queued;
    await previous;
    try {
      return await action();
    } finally {
      release.complete();
      if (identical(_downloadQueues[key], queued)) {
        _downloadQueues.remove(key);
      }
    }
  }

  static Future<T> _withIndexLock<T>(Future<T> Function() action) async {
    final previous = _indexQueue;
    final release = Completer<void>();
    _indexQueue = release.future;
    await previous;
    try {
      return await action();
    } finally {
      release.complete();
    }
  }

  static Future<Directory> _directory() async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory('${root.path}/$_folderName');
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }

  static Future<Map<String, DownloadedSurah>> _readIndex() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_indexKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return {};
      final result = <String, DownloadedSurah>{};
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        try {
          final entry = DownloadedSurah.fromJson(item);
          if (await File(entry.path).exists()) {
            result[_key(entry.reciterId, entry.surah)] = entry;
          }
        } catch (_) {
          // تجاهل سجل تالف أو ملف محذوف.
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  static Future<void> _writeIndex(Map<String, DownloadedSurah> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _indexKey,
      jsonEncode(entries.values.map((entry) => entry.toJson()).toList()),
    );
  }

  static Future<File?> fileFor(String reciterId, int surah) {
    // امنع فتح الملف أثناء حذفه أو استبداله بتنزيل جديد للسورة نفسها.
    final key = _key(reciterId, surah);
    return _withKeyLock(key, () async {
      final entry = (await _readIndex())[key];
      if (entry == null) return null;
      final file = File(entry.path);
      return await file.exists() ? file : null;
    });
  }

  static Future<bool> isDownloaded(String reciterId, int surah) async {
    return await fileFor(reciterId, surah) != null;
  }

  static Future<List<DownloadedSurah>> list() {
    return _withIndexLock(() async {
      final entries = await _readIndex();
      final result = entries.values.toList()
        ..sort((a, b) {
          final surahOrder = a.surah.compareTo(b.surah);
          return surahOrder != 0
              ? surahOrder
              : a.reciterName.compareTo(b.reciterName);
        });
      await _writeIndex(entries);
      return result;
    });
  }

  static Future<DownloadedSurah> download({
    required Reciter reciter,
    required int surah,
    required String surahName,
  }) async {
    final key = _key(reciter.id, surah);
    return _withKeyLock(
      key,
      () => _downloadUnlocked(
        reciter: reciter,
        surah: surah,
        surahName: surahName,
      ),
    );
  }

  static Future<DownloadedSurah> _downloadUnlocked({
    required Reciter reciter,
    required int surah,
    required String surahName,
  }) async {
    if (!reciter.hasSurah(surah)) {
      throw StateError('السورة غير متاحة للقارئ المختار.');
    }

    final uri = Uri.parse(reciter.surahUrl(surah));
    if (uri.scheme != 'https' || uri.host.isEmpty) {
      throw const HttpException('رابط التلاوة غير آمن أو غير صالح.');
    }

    final directory = await _directory();
    // ترميز UTF-8 بصيغة Base64 URL-safe يمنع تصادم معرّفات مختلفة
    // بعد تنظيف الأحرف، مع الاحتفاظ باسم ملف آمن.
    final safeId = base64Url.encode(utf8.encode(reciter.id)).replaceAll('=', '');
    final file = File(
      "${directory.path}/${safeId}_${surah.toString().padLeft(3, '0')}.mp3",
    );
    final temporaryFile = File('${file.path}.part');
    final client = http.Client();
    IOSink? sink;
    var downloadedBytes = 0;

    try {
      // إزالة بقايا تنزيل سابق انقطع قبل اكتماله.
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }

      final request = http.Request('GET', uri);
      request.headers['Accept'] = 'audio/mpeg,audio/*;q=0.9,*/*;q=0.1';
      final response = await client.send(request).timeout(
        const Duration(minutes: 4),
      );
      if (response.statusCode != 200) {
        throw HttpException(
          'تعذر تنزيل ملف التلاوة (${response.statusCode}).',
          uri: uri,
        );
      }

      sink = temporaryFile.openWrite();
      await for (final chunk in response.stream.timeout(
        const Duration(minutes: 4),
      )) {
        downloadedBytes += chunk.length;
        sink.add(chunk);
      }
      await sink.flush();
      await sink.close();
      sink = null;

      if (downloadedBytes == 0 ||
          (response.contentLength != null &&
              response.contentLength! > 0 &&
              downloadedBytes != response.contentLength)) {
        throw const HttpException('ملف التلاوة غير مكتمل أو فارغ.');
      }

      await temporaryFile.rename(file.path);
    } catch (_) {
      // لا نسمح لفشل إغلاق/حذف الملف المؤقت بإخفاء خطأ التنزيل الأصلي.
      try {
        await sink?.close();
      } catch (_) {
        // نتبع بمحاولة حذف الملف المؤقت.
      }
      try {
        if (await temporaryFile.exists()) {
          await temporaryFile.delete();
        }
      } catch (_) {
        // ستتم إزالة أي بقايا في محاولة التنزيل التالية.
      }
      rethrow;
    } finally {
      client.close();
    }

    final entry = DownloadedSurah(
      reciterId: reciter.id,
      reciterName: reciter.name,
      surah: surah,
      surahName: surahName,
      path: file.path,
      downloadedAt: DateTime.now(),
      bytes: downloadedBytes,
    );

    await _withIndexLock(() async {
      final entries = await _readIndex();
      entries[_key(reciter.id, surah)] = entry;
      await _writeIndex(entries);
    });
    return entry;
  }

  static Future<void> remove(DownloadedSurah entry) {
    final key = _key(entry.reciterId, entry.surah);
    return _withKeyLock(key, () async {
      final file = File(entry.path);
      if (await file.exists()) await file.delete();
      await _withIndexLock(() async {
        final entries = await _readIndex();
        entries.remove(key);
        await _writeIndex(entries);
      });
    });
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} كيلوبايت';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} ميجابايت';
  }
}
