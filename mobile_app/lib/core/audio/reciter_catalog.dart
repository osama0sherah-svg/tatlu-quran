import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../cloud/supabase_config.dart';

/// قارئ وتلاوة محددة، مع قائمة السور المتاحة لهذا التسجيل.
class Reciter {
  const Reciter({
    required this.id,
    required this.name,
    required this.base,
    required this.pattern,
    this.surahList = const {},
    this.rewayah = '',
  });

  final String id;
  final String name;
  final String base;
  final String pattern;
  final Set<int> surahList;
  final String rewayah;

  bool hasSurah(int surah) => surahList.contains(surah);

  /// عدد السور المصرّح بتوفرها لهذا التسجيل.
  int get availableSurahCount => surahList.length;

  String surahUrl(int surah) {
    if (surah < 1 || surah > 114 || !hasSurah(surah)) {
      throw ArgumentError.value(surah, 'surah', 'السورة غير متاحة لهذه التلاوة');
    }
    if (!surahList.contains(surah)) {
      throw ArgumentError.value(surah, 'surah', 'السورة غير متاحة لهذه التلاوة');
    }
    final value = pattern
        .replaceAll('{base}', base)
        .replaceAll('{surah}', surah.toString().padLeft(3, '0'));
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException('رابط التلاوة يجب أن يكون HTTPS صالحًا.');
    }
    return uri.toString();
  }

  factory Reciter.fromJson(Map<String, dynamic> json) {
    return Reciter(
      id: json['id'] as String,
      name: json['name'] as String,
      base: json['base'] as String,
      pattern: (json['pattern'] as String?) ?? '{base}{surah}.mp3',
      surahList: (json['surahList'] as List<dynamic>? ?? const [])
          .map((value) => value as int)
          .toSet(),
      rewayah: (json['rewayah'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'base': base,
        'pattern': pattern,
        'surahList': surahList.toList()..sort(),
        'rewayah': rewayah,
      };
}

class ReciterCatalog {
  const ReciterCatalog._();

  static const String assetPath = 'assets/audio/reciters.json';
  static const String _cacheKey = 'tatlu_reciters_cache_v1';
  static const String _selectedKey = 'tatlu_selected_reciter_v1';
  static const String _apiUrl =
      'https://www.mp3quran.net/api/v3/reciters?language=ar';

  static List<Reciter>? _cache;
  static final ValueNotifier<Reciter?> selected = ValueNotifier<Reciter?>(null);

  static Future<void> restoreSelected() async {
    final preferences = await SharedPreferences.getInstance();
    final selectedId = preferences.getString(_selectedKey);
    if (selectedId == null) return;
    final reciters = await load();
    for (final reciter in reciters) {
      if (reciter.id == selectedId) {
        selected.value = reciter;
        return;
      }
    }
  }

  static Future<void> setSelected(Reciter? reciter) async {
    selected.value = reciter;
    final preferences = await SharedPreferences.getInstance();
    if (reciter == null) {
      await preferences.remove(_selectedKey);
    } else {
      await preferences.setString(_selectedKey, reciter.id);
    }
  }

  static Future<List<Reciter>> load({bool refresh = false}) async {
    if (!refresh && _cache != null) return _cache!;

    final preferences = await SharedPreferences.getInstance();
    if (refresh || preferences.getString(_cacheKey) == null) {
      if (SupabaseConfig.isConfigured) {
        try {
          final managed = await _loadManagedReciters();
          if (managed.isNotEmpty) {
            _cache = managed;
            await preferences.setString(
              _cacheKey,
              jsonEncode(managed.map((item) => item.toJson()).toList()),
            );
            return managed;
          }
        } catch (_) {
          // إذا لم تُجهّز قاعدة البيانات أو لم يتوفر اتصال، نستخدم دليل MP3Quran.
        }
      }

      try {
        final response = await http
            .get(Uri.parse(_apiUrl), headers: {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 15));
        if (response.statusCode == 200) {
          final list = parseApiResponse(
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
          );
          if (list.isNotEmpty) {
            _cache = list;
            await preferences.setString(
              _cacheKey,
              jsonEncode(list.map((item) => item.toJson()).toList()),
            );
            return list;
          }
        }
      } catch (_) {
        // نستخدم النسخة المحفوظة محليًا عند تعذر الاتصال.
      }
    }

    final saved = preferences.getString(_cacheKey);
    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as List<dynamic>;
        final list = decoded
            .map((item) => Reciter.fromJson(item as Map<String, dynamic>))
            .toList(growable: false);
        if (list.isNotEmpty) {
          _cache = list;
          return list;
        }
      } catch (_) {
        await preferences.remove(_cacheKey);
      }
    }

    final raw = await rootBundle.loadString(assetPath);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final list = (data['reciters'] as List<dynamic>? ?? const [])
        .map((item) => Reciter.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
    _cache = list;
    return list;
  }

  static Future<List<Reciter>> _loadManagedReciters() async {
    final rows = await Supabase.instance.client
        .from('reciters')
        .select('id,name,rewayah,server_url,file_pattern,surah_list')
        .eq('enabled', true)
        .order('name');
    final result = <Reciter>[];
    for (final row in rows) {
      final name = row['name']?.toString().trim() ?? '';
      final server = row['server_url']?.toString().trim() ?? '';
      final serverUri = Uri.tryParse(server);
      if (name.isEmpty ||
          serverUri == null ||
          serverUri.scheme != 'https' ||
          serverUri.host.isEmpty) {
        continue;
      }
      final rawSurahs = row['surah_list'] as List<dynamic>? ?? const [];
      final surahs = rawSurahs
          .map((value) => int.tryParse(value.toString()))
          .whereType<int>()
          .where((value) => value >= 1 && value <= 114)
          .toSet();
      // القائمة الفارغة لا تعني أن جميع السور متاحة؛ نتجنب إظهار تسجيل غير محدد.
      if (surahs.isEmpty) continue;
      final pattern =
          row['file_pattern']?.toString().trim() ?? '{base}{surah}.mp3';
      final reciter = Reciter(
        id: row['id'].toString(),
        name: name,
        base: server.endsWith('/') ? server : '$server/',
        pattern: pattern.isEmpty ? '{base}{surah}.mp3' : pattern,
        surahList: surahs,
        rewayah: row['rewayah']?.toString() ?? '',
      );
      try {
        // نتحقق من أن نمط الرابط النهائي لا يحوّل الطلب إلى خادم غير HTTPS.
        reciter.surahUrl(surahs.first);
        result.add(reciter);
      } on FormatException {
        continue;
      } on ArgumentError {
        continue;
      }
    }
    return result;
  }

  @visibleForTesting
  static List<Reciter> parseApiResponse(Map<String, dynamic> data) {
    final sourceValue = data['reciters'];
    if (sourceValue is! List) return const [];
    final source = sourceValue;
    final result = <Reciter>[];
    for (final reciterValue in source) {
      if (reciterValue is! Map) continue;
      final reciter = Map<String, dynamic>.from(reciterValue);
      final name = reciter['name']?.toString().trim() ?? '';
      final reciterId = reciter['id']?.toString() ?? '';
      final moshafList = reciter['moshaf'];
      if (moshafList is! List) continue;
      for (final moshafValue in moshafList) {
        if (moshafValue is! Map) continue;
        final moshaf = Map<String, dynamic>.from(moshafValue);
        final base =
            (moshaf['server'] ?? moshaf['Server'])?.toString().trim() ?? '';
        final serverUri = Uri.tryParse(base);
        final surahText =
            (moshaf['surah_list'] ?? moshaf['suras'])?.toString() ?? '';
        final surahs = surahText
            .split(',')
            .map((value) => int.tryParse(value.trim()))
            .whereType<int>()
            .where((value) => value >= 1 && value <= 114)
            .toSet();
        if (name.isEmpty ||
            reciterId.isEmpty ||
            base.isEmpty ||
            serverUri == null ||
            serverUri.scheme != 'https' ||
            serverUri.host.isEmpty ||
            surahs.isEmpty) {
          continue;
        }
        final moshafId = moshaf['id']?.toString() ?? '';
        if (moshafId.isEmpty) continue;
        final rewayah = moshaf['name']?.toString().trim() ?? '';
        result.add(Reciter(
          id: '$reciterId-$moshafId',
          name: name,
          base: base.endsWith('/') ? base : '$base/',
          pattern: '{base}{surah}.mp3',
          surahList: surahs,
          rewayah: rewayah,
        ));
      }
    }
    result.sort((a, b) => a.name.compareTo(b.name));
    return result;
  }

  static void clearMemoryCache() {
    _cache = null;
  }
}
