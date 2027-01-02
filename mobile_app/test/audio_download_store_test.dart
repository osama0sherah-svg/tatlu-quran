import 'package:flutter_test/flutter_test.dart';
import 'package:tatlu_quran/core/audio/audio_download_store.dart';

void main() {
  group('DownloadedSurah', () {
    final timestamp = DateTime.utc(2027, 1, 2, 7).toIso8601String();

    test('round-trips a valid downloaded-surah record', () {
      final original = DownloadedSurah(
        reciterId: 'reciter-1',
        reciterName: 'قارئ تجريبي',
        surah: 2,
        surahName: 'البقرة',
        path: '/app/tatlu_audio/reciter_002.mp3',
        downloadedAt: DateTime.parse(timestamp),
        bytes: 12345,
      );

      final restored = DownloadedSurah.fromJson(original.toJson());

      expect(restored.reciterId, original.reciterId);
      expect(restored.reciterName, original.reciterName);
      expect(restored.surah, original.surah);
      expect(restored.surahName, original.surahName);
      expect(restored.path, original.path);
      expect(restored.downloadedAt, original.downloadedAt);
      expect(restored.bytes, original.bytes);
    });

    test('rejects a surah number outside the Quran range', () {
      expect(
        () => DownloadedSurah.fromJson({
          'reciterId': 'reciter-1',
          'reciterName': 'قارئ',
          'surah': 115,
          'surahName': 'غير صالحة',
          'path': '/tmp/audio.mp3',
          'downloadedAt': timestamp,
          'bytes': 100,
        }),
        throwsFormatException,
      );
    });


    test('rejects a missing byte count', () {
      expect(
        () => DownloadedSurah.fromJson({
          'reciterId': 'reciter-1',
          'reciterName': 'قارئ',
          'surah': 1,
          'surahName': 'الفاتحة',
          'path': '/tmp/audio.mp3',
          'downloadedAt': timestamp,
        }),
        throwsFormatException,
      );
    });

    test('rejects an invalid download timestamp', () {
      expect(
        () => DownloadedSurah.fromJson({
          'reciterId': 'reciter-1',
          'reciterName': 'قارئ',
          'surah': 1,
          'surahName': 'الفاتحة',
          'path': '/tmp/audio.mp3',
          'downloadedAt': 'not-a-date',
          'bytes': 100,
        }),
        throwsFormatException,
      );
    });

    test('accepts the first and last surah numbers', () {
      final base = <String, dynamic>{
        'reciterId': 'reciter-1',
        'reciterName': 'قارئ',
        'surahName': 'سورة',
        'path': '/tmp/audio.mp3',
        'downloadedAt': timestamp,
        'bytes': 0,
      };

      expect(
        DownloadedSurah.fromJson({...base, 'surah': 1}).surah,
        1,
      );
      expect(
        DownloadedSurah.fromJson({...base, 'surah': 114}).surah,
        114,
      );
    });

    test('rejects missing or invalid persisted fields', () {
      expect(
        () => DownloadedSurah.fromJson({
          'reciterId': '',
          'reciterName': 'قارئ',
          'surah': 1,
          'surahName': 'الفاتحة',
          'path': '/tmp/audio.mp3',
          'downloadedAt': timestamp,
          'bytes': -1,
        }),
        throwsFormatException,
      );
    });
  });
}
