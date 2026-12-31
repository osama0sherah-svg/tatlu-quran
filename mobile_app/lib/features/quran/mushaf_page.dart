import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/last_reading_store.dart';
import '../../core/quran/mushaf_page_assets.dart';
import '../../core/quran/quran_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/quran_text_style.dart';
import 'ayah_sheet.dart';
import 'mushaf_page_image_view.dart';
import 'mushaf_svg_prototype_page.dart';

class MushafPage extends StatefulWidget {
  const MushafPage({super.key, this.initialPage});

  final int? initialPage;
  static const int totalPages = 604;
  @override
  State<MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<MushafPage> {
  static final RegExp _surahTag = RegExp(
    r'<sura index="(\d+)" ayas="\d+" start="\d+" name="([^"]+)"',
  );
  final QuranRepository _repository = QuranRepository();
  final Map<int, TapGestureRecognizer> _recognizers = {};
  late final PageController _controller;
  late final Future<void> _loading;
  Map<int, String> _surahNames = {};
  MushafPageAssets? _pageAssets;
  int _currentPage = 1;
  double _fontSize = 21;

  @override
  void initState() {
    super.initState();
    _currentPage = (widget.initialPage ?? LastReadingStore.page)
        .clamp(1, MushafPage.totalPages)
        .toInt();
    _fontSize = LastReadingStore.fontSize.clamp(16, 32).toDouble();
    _controller = PageController(initialPage: _currentPage - 1);
    unawaited(LastReadingStore.savePage(_currentPage));
    _loading = _load();
  }

  Future<void> _load() async {
    await _repository.loadAyahs();
    _pageAssets = await MushafPageAssets.load();
    final xml = await rootBundle.loadString(QuranRepository.metadataAssetPath);
    _surahNames = {
      for (final match in _surahTag.allMatches(xml))
        int.parse(match.group(1)!): match.group(2)!,
    };
  }

  @override
  void dispose() {
    _controller.dispose();
    for (final recognizer in _recognizers.values) {
      recognizer.dispose();
    }
    super.dispose();
  }

  String _surahName(int surah) => _surahNames[surah] ?? 'سورة $surah';

  String _arabicNumber(int number) {
    const digits = '٠١٢٣٤٥٦٧٨٩';
    return number.toString().split('').map((d) => digits[int.parse(d)]).join();
  }

  TapGestureRecognizer _recognizer(Ayah ayah) {
    final key = ayah.surah * 1000 + ayah.number;
    return _recognizers.putIfAbsent(key, () {
      return TapGestureRecognizer()
        ..onTap = () {
          if (!mounted) return;
          showAyahSheet(context, ayah, _surahName(ayah.surah));
        };
    });
  }

  void _changeFont(double delta) {
    setState(() => _fontSize = (_fontSize + delta).clamp(16, 32).toDouble());
    unawaited(LastReadingStore.saveFontSize(_fontSize));
  }

  void _goToPage(int page) {
    final safePage = page.clamp(1, MushafPage.totalPages).toInt();
    _controller.jumpToPage(safePage - 1);
    setState(() => _currentPage = safePage);
    unawaited(LastReadingStore.savePage(safePage));
  }

  Future<void> _showJumpDialog() async {
    final input = TextEditingController(text: _currentPage.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('الانتقال إلى صفحة'),
        content: TextField(
          controller: input,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(hintText: '1 - 604'),
          onSubmitted: (_) => Navigator.pop(
            dialogContext,
            int.tryParse(input.text.trim()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              int.tryParse(input.text.trim()),
            ),
            child: const Text('انتقال'),
          ),
        ],
      ),
    );
    input.dispose();
    if (result != null && mounted) _goToPage(result);
  }

