import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../core/quran/quran_repository.dart';

/// نموذج صفحة SVG واحدة من مصحف حفص 1441هـ مع مناطق ضغط الآيات.
class MushafSvgPrototypePage extends StatefulWidget {
  const MushafSvgPrototypePage({
    super.key,
    required this.expectedAyahs,
    required this.onAyahTap,
  });

  final List<Ayah> expectedAyahs;
  final void Function(int surah, int ayah) onAyahTap;

  @override
  State<MushafSvgPrototypePage> createState() => _MushafSvgPrototypePageState();
}

class _MushafSvgPrototypePageState extends State<MushafSvgPrototypePage> {
  static const double _viewBoxWidth = 345;
  static const double _viewBoxHeight = 550;

  late final Future<List<_AyahRegion>> _regions = _loadRegions();

  Future<List<_AyahRegion>> _loadRegions() async {
    final source = await rootBundle.loadString(
      'assets/mushaf/prototype/page_003.json',
    );
    final decoded = jsonDecode(source);
    if (decoded is! List) {
      throw const FormatException('ملف ربط آيات صفحة المصحف غير صالح');
    }

    final regions = decoded.map((raw) {
      if (raw is! Map<String, dynamic> ||
          raw['surahNumber'] is! int ||
          raw['ayahNumber'] is! int ||
          raw['polygon'] is! String) {
        throw const FormatException('بيانات موضع آية غير مكتملة');
      }
      final path = parseSvgPathData(raw['polygon'] as String);
      final bounds = path.getBounds();
      if (bounds.isEmpty ||
          bounds.left < 0 ||
          bounds.top < 0 ||
          bounds.right > _viewBoxWidth ||
          bounds.bottom > _viewBoxHeight) {
        throw const FormatException('حدود موضع آية خارج مساحة الصفحة');
      }
      return _AyahRegion(
        surah: raw['surahNumber'] as int,
        ayah: raw['ayahNumber'] as int,
        path: path,
      );
    }).toList(growable: false);

    final mapped = regions
        .map((region) => '${region.surah}:${region.ayah}')
        .toList();
    final expected = widget.expectedAyahs
        .map((ayah) => '${ayah.surah}:${ayah.number}')
        .toList(growable: false);
    if (mapped.length != mapped.toSet().length ||
        mapped.length != expected.length) {
      throw const FormatException('عدد مواضع الآيات مكرر أو لا يطابق الصفحة');
    }
    for (var index = 0; index < expected.length; index++) {
      if (mapped[index] != expected[index]) {
        throw const FormatException('ربط آيات المصحف لا يطابق ترتيب الصفحة');
      }
    }
    return regions;
  }

  void _handleTap(TapUpDetails details, Size size, List<_AyahRegion> regions) {
    final point = Offset(
      details.localPosition.dx * _viewBoxWidth / size.width,
      details.localPosition.dy * _viewBoxHeight / size.height,
    );
    for (final region in regions.reversed) {
      if (region.path.contains(point)) {
        widget.onAyahTap(region.surah, region.ayah);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<_AyahRegion>>(
      future: _regions,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('تعذر التحقق من ربط آيات المصحف: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final width =
                constraints.maxWidth <
                    constraints.maxHeight * _viewBoxWidth / _viewBoxHeight
                ? constraints.maxWidth
                : constraints.maxHeight * _viewBoxWidth / _viewBoxHeight;
            final size = Size(width, width * _viewBoxHeight / _viewBoxWidth);
            return Center(
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) =>
                      _handleTap(details, size, snapshot.data!),
                  child: SvgPicture.asset(
                    'assets/mushaf/prototype/page_003.svg',
                    width: size.width,
                    height: size.height,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AyahRegion {
  const _AyahRegion({
    required this.surah,
    required this.ayah,
    required this.path,
  });

  final int surah;
  final int ayah;
  final Path path;
}
