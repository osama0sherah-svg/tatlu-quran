import 'package:flutter/material.dart';

import '../../core/quran/mushaf_page_assets.dart';

/// يعرض صفحة مصحف محلية مع مناطق ضغط مرتبطة بأرقام الآيات.
class MushafPageImageView extends StatelessWidget {
  const MushafPageImageView({
    super.key,
    required this.pageAsset,
    required this.onAyahTap,
    required this.fallback,
  });

  final MushafPageAsset pageAsset;
  final void Function(int surah, int ayah) onAyahTap;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth < constraints.maxHeight * 0.707
              ? constraints.maxWidth
              : constraints.maxHeight * 0.707;
          final height = width / 0.707;
          return Center(
            child: SizedBox(
              width: width,
              height: height,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      pageAsset.image,
                      fit: BoxFit.fill,
                      errorBuilder: (context, error, stackTrace) => fallback,
                    ),
                    for (final hotspot in pageAsset.hotspots)
                      Positioned(
                        left: hotspot.left * width,
                        top: hotspot.top * height,
                        width: hotspot.width * width,
                        height: hotspot.height * height,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => onAyahTap(hotspot.surah, hotspot.ayah),
                            splashColor: Theme.of(context)
                                .colorScheme.primary
                                .withValues(alpha: 0.16),
                            highlightColor: Theme.of(context)
                                .colorScheme.primary
                                .withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
