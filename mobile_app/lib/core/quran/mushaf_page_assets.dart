import 'dart:convert';

import 'package:flutter/services.dart';

/// بيانات صفحات المصحف المصوّر ونقاط الضغط المرتبطة بالآيات.
/// الإحداثيات نسبية (0..1) إلى أبعاد الصورة الأصلية.
class MushafAyahHotspot {
  const MushafAyahHotspot({
    required this.surah,
    required this.ayah,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final int surah;
  final int ayah;
  final double left;
  final double top;
  final double width;
  final double height;

  factory MushafAyahHotspot.fromJson(Map<String, dynamic> json) {
    final value = MushafAyahHotspot(
      surah: _asInt(json['surah'], 'surah'),
      ayah: _asInt(json['ayah'], 'ayah'),
      left: _asDouble(json['left'], 'left'),
      top: _asDouble(json['top'], 'top'),
      width: _asDouble(json['width'], 'width'),
      height: _asDouble(json['height'], 'height'),
    );
    if (value.surah < 1 || value.surah > 114 ||
        value.ayah < 1 || value.left < 0 || value.top < 0 ||
        value.width <= 0 || value.height <= 0 ||
        value.left + value.width > 1.000001 ||
        value.top + value.height > 1.000001) {
      throw const FormatException('موضع آية غير صالح في خريطة المصحف');
    }
    return value;
  }
}

class MushafPageAsset {
  const MushafPageAsset({
    required this.page,
    required this.image,
    required this.hotspots,
  });

  final int page;
  final String image;
  final List<MushafAyahHotspot> hotspots;

  factory MushafPageAsset.fromJson(Map<String, dynamic> json) {
    final page = _asInt(json['page'], 'page');
    final image = json['image'];
    final rawHotspots = json['hotspots'];
    final expectedImage =
        "assets/mushaf/pages/page_${page.toString().padLeft(3, '0')}.webp";
    if (page < 1 || page > 604 ||
        image is! String ||
        !RegExp(r'^assets/mushaf/pages/page_\d{3}\.webp
        image != expectedImage ||
        rawHotspots is! List) {
      throw const FormatException('بيانات صفحة المصحف غير صالحة');
    }
    return MushafPageAsset(
      page: page,
      image: image,
      hotspots: rawHotspots
          .map((item) => MushafAyahHotspot.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(growable: false),
    );
  }
}

class MushafPageAssets {
  MushafPageAssets._(this.edition, this.pages);

  static const int pageCount = 604;
  static const String manifestAsset = 'assets/mushaf/manifest.json';

  final String edition;
  final Map<int, MushafPageAsset> pages;

  bool get isComplete => pages.length == pageCount &&
      List.generate(pageCount, (index) => index + 1)
          .every(pages.containsKey);

  MushafPageAsset? page(int pageNumber) => pages[pageNumber];

  static Future<MushafPageAssets> load() async {
    final source = await rootBundle.loadString(manifestAsset);
    return parse(source);
  }

  static MushafPageAssets parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> ||
        decoded['edition'] is! String ||
        decoded['pages'] is! List) {
      throw const FormatException('فهرس صفحات المصحف غير صالح');
    }
    final pages = <int, MushafPageAsset>{};
    for (final raw in decoded['pages'] as List) {
      final item = MushafPageAsset.fromJson(
        Map<String, dynamic>.from(raw as Map),
      );
      if (pages.containsKey(item.page)) {
        throw FormatException('تكرار تعريف صفحة المصحف ' + item.page.toString());
      }
      pages[item.page] = item;
    }
    return MushafPageAssets._(decoded['edition'] as String, pages);
  }
}

int _asInt(dynamic value, String field) {
  if (value is int) return value;
  throw FormatException('الحقل ' + field + ' يجب أن يكون رقماً صحيحاً');
}

double _asDouble(dynamic value, String field) {
  if (value is num) return value.toDouble();
  throw FormatException('الحقل ' + field + ' يجب أن يكون رقماً');
}
).hasMatch(image) ||
        image != expectedImage ||
        rawHotspots is! List) {
      throw const FormatException('بيانات صفحة المصحف غير صالحة');
    }
    return MushafPageAsset(
      page: page,
      image: image,
      hotspots: rawHotspots
          .map((item) => MushafAyahHotspot.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(growable: false),
    );
  }
}

class MushafPageAssets {
  MushafPageAssets._(this.edition, this.pages);

  static const int pageCount = 604;
  static const String manifestAsset = 'assets/mushaf/manifest.json';

  final String edition;
  final Map<int, MushafPageAsset> pages;

  bool get isComplete => pages.length == pageCount &&
      List.generate(pageCount, (index) => index + 1)
          .every(pages.containsKey);

  MushafPageAsset? page(int pageNumber) => pages[pageNumber];

  static Future<MushafPageAssets> load() async {
    final source = await rootBundle.loadString(manifestAsset);
    return parse(source);
  }

  static MushafPageAssets parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> ||
        decoded['edition'] is! String ||
        decoded['pages'] is! List) {
      throw const FormatException('فهرس صفحات المصحف غير صالح');
    }
    final pages = <int, MushafPageAsset>{};
    for (final raw in decoded['pages'] as List) {
      final item = MushafPageAsset.fromJson(
        Map<String, dynamic>.from(raw as Map),
      );
      if (pages.containsKey(item.page)) {
        throw FormatException('تكرار تعريف صفحة المصحف ' + item.page.toString());
      }
      pages[item.page] = item;
    }
    return MushafPageAssets._(decoded['edition'] as String, pages);
  }
}

int _asInt(dynamic value, String field) {
  if (value is int) return value;
  throw FormatException('الحقل ' + field + ' يجب أن يكون رقماً صحيحاً');
}

double _asDouble(dynamic value, String field) {
  if (value is num) return value.toDouble();
  throw FormatException('الحقل ' + field + ' يجب أن يكون رقماً');
}
).hasMatch(image) ||
        image != expectedImage ||
        rawHotspots is! List) {
      throw const FormatException('بيانات صفحة المصحف غير صالحة');
    }
    return MushafPageAsset(
      page: page,
      image: image,
      hotspots: rawHotspots
          .map((item) => MushafAyahHotspot.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(growable: false),
    );
  }
}

class MushafPageAssets {
  MushafPageAssets._(this.edition, this.pages);

  static const int pageCount = 604;
  static const String manifestAsset = 'assets/mushaf/manifest.json';

  final String edition;
  final Map<int, MushafPageAsset> pages;

  bool get isComplete => pages.length == pageCount &&
      List.generate(pageCount, (index) => index + 1)
          .every(pages.containsKey);

  MushafPageAsset? page(int pageNumber) => pages[pageNumber];

  static Future<MushafPageAssets> load() async {
    final source = await rootBundle.loadString(manifestAsset);
    return parse(source);
  }

  static MushafPageAssets parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> ||
        decoded['edition'] is! String ||
        decoded['pages'] is! List) {
      throw const FormatException('فهرس صفحات المصحف غير صالح');
    }
    final pages = <int, MushafPageAsset>{};
    for (final raw in decoded['pages'] as List) {
      final item = MushafPageAsset.fromJson(
        Map<String, dynamic>.from(raw as Map),
      );
      if (pages.containsKey(item.page)) {
        throw FormatException('تكرار تعريف صفحة المصحف ' + item.page.toString());
      }
      pages[item.page] = item;
    }
    return MushafPageAssets._(decoded['edition'] as String, pages);
  }
}

int _asInt(dynamic value, String field) {
  if (value is int) return value;
  throw FormatException('الحقل ' + field + ' يجب أن يكون رقماً صحيحاً');
}

double _asDouble(dynamic value, String field) {
  if (value is num) return value.toDouble();
  throw FormatException('الحقل ' + field + ' يجب أن يكون رقماً');
}
).hasMatch(image) ||
        image != expectedImage ||
        rawHotspots is! List) {
      throw const FormatException('بيانات صفحة المصحف غير صالحة');
    }
    return MushafPageAsset(
      page: page,
      image: image,
      hotspots: rawHotspots
          .map((item) => MushafAyahHotspot.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(growable: false),
    );
  }
}

class MushafPageAssets {
  MushafPageAssets._(this.edition, this.pages);

  static const int pageCount = 604;
  static const String manifestAsset = 'assets/mushaf/manifest.json';

  final String edition;
  final Map<int, MushafPageAsset> pages;

  bool get isComplete => pages.length == pageCount &&
      List.generate(pageCount, (index) => index + 1)
          .every(pages.containsKey);

  MushafPageAsset? page(int pageNumber) => pages[pageNumber];

  static Future<MushafPageAssets> load() async {
    final source = await rootBundle.loadString(manifestAsset);
    return parse(source);
  }

  static MushafPageAssets parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> ||
        decoded['edition'] is! String ||
        decoded['pages'] is! List) {
      throw const FormatException('فهرس صفحات المصحف غير صالح');
    }
    final pages = <int, MushafPageAsset>{};
    for (final raw in decoded['pages'] as List) {
      final item = MushafPageAsset.fromJson(
        Map<String, dynamic>.from(raw as Map),
      );
      if (pages.containsKey(item.page)) {
        throw FormatException('تكرار تعريف صفحة المصحف ' + item.page.toString());
      }
      pages[item.page] = item;
    }
    return MushafPageAssets._(decoded['edition'] as String, pages);
  }
}

int _asInt(dynamic value, String field) {
  if (value is int) return value;
  throw FormatException('الحقل ' + field + ' يجب أن يكون رقماً صحيحاً');
}

double _asDouble(dynamic value, String field) {
  if (value is num) return value.toDouble();
  throw FormatException('الحقل ' + field + ' يجب أن يكون رقماً');
}
