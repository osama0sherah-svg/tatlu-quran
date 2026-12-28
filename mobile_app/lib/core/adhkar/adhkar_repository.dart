import 'dart:convert';

import 'package:flutter/services.dart';

import '../quran/quran_repository.dart';

class AdhkarItem {
  const AdhkarItem({
    required this.text,
    required this.quranRef,
    required this.narrator,
    required this.source,
    this.count = 1,
  });

  final String? text;
  final String? quranRef;
  final String? narrator;
  final String source;
  final int count;

  bool get isQuran => quranRef != null && quranRef!.isNotEmpty;

  factory AdhkarItem.fromJson(Map<String, dynamic> json) {
    return AdhkarItem(
      text: json['text'] as String?,
      quranRef: json['quranRef'] as String?,
      narrator: json['narrator'] as String?,
      source: json['source'] as String? ?? '',
      count: _parseCount(json['count']),
    );
  }

  static int _parseCount(dynamic value) {
    if (value is int && value > 0) return value;
    return 1;
  }

  String resolveText(QuranRepository quran) {
    final rawRef = quranRef;
    if (rawRef == null || rawRef.isEmpty) return text ?? '';

    final separator = rawRef.indexOf(':');
    if (separator <= 0) return text ?? rawRef;
    final surah = int.tryParse(rawRef.substring(0, separator));
    if (surah == null) return text ?? rawRef;

    final range = rawRef.substring(separator + 1).split('-');
    final first = int.tryParse(range.first);
    final last = int.tryParse(range.length == 1 ? range.first : range.last);
    if (first == null || last == null || last < first) return text ?? rawRef;

    final ayahs = quran
        .ayahsOfSurah(surah)
        .where((ayah) => ayah.number >= first && ayah.number <= last)
        .toList();
    if (ayahs.isEmpty) return text ?? rawRef;
    return ayahs.map((ayah) => ayah.text).join(' ');
  }
}

class AdhkarCollection {
  const AdhkarCollection(
      {required this.name, required this.morning, required this.evening});

  final String name;
  final List<AdhkarItem> morning;
  final List<AdhkarItem> evening;

  factory AdhkarCollection.fromJson(Map<String, dynamic> json) {
    List<AdhkarItem> parse(String key) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AdhkarItem.fromJson)
          .toList(growable: false);
    }

    return AdhkarCollection(
      name: json['name'] as String? ?? 'الأذكار',
      morning: parse('morning'),
      evening: parse('evening'),
    );
  }
}

class AdhkarRepository {
  AdhkarRepository._();

  static const assetPath = 'assets/adhkar/adhkar.json';
  static AdhkarCollection? _cache;

  static Future<AdhkarCollection> load() async {
    final cached = _cache;
    if (cached != null) return cached;

    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('ملف الأذكار ليس بصيغة JSON صحيحة');
    }
    final result = AdhkarCollection.fromJson(decoded);
    if (result.morning.isEmpty && result.evening.isEmpty) {
      throw const FormatException('ملف الأذكار لا يحتوي على أذكار');
    }
    _cache = result;
    return result;
  }
}