  Widget _buildTextPage(int pageNumber, bool isDark) {
    final ayahs = _repository.ayahsOfPage(pageNumber);
    final spans = <InlineSpan>[];
    var previousSurah = 0;
    for (final ayah in ayahs) {
      if (ayah.surah != previousSurah && ayah.number == 1) {
        if (spans.isNotEmpty) spans.add(const TextSpan(text: '\n'));
        spans.add(TextSpan(
          text: '\n${_surahName(ayah.surah)}\n',
          style: TextStyle(
            fontFamily: kAppFontFamily,
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.nightAccent : AppColors.primary,
          ),
        ));
        previousSurah = ayah.surah;
      }
      spans.add(TextSpan(
        text: '${ayah.text} ﴿${_arabicNumber(ayah.number)}﴾  ',
        recognizer: _recognizer(ayah),
      ));
    }

    final pageColor = isDark ? AppColors.nightCard : const Color(0xFFFFFDF6);
    final textColor = isDark ? AppColors.nightText : const Color(0xFF191F1D);
    final frameColor = isDark ? AppColors.nightAccent : AppColors.darkGold;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Container(
        decoration: BoxDecoration(
          color: pageColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: frameColor, width: 1.6),
          boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.06),
            blurRadius: 7,
            offset: const Offset(0, 2),
          )],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(children: [
                Text('صفحة $pageNumber'),
                const Spacer(),
                Text('صفحة ${_arabicNumber(pageNumber)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: frameColor,
                    )),
              ]),
              Divider(color: frameColor.withValues(alpha: 0.55)),
              Expanded(
                child: SingleChildScrollView(
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontFamily: kQuranFontFamily,
                        fontSize: _fontSize,
                        height: 2.0,
                        color: textColor,
                      ),
                      children: spans,
                    ),
                    textAlign: TextAlign.justify,
                    textDirection: TextDirection.rtl,
                  ),
                ),
              ),
              Divider(color: frameColor.withValues(alpha: 0.55)),
              Text('تَتْلُو', style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: frameColor,
              )),
            ],
          ),
        ),
      ),
    );
  }

  bool _hasCompleteHotspots(int pageNumber, MushafPageAsset pageAsset) {
    final ayahs = _repository.ayahsOfPage(pageNumber);
    if (ayahs.isEmpty || pageAsset.hotspots.isEmpty) return false;
    final expected = ayahs
        .map((ayah) => ayah.surah.toString() + ':' + ayah.number.toString())
        .toSet();
    final mappedList = pageAsset.hotspots
        .map((item) => item.surah.toString() + ':' + item.ayah.toString())
        .toList(growable: false);
    final mapped = mappedList.toSet();
    // نرفض النقاط المكررة أو الزائدة، وليس فقط الخرائط الناقصة.
    return mapped.length == mappedList.length &&
        mapped.length == expected.length &&
        mapped.containsAll(expected);
  }

  Widget _buildPage(int pageNumber, bool isDark) {
    if (pageNumber == 3) {
      return MushafSvgPrototypePage(
        expectedAyahs: _repository.ayahsOfPage(pageNumber),
        onAyahTap: (surah, number) {
          final ayah = _repository.ayahByReference(surah, number);
          if (ayah != null && mounted) {
            showAyahSheet(context, ayah, _surahName(surah));
          }
        },
      );
    }
    final pageAsset = _pageAssets?.page(pageNumber);
    final fallback = _buildTextPage(pageNumber, isDark);
    if (pageAsset == null || !_hasCompleteHotspots(pageNumber, pageAsset)) {
      return fallback;
    }
    return MushafPageImageView(
      pageAsset: pageAsset,
      fallback: fallback,
      onAyahTap: (surah, number) {
        final ayah = _repository.ayahByReference(surah, number);
        if (ayah != null && mounted) {
          showAyahSheet(context, ayah, _surahName(surah));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('المصحف')),
            body: Center(child: Text('تعذر تحميل صفحات المصحف: ${snapshot.error}')),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: const Text('المصحف')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text('المصحف - صفحة $_currentPage'),
            actions: [
              IconButton(
                tooltip: 'تصغير الخط',
                onPressed: () => setState(() => _changeFont(-1)),
                icon: const Icon(Icons.text_decrease),
              ),
              IconButton(
                tooltip: 'تكبير الخط',
                onPressed: () => setState(() => _changeFont(1)),
                icon: const Icon(Icons.text_increase),
              ),
              IconButton(
                tooltip: 'الانتقال إلى صفحة',
                icon: const Icon(Icons.format_list_numbered_rtl),
                onPressed: _showJumpDialog,
              ),
            ],
          ),
          body: PageView.builder(
            controller: _controller,
            itemCount: MushafPage.totalPages,
            onPageChanged: (index) {
              final page = index + 1;
              setState(() => _currentPage = page);
              unawaited(LastReadingStore.savePage(page));
            },
            itemBuilder: (context, index) => _buildPage(index + 1, isDark),
          ),
          bottomNavigationBar: SafeArea(
            child: Row(children: [
              IconButton(
                tooltip: 'الصفحة السابقة',
                onPressed: _currentPage > 1 ? () => _goToPage(_currentPage - 1) : null,
                icon: const Icon(Icons.chevron_right),
              ),
              Expanded(
                child: TextButton(
                  onPressed: _showJumpDialog,
                  child: Text('صفحة $_currentPage من 604'),
                ),
              ),
              IconButton(
                tooltip: 'الصفحة التالية',
                onPressed: _currentPage < 604 ? () => _goToPage(_currentPage + 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
            ]),
          ),
        );
      },
    );
  }
}
