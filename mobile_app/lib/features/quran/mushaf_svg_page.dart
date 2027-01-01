import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../core/quran/quran_repository.dart';
import '../../core/theme/app_theme.dart';

/// صفحة مصحف SVG مع مطابقة مناطق الضغط مع آيات الصفحة قبل العرض.
class MushafSvgPage extends StatefulWidget {
  const MushafSvgPage({
    super.key,
    required this.pageNumber,
    required this.expectedAyahs,
    required this.onAyahTap,
    required this.fallback,
    required this.isDark,
    required this.zoom,
    this.highlightSurah,
    this.highlightAyah,
  });

  final int pageNumber;
  final List<Ayah> expectedAyahs;
  final void Function(int surah, int ayah) onAyahTap;
  final Widget fallback;
  final bool isDark;
  final double zoom;
  final int? highlightSurah;
  final int? highlightAyah;

  @override
  State<MushafSvgPage> createState() => _MushafSvgPageState();
}

class _MushafSvgPageState extends State<MushafSvgPage> {
  late final TransformationController _transformationController;
  late final Future<_PageData> _page = _loadPage();

  Matrix4 _zoomMatrix(double zoom) {
    return Matrix4.identity()
      ..scaleByDouble(zoom, zoom, 1.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    _transformationController = TransformationController()
      ..value = _zoomMatrix(widget.zoom);
  }

  @override
  void didUpdateWidget(covariant MushafSvgPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.zoom != widget.zoom) {
      _transformationController.value = _zoomMatrix(widget.zoom);
    }
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  Future<_PageData> _loadPage() async {
    final number = widget.pageNumber.toString().padLeft(3, '0');
    final base = 'assets/mushaf/pages/page_$number';
    final svg = await rootBundle.loadString('$base.svg');
    final json = await rootBundle.loadString('$base.json');

    final viewBoxMatch = RegExp(
      r'viewBox\s*=\s*"([^"]+)"',
    ).firstMatch(svg);
    if (viewBoxMatch == null) {
      throw const FormatException('مساحة رسم صفحة المصحف غير موجودة');
    }
    final viewBoxValues = viewBoxMatch
        .group(1)!
        .trim()
        .split(RegExp(r'[\s,]+'))
        .map(double.parse)
        .toList(growable: false);
    if (viewBoxValues.length != 4 ||
        viewBoxValues[2] <= 0 ||
        viewBoxValues[3] <= 0) {
      throw const FormatException('مساحة رسم صفحة المصحف غير صالحة');
    }
    final viewBox = Rect.fromLTWH(
      viewBoxValues[0],
      viewBoxValues[1],
      viewBoxValues[2],
      viewBoxValues[3],
    );

    final decoded = jsonDecode(json);
    if (decoded is! List) {
      throw const FormatException('بيانات ربط آيات الصفحة غير صالحة');
    }
    final regions = <_AyahRegion>[];
    for (final raw in decoded) {
      if (raw is! Map<String, dynamic> ||
          raw['surahNumber'] is! int ||
          raw['ayahNumber'] is! int ||
          raw['polygon'] is! String) {
        throw const FormatException('بيانات موضع آية غير مكتملة');
      }
      final path = _parsePolygon(raw['polygon'] as String);
      final bounds = path.getBounds();
      if (bounds.isEmpty ||
          bounds.left < viewBox.left - 1 ||
          bounds.top < viewBox.top - 1 ||
          bounds.right > viewBox.right + 1 ||
          bounds.bottom > viewBox.bottom + 1) {
        throw const FormatException('موضع آية خارج حدود صفحة المصحف');
      }
      regions.add(_AyahRegion(
        surah: raw['surahNumber'] as int,
        ayah: raw['ayahNumber'] as int,
        path: path,
      ));
    }

    final mapped = regions
        .map((region) => '${region.surah}:${region.ayah}')
        .toList(growable: false);
    final expected = widget.expectedAyahs
        .map((ayah) => '${ayah.surah}:${ayah.number}')
        .toList(growable: false);
    if (mapped.isEmpty ||
        mapped.length != mapped.toSet().length ||
        mapped.length != expected.length) {
      throw const FormatException('عدد مواضع الآيات مكرر أو لا يطابق الصفحة');
    }
    for (var index = 0; index < expected.length; index++) {
      if (mapped[index] != expected[index]) {
        throw const FormatException('ترتيب آيات الصورة لا يطابق بيانات القرآن');
      }
    }
    return _PageData(viewBox: viewBox, regions: regions);
  }

  Path _parsePolygon(String value) {
    final trimmed = value.trim();
    if (RegExp(r'[MmLlHhVvCcSsQqTtAaZz]').hasMatch(trimmed)) {
      return parseSvgPathData(trimmed);
    }

    final numbers = RegExp(r'-?\d+(?:\.\d+)?')
        .allMatches(trimmed)
        .map((match) => double.parse(match.group(0)!))
        .toList(growable: false);
    if (numbers.length < 6 || numbers.length.isOdd) {
      throw const FormatException('صيغة مضلع الآية غير صالحة');
    }
    final path = Path()..moveTo(numbers[0], numbers[1]);
    for (var i = 2; i < numbers.length; i += 2) {
      path.lineTo(numbers[i], numbers[i + 1]);
    }
    return path..close();
  }

  void _handleTap(
    TapUpDetails details,
    Size size,
    _PageData data,
  ) {
    final point = Offset(
      data.viewBox.left +
          details.localPosition.dx * data.viewBox.width / size.width,
      data.viewBox.top +
          details.localPosition.dy * data.viewBox.height / size.height,
    );
    for (final region in data.regions.reversed) {
      if (region.path.contains(point)) {
        widget.onAyahTap(region.surah, region.ayah);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_PageData>(
      future: _page,
      builder: (context, snapshot) {
        if (snapshot.hasError) return widget.fallback;
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!;
        _AyahRegion? highlightedRegion;
        if (widget.highlightSurah != null && widget.highlightAyah != null) {
          for (final region in data.regions) {
            if (region.surah == widget.highlightSurah &&
                region.ayah == widget.highlightAyah) {
              highlightedRegion = region;
              break;
            }
          }
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final aspectRatio = data.viewBox.width / data.viewBox.height;
            final width = constraints.maxWidth <
                    constraints.maxHeight * aspectRatio
                ? constraints.maxWidth
                : constraints.maxHeight * aspectRatio;
            final size = Size(width, width / aspectRatio);
            final number = widget.pageNumber.toString().padLeft(3, '0');
            return Center(
              child: Container(
                color: widget.isDark
                    ? AppColors.ivory
                    : Theme.of(context).colorScheme.surface,
                child: InteractiveViewer(
                  panEnabled: false,
                  scaleEnabled: true,
                  transformationController: _transformationController,
                  minScale: 0.8,
                  maxScale: 4.0,
                  boundaryMargin: const EdgeInsets.all(80),
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) => _handleTap(details, size, data),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          SvgPicture.asset(
                            'assets/mushaf/pages/page_$number.svg',
                            width: size.width,
                            height: size.height,
                            fit: BoxFit.fill,
                          ),
                          if (highlightedRegion != null)
                            CustomPaint(
                              painter: _AyahHighlightPainter(
                                path: highlightedRegion.path,
                                viewBox: data.viewBox,
                                isDark: widget.isDark,
                              ),
                            ),
                        ],
                      ),
                    ),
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

class _AyahHighlightPainter extends CustomPainter {
  const _AyahHighlightPainter({
    required this.path,
    required this.viewBox,
    required this.isDark,
  });

  final Path path;
  final Rect viewBox;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / viewBox.width;
    final scaleY = size.height / viewBox.height;
    canvas.save();
    canvas.translate(-viewBox.left * scaleX, -viewBox.top * scaleY);
    canvas.scale(scaleX, scaleY);
    final color = isDark ? AppColors.darkGold : AppColors.turquoise;
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AyahHighlightPainter oldDelegate) =>
      oldDelegate.path != path ||
      oldDelegate.viewBox != viewBox ||
      oldDelegate.isDark != isDark;
}

class _PageData {
  const _PageData({required this.viewBox, required this.regions});

  final Rect viewBox;
  final List<_AyahRegion> regions;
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