import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/last_reading_store.dart';
import '../../core/quran/quran_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/quran_text_style.dart';
import 'ayah_sheet.dart';
import 'mushaf_svg_page.dart';
import '../search/search_page.dart';

class MushafPage extends StatefulWidget {
  const MushafPage({super.key, this.initialPage, this.minPage = 1, this.maxPage = totalPages, this.highlightSurah, this.highlightAyah, this.rememberReadingPosition = true});

  final int? initialPage;
  final int minPage;
  final int maxPage;
  final int? highlightSurah;
  final int? highlightAyah;
  final bool rememberReadingPosition;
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
  int _currentPage = 1;
  double _fontSize = 21;
  int? _highlightSurah;
  int? _highlightAyah;
  int? _highlightPage;

  int get _minPage => widget.minPage.clamp(1, _maxPage).toInt();
  int get _maxPage => widget.maxPage.clamp(1, MushafPage.totalPages).toInt();

  @override
  void initState() {
    super.initState();
    _currentPage = (widget.initialPage ?? LastReadingStore.page)
        .clamp(_minPage, _maxPage)
        .toInt();
    _fontSize = LastReadingStore.fontSize.clamp(16, 34).toDouble();
    _highlightSurah = widget.highlightSurah;
    _highlightAyah = widget.highlightAyah;
    _highlightPage = widget.highlightSurah != null && widget.highlightAyah != null
        ? _currentPage
        : null;
    _controller = PageController(initialPage: _currentPage - _minPage);
    if (widget.rememberReadingPosition) {
      unawaited(LastReadingStore.savePage(_currentPage));
    }
    _loading = _load();
  }

  Future<void> _load() async {
    await _repository.loadAyahs();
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
    setState(() => _fontSize = (_fontSize + delta).clamp(16, 34).toDouble());
    unawaited(LastReadingStore.saveFontSize(_fontSize));
  }

  void _goToPage(int page, {bool preserveHighlight = false}) {
    final safePage = page.clamp(_minPage, _maxPage).toInt();
    _controller.jumpToPage(safePage - _minPage);
    setState(() {
      _currentPage = safePage;
      if (preserveHighlight) {
        _highlightPage = safePage;
      } else {
        _highlightSurah = null;
        _highlightAyah = null;
        _highlightPage = null;
      }
    });
    if (widget.rememberReadingPosition) {
      unawaited(LastReadingStore.savePage(safePage));
    }
  }

  Future<void> _openSearch() async {
    final selection = await Navigator.of(context).push<SearchSelection>(
      MaterialPageRoute<SearchSelection>(builder: (_) => const SearchPage()),
    );
    if (selection != null && mounted) {
      setState(() {
        _highlightSurah = selection.surah;
        _highlightAyah = selection.ayah;
        _highlightPage = selection.surah != null && selection.ayah != null
            ? selection.page
            : null;
      });
      _goToPage(selection.page, preserveHighlight: true);
    }
  }

  Future<void> _showSurahIndex() async {
    final page = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('فهرس السور'),
        content: SizedBox(
          width: double.maxFinite,
          height: 420,
          child: ListView.builder(
            itemCount: 114,
            itemBuilder: (context, index) {
              final surah = index + 1;
              final ayahs = _repository.ayahsOfSurah(surah);
              final firstPage = ayahs.isEmpty ? 1 : ayahs.first.page;
              return ListTile(
                dense: true,
                title: Text(_surahName(surah)),
                subtitle: Text('السورة $surah - صفحة $firstPage'),
                onTap: () => Navigator.pop(dialogContext, firstPage),
              );
            },
          ),
        ),
      ),
    );
    if (page != null && mounted) _goToPage(page);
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
          decoration: InputDecoration(hintText: '$_minPage - $_maxPage'),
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

  Widget _buildPage(int pageNumber, bool isDark) {
    final fallback = _buildTextPage(pageNumber, isDark);
    return MushafSvgPage(
      key: ValueKey(pageNumber),
      pageNumber: pageNumber,
      expectedAyahs: _repository.ayahsOfPage(pageNumber),
      fallback: fallback,
      isDark: isDark,
      zoom: (_fontSize / 21).clamp(0.8, 1.6).toDouble(),
      highlightSurah: pageNumber == _highlightPage ? _highlightSurah : null,
      highlightAyah: pageNumber == _highlightPage ? _highlightAyah : null,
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
                tooltip: 'فهرس السور',
                onPressed: _showSurahIndex,
                icon: const Icon(Icons.list_alt_rounded),
              ),
              IconButton(
                tooltip: 'البحث في القرآن',
                onPressed: _openSearch,
                icon: const Icon(Icons.search_rounded),
              ),
              IconButton(
                tooltip: 'تصغير الخط',
                onPressed: () => _changeFont(-1),
                icon: const Icon(Icons.text_decrease),
              ),
              IconButton(
                tooltip: 'تكبير الخط',
                onPressed: () => _changeFont(1),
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
            itemCount: _maxPage - _minPage + 1,
            onPageChanged: (index) {
              final page = index + _minPage;
              setState(() {
                _currentPage = page;
                if (page != _highlightPage) {
                  _highlightSurah = null;
                  _highlightAyah = null;
                  _highlightPage = null;
                }
              });
              if (widget.rememberReadingPosition) {
                unawaited(LastReadingStore.savePage(page));
              }
            },
            itemBuilder: (context, index) => _buildPage(index + _minPage, isDark),
          ),
          bottomNavigationBar: SafeArea(
            child: Row(children: [
              IconButton(
                tooltip: 'الصفحة السابقة',
                onPressed: _currentPage > _minPage ? () => _goToPage(_currentPage - 1) : null,
                icon: const Icon(Icons.chevron_right),
              ),
              Expanded(
                child: TextButton(
                  onPressed: _showJumpDialog,
                  child: Text('صفحة $_currentPage من $_maxPage'),
                ),
              ),
              IconButton(
                tooltip: 'الصفحة التالية',
                onPressed: _currentPage < _maxPage ? () => _goToPage(_currentPage + 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
            ]),
          ),
        );
      },
    );
  }
}
