import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_drawing/path_drawing.dart';

/// نموذج صفحة SVG واحدة من مصحف حفص 1441هـ مع مناطق ضغط الآيات.
class MushafSvgPrototypePage extends StatefulWidget {
  const MushafSvgPrototypePage({
    super.key,
    required this.onAyahTap,
  });

  final void Function(int surah, int ayah) onAyahTap;

  @override
  State<MushafSvgPrototypePage> createState() => _MushafSvgPrototypePageState();
}

class _MushafSvgPrototypePageState extends State<MushafSvgPrototypePage> {
  late final Future<List<_AyahRegion>> _regions = _loadRegions();

  Future<List<_AyahRegion>> _loadRegions() async {
    final source = await rootBundle.loadString(
      'assets/mushaf/prototype/page_003.json',
    );
    final decoded = jsonDecode(source) as List<dynamic>;
    return decoded.map((raw) {
      final item = raw as Map<String, dynamic>;
      return _AyahRegion(
        surah: item['surahNumber'] as int,
        ayah: item['ayahNumber'] as int,
        path: parseSvgPathData(item['polygon'] as String),
      );
    }).toList(growable: false);
  }

  void _handleTap(TapUpDetails details, Size size, List<_AyahRegion> regions) {
    final point = Offset(
      details.localPosition.dx * 345 / size.width,
      details.localPosition.dy * 550 / size.height,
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
            child: Text('تعذر تحميل نموذج المصحف: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth < constraints.maxHeight * 345 / 550
                ? constraints.maxWidth
                : constraints.maxHeight * 345 / 550;
            final size = Size(width, width * 550 / 345);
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
