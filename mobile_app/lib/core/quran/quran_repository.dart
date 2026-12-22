import 'dart:convert';

import 'package:flutter/services.dart';

class Ayah {
  final int surah;
  final int number;
  final int page;
  final String text;

  const Ayah({
    required this.surah,
    required this.number,
    required this.page,
    required this.text,
  });

  factory Ayah.fromJson(Map<String, dynamic> json) {
    return Ayah(
      surah: json['surah'] as int,
      number: json['number'] as int,
      page: json['page'] as int,
      text: json['text'] as String,
    );
  }
}

class QuranRepository {
  QuranRepository._();

  static final QuranRepository instance = QuranRepository._();

  static const String assetPath = 'assets/quran/quran_uthmani.json';

  List<Ayah>? _cache;

  /// يرجع true لو ملف النص موجود وتم تحميله بنجاح.
  Future<bool> isImported() async {
    final ayahs = await loadAyahs();
    return ayahs.isNotEmpty;
  }

  /// يحمّل كل الآيات مرة واحدة ويحفظها في الذاكرة.
  /// لو الملف غير موجود يرجع قائمة فاضية بدل ما التطبيق يقع.
  Future<List<Ayah>> loadAyahs() async {
    if (_cache != null) return _cache!;

    try {
      final raw = await rootBundle.loadString(assetPath);
      final list = jsonDecode(raw) as List<dynamic>;
      final ayahs = list
          .map((e) => Ayah.fromJson(e as Map<String, dynamic>))
          .toList();
      _cache = ayahs;
      return ayahs;
    } catch (_) {
      return const <Ayah>[];
    }
  }

  /// يرجع آيات صفحة معينة من المصحف (1 إلى 604).
  Future<List<Ayah>> ayahsOfPage(int page) async {
    final all = await loadAyahs();
    return all.where((a) => a.page == page).toList();
  }

  /// يرجع آيات سورة معينة (1 إلى 114).
  Future<List<Ayah>> ayahsOfSurah(int surah) async {
    final all = await loadAyahs();
    return all.where((a) => a.surah == surah).toList();
  }
}
