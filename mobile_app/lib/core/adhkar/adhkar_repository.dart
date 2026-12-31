import 'dart:convert';

import 'package:flutter/services.dart';

import '../quran/quran_repository.dart';

class AdhkarItem {
  const AdhkarItem({
    required this.text,
    required this.quranRef,
    required this.narrator,
    required this.source,
    this.repeatCount = 1,
    this.isOpenCounter = false,
  });

  final String? text;
  final String? quranRef;
  final String? narrator;
  final String source;
  final int repeatCount;
  final bool isOpenCounter;

  bool get isQuran => quranRef != null && quranRef!.isNotEmpty;

  factory AdhkarItem.fromJson(Map<String, dynamic> json) {
    return AdhkarItem(
      text: json['text'] as String?,
      quranRef: json['quranRef'] as String?,
      narrator: json['narrator'] as String?,
      source: json['source'] as String? ?? '',
      repeatCount: (json['repeatCount'] as num?)?.toInt().clamp(1, 999).toInt() ?? 1,
      isOpenCounter: json['isOpenCounter'] as bool? ?? false,
    );
  }

  void validate(String section, int index) {
    final hasText = text != null && text!.trim().isNotEmpty;
    final hasQuranRef = quranRef != null && quranRef!.trim().isNotEmpty;
    if (hasText == hasQuranRef) {
      throw FormatException(
        'يجب أن يحتوي الذكر على نص أو مرجع قرآني واحد فقط: $section[$index]',
      );
    }
    if (source.trim().isEmpty) {
      throw FormatException('مصدر الذكر غير محدد: $section[$index]');
    }
    if (repeatCount < 1 || repeatCount > 999) {
      throw FormatException('عدد التكرار غير صالح: $section[$index]');
    }
    if (hasQuranRef) {
      final match = RegExp(r'^([1-9][0-9]{0,2}):([1-9][0-9]{0,2})(?:-([1-9][0-9]{0,2}))?)
          .firstMatch(quranRef!.trim());
      if (match == null) {
        throw FormatException('مرجع قرآني غير صالح: $section[$index]');
      }
      final surah = int.parse(match.group(1)!);
      final first = int.parse(match.group(2)!);
      final last = int.parse(match.group(3) ?? match.group(2)!);
      if (surah > 114 || first > last || last > 286) {
        throw FormatException('نطاق المرجع القرآني غير صالح: $section[$index]');
      }
    }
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
  const AdhkarCollection({
    required this.name,
    required this.morning,
    required this.evening,
    this.afterPrayer = const [],
    this.sleep = const [],
    this.waking = const [],
    this.homeEntry = const [],
    this.homeExit = const [],
    this.mosqueEntry = const [],
    this.mosqueExit = const [],
    this.food = const [],
    this.wudu = const [],
    this.toiletEntry = const [],
    this.toiletExit = const [],
    this.quranDuas = const [],
    this.tasbih = const [],
  });

  final String name;
  final List<AdhkarItem> morning;
  final List<AdhkarItem> evening;
  final List<AdhkarItem> afterPrayer;
  final List<AdhkarItem> sleep;
  final List<AdhkarItem> waking;
  final List<AdhkarItem> homeEntry;
  final List<AdhkarItem> homeExit;
  final List<AdhkarItem> mosqueEntry;
  final List<AdhkarItem> mosqueExit;
  final List<AdhkarItem> food;
  final List<AdhkarItem> wudu;
  final List<AdhkarItem> toiletEntry;
  final List<AdhkarItem> toiletExit;
  final List<AdhkarItem> quranDuas;
  final List<AdhkarItem> tasbih;

  List<AdhkarItem> get allItems => [
        ...morning,
        ...evening,
        ...afterPrayer,
        ...sleep,
        ...waking,
        ...homeEntry,
        ...homeExit,
        ...mosqueEntry,
        ...mosqueExit,
        ...food,
        ...wudu,
        ...toiletEntry,
        ...toiletExit,
        ...quranDuas,
        ...tasbih,
      ];

  void validate() {
    if (name.trim().isEmpty || (morning.isEmpty && evening.isEmpty)) {
      throw const FormatException('ملف الأذكار لا يحتوي على أقسام أساسية صالحة');
    }
    final sections = <String, List<AdhkarItem>>{
      'morning': morning,
      'evening': evening,
      'afterPrayer': afterPrayer,
      'sleep': sleep,
      'waking': waking,
      'homeEntry': homeEntry,
      'homeExit': homeExit,
      'mosqueEntry': mosqueEntry,
      'mosqueExit': mosqueExit,
      'food': food,
      'wudu': wudu,
      'toiletEntry': toiletEntry,
      'toiletExit': toiletExit,
      'quranDuas': quranDuas,
      'tasbih': tasbih,
    };
    for (final entry in sections.entries) {
      for (var i = 0; i < entry.value.length; i++) {
        entry.value[i].validate(entry.key, i);
      }
    }
  }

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
      afterPrayer: parse('afterPrayer'),
      sleep: parse('sleep'),
      waking: parse('waking'),
      homeEntry: parse('homeEntry'),
      homeExit: parse('homeExit'),
      mosqueEntry: parse('mosqueEntry'),
      mosqueExit: parse('mosqueExit'),
      food: parse('food'),
      wudu: parse('wudu'),
      toiletEntry: parse('toiletEntry'),
      toiletExit: parse('toiletExit'),
      quranDuas: parse('quranDuas'),
      tasbih: parse('tasbih'),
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
    result.validate();
    _cache = result;
    return result;
  }
}
)
          .firstMatch(quranRef!.trim());
      if (match == null) {
        throw FormatException('مرجع قرآني غير صالح: $section[$index]');
      }
      final surah = int.parse(match.group(1)!);
      final first = int.parse(match.group(2)!);
      final last = int.parse(match.group(3) ?? match.group(2)!);
      if (surah > 114 || first > last || last > 286) {
        throw FormatException('نطاق المرجع القرآني غير صالح: $section[$index]');
      }
    }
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
  const AdhkarCollection({
    required this.name,
    required this.morning,
    required this.evening,
    this.afterPrayer = const [],
    this.sleep = const [],
    this.waking = const [],
    this.homeEntry = const [],
    this.homeExit = const [],
    this.mosqueEntry = const [],
    this.mosqueExit = const [],
    this.food = const [],
    this.wudu = const [],
    this.toiletEntry = const [],
    this.toiletExit = const [],
    this.quranDuas = const [],
    this.tasbih = const [],
  });

  final String name;
  final List<AdhkarItem> morning;
  final List<AdhkarItem> evening;
  final List<AdhkarItem> afterPrayer;
  final List<AdhkarItem> sleep;
  final List<AdhkarItem> waking;
  final List<AdhkarItem> homeEntry;
  final List<AdhkarItem> homeExit;
  final List<AdhkarItem> mosqueEntry;
  final List<AdhkarItem> mosqueExit;
  final List<AdhkarItem> food;
  final List<AdhkarItem> wudu;
  final List<AdhkarItem> toiletEntry;
  final List<AdhkarItem> toiletExit;
  final List<AdhkarItem> quranDuas;
  final List<AdhkarItem> tasbih;

  List<AdhkarItem> get allItems => [
        ...morning,
        ...evening,
        ...afterPrayer,
        ...sleep,
        ...waking,
        ...homeEntry,
        ...homeExit,
        ...mosqueEntry,
        ...mosqueExit,
        ...food,
        ...wudu,
        ...toiletEntry,
        ...toiletExit,
        ...quranDuas,
        ...tasbih,
      ];

  void validate() {
    if (name.trim().isEmpty || (morning.isEmpty && evening.isEmpty)) {
      throw const FormatException('ملف الأذكار لا يحتوي على أقسام أساسية صالحة');
    }
    final sections = <String, List<AdhkarItem>>{
      'morning': morning,
      'evening': evening,
      'afterPrayer': afterPrayer,
      'sleep': sleep,
      'waking': waking,
      'homeEntry': homeEntry,
      'homeExit': homeExit,
      'mosqueEntry': mosqueEntry,
      'mosqueExit': mosqueExit,
      'food': food,
      'wudu': wudu,
      'toiletEntry': toiletEntry,
      'toiletExit': toiletExit,
      'quranDuas': quranDuas,
      'tasbih': tasbih,
    };
    for (final entry in sections.entries) {
      for (var i = 0; i < entry.value.length; i++) {
        entry.value[i].validate(entry.key, i);
      }
    }
  }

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
      afterPrayer: parse('afterPrayer'),
      sleep: parse('sleep'),
      waking: parse('waking'),
      homeEntry: parse('homeEntry'),
      homeExit: parse('homeExit'),
      mosqueEntry: parse('mosqueEntry'),
      mosqueExit: parse('mosqueExit'),
      food: parse('food'),
      wudu: parse('wudu'),
      toiletEntry: parse('toiletEntry'),
      toiletExit: parse('toiletExit'),
      quranDuas: parse('quranDuas'),
      tasbih: parse('tasbih'),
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
    result.validate();
    _cache = result;
    return result;
  }
}
