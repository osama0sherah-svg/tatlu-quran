import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/last_reading_store.dart';
import '../../core/quran/quran_repository.dart';
import '../../core/quran/quran_structure.dart';
import '../../core/theme/quran_text_style.dart';
import '../search/search_page.dart';
import 'ayah_sheet.dart';
import 'quran_index_sheet.dart';

/// القراءة النصية المتتابعة: كل صفحة تعرض آياتها، مع الفهرس والبحث وتكبير الخط.
class QuranReadingPage extends StatefulWidget {
  const QuranReadingPage({super.key, this.initialPage});

  final int? initialPage;

  @override
  State<QuranReadingPage> createState() => _QuranReadingPageState();
}

class _QuranReadingPageState extends State<QuranReadingPage> {
  static const int _pageTotal = 604;
  static const double _minFont = 16;
  static const double _maxFont = 34;
  static const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  static final RegExp _surahTag = RegExp(
    r'<sura index="(\d+)" ayas="\d+" start="\d+" name="([^"]+)"',
  );

  final QuranRepository _repo = QuranRepository();
  final Map<int, TapGestureRecognizer> _tapRecognizers = {};

  late final PageController _pageController;
  late final Future<void> _loading;

  Map<int, String> _surahNames = {};
  String _basmalaText = '';
  List<int> _basmalaCodes = const [];
  double _fontSize = 22;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    final start = _clampPage(widget.initialPage ?? LastReadingStore.page);
    _currentPage = start;
    _fontSize = LastReadingStore.fontSize;
    unawaited(LastReadingStore.savePage(start));
    _pageController = PageController(initialPage: start - 1);
    _loading = _load();
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final recognizer in _tapRecognizers.values) {
      recognizer.dispose();
    }
    super.dispose();
  }

  // ---------- أدوات عامة ----------

  static int _clampPage(int page) {
    if (page < 1) return 1;
    if (page > _pageTotal) return _pageTotal;
    return page;
  }

  static bool _isMark(int c) {
    return (c >= 0x064B && c <= 0x065F) ||
        c == 0x0670 ||
        (c >= 0x06D6 && c <= 0x06ED);
  }

  /// حروف النص بعد حذف التشكيل والتطويل، مع توحيد الألف الوصلية.
  static List<int> _normalizeCodes(String text) {
    final out = <int>[];
    for (final c in text.runes) {
      if (_isMark(c) || c == 0x0640) continue;
      out.add(c == 0x0671 ? 0x0627 : c);
    }
    return out;
  }

  /// يحذف البسملة من بداية النص إن وُجدت، ويعيد النص كما هو إن لم تكن موجودة.
  static String _withoutBasmala(String text, List<int> basmalaCodes) {
    if (basmalaCodes.isEmpty) return text;
    final runes = text.runes.toList();
    var i = 0;
    var j = 0;
    while (j < basmalaCodes.length) {
      if (i >= runes.length) return text;
      final c = runes[i];
      if (_isMark(c) || c == 0x0640) {
        i++;
        continue;
      }
      final normalized = c == 0x0671 ? 0x0627 : c;
      if (normalized != basmalaCodes[j]) return text;
      i++;
      j++;
    }
    while (i < runes.length &&
        (_isMark(runes[i]) || runes[i] == 0x20 || runes[i] == 0x0640)) {
      i++;
    }
    return String.fromCharCodes(runes.sublist(i)).trimLeft();
  }

  String _toArabic(int n) {
    return n
        .toString()
        .split('')
        .map((d) => _arabicDigits[int.parse(d)])
        .join();
  }

  // ---------- تحميل البيانات ----------

  Future<void> _load() async {
    await _repo.loadAyahs();
    final xml = await rootBundle.loadString(QuranRepository.metadataAssetPath);
    _surahNames = {
      for (final m in _surahTag.allMatches(xml))
        int.parse(m.group(1)!): m.group(2)!,
    };
    await QuranStructure.load(_repo);
    final first = _repo.ayahsOfSurah(1);
    _basmalaText = first.isEmpty ? '' : first.first.text.trim();
    _basmalaCodes = _normalizeCodes(_basmalaText);
  }

  String _surahName(int surah) => _surahNames[surah] ?? 'سورة $surah';

  int _firstPageOfSurah(int surah) {
    final ayahs = _repo.ayahsOfSurah(surah);
    return ayahs.isEmpty ? 1 : ayahs.first.page;
  }

  int _surahOfPage(int page) {
    final ayahs = _repo.ayahsOfPage(page);
    return ayahs.isEmpty ? 1 : ayahs.first.surah;
  }

  /// نص الآية كما يُعرض: أول آية في السور غير الفاتحة والتوبة بلا بسملة.
  String _displayText(Ayah ayah) {
    if (ayah.number == 1 && ayah.surah != 1 && ayah.surah != 9) {
      return _withoutBasmala(ayah.text, _basmalaCodes);
    }
    return ayah.text;
  }

  // ---------- التنقل ----------

  void _goToPage(int page) {
    final target = _clampPage(page);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(target - 1);
    }
    setState(() => _currentPage = target);
    unawaited(LastReadingStore.savePage(target));
  }

  Future<void> _openIndex() async {
    final page = await showQuranIndexSheet(
      context,
      surahName: _surahName,
      firstPageOfSurah: _firstPageOfSurah,
    );
    if (page != null) _goToPage(page);
  }

  Future<void> _openSearch() async {
    final page = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(builder: (_) => SearchPage()),
    );
    if (page != null) _goToPage(page);
  }

  Future<void> _askPage() async {
    final page = await showDialog<int>(
      context: context,
      builder: (_) => const _PageJumpDialog(total: _pageTotal),
    );
    if (page != null) _goToPage(page);
  }

  void _changeFont(double delta) {
    final next = _fontSize + delta;
    setState(() {
      if (next < _minFont) {
        _fontSize = _minFont;
      } else if (next > _maxFont) {
        _fontSize = _maxFont;
      } else {
        _fontSize = next;
      }
    });
    unawaited(LastReadingStore.saveFontSize(_fontSize));
  }

  // ---------- بناء الصفحة ----------

  TapGestureRecognizer _recognizerFor(Ayah ayah) {
    final key = ayah.surah * 1000 + ayah.number;
    return _tapRecognizers.putIfAbsent(key, () {
      return TapGestureRecognizer()
        ..onTap = () {
          if (!mounted) return;
          showAyahSheet(
            context,
            ayah,
            _surahName(ayah.surah),
            displayText: _displayText(ayah),
          );
        };
    });
  }

  Widget _surahHeader(int surah) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        border: Border.all(color: primary),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _surahName(surah),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: primary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _basmalaLine(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: kQuranFontFamily,
          fontSize: _fontSize,
          height: 2.0,
        ),
      ),
    );
  }

  Widget _buildPage(int page) {
    final ayahs = _repo.ayahsOfPage(page);
    final children = <Widget>[];
    var spans = <InlineSpan>[];

    void flush() {
      if (spans.isEmpty) return;
      children.add(
        Text.rich(
          TextSpan(
            style: TextStyle(
              fontFamily: kQuranFontFamily,
              fontSize: _fontSize,
              height: 2.0,
            ),
            children: spans,
          ),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
        ),
      );
      spans = <InlineSpan>[];
    }

    for (final ayah in ayahs) {
      if (ayah.number == 1) {
        flush();
        children.add(_surahHeader(ayah.surah));
        if (ayah.surah != 1 && ayah.surah != 9 && _basmalaCodes.isNotEmpty) {
          children.add(_basmalaLine(_basmalaText));
        }
      }
      spans.add(
        TextSpan(
          text: '${_displayText(ayah)} ﴿${_toArabic(ayah.number)}﴾  ',
          recognizer: _recognizerFor(ayah),
        ),
      );
    }
    flush();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageColor = isDark
        ? const Color(0xFF102D32)
        : const Color(0xFFFFFDF6);
    final frameColor = isDark
        ? const Color(0xFF4C9A8B)
        : const Color(0xFFB18B50);
    final innerFrameColor = isDark
        ? const Color(0xFF315E5A)
        : const Color(0xFFD8C49B);

    // تتغير الهوامش الداخلية مع حجم الخط حتى يبقى النص داخل مساحة القراءة.
    final horizontalInset = (_fontSize * 0.72).clamp(12.0, 25.0);
    final verticalInset = (_fontSize * 0.62).clamp(12.0, 22.0);

    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      decoration: BoxDecoration(
        color: pageColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: frameColor, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.07),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: innerFrameColor, width: 0.8),
        ),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalInset,
            verticalInset,
            horizontalInset,
            verticalInset + 8,
          ),
          children: children,
        ),
      ),
    );
  }

  // ---------- الواجهة ----------

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('القراءة النصية')),
            body: Center(child: Text('تعذر تحميل النص: ${snapshot.error}')),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: const Text('القراءة النصية')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return _buildReader();
      },
    );
  }

  Widget _buildReader() {
    final surah = _surahOfPage(_currentPage);
    return Scaffold(
      appBar: AppBar(
        title: Text('${_surahName(surah)} - صفحة $_currentPage'),
        actions: [
          IconButton(
            tooltip: 'بحث',
            icon: const Icon(Icons.search),
            onPressed: _openSearch,
          ),
          IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease),
            onPressed: () => _changeFont(-2),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase),
            onPressed: () => _changeFont(2),
          ),
          IconButton(
            tooltip: 'فهرس السور والأجزاء والأحزاب',
            icon: const Icon(Icons.list),
            onPressed: _openIndex,
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: _pageTotal,
        onPageChanged: (index) {
          final page = index + 1;
          setState(() => _currentPage = page);
          unawaited(LastReadingStore.savePage(page));
        },
        itemBuilder: (context, index) => _buildPage(index + 1),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'الصفحة السابقة',
                icon: const Icon(Icons.chevron_right),
                onPressed:
                    _currentPage > 1 ? () => _goToPage(_currentPage - 1) : null,
              ),
              Expanded(
                child: TextButton(
                  onPressed: _askPage,
                  child: Text('الصفحة $_currentPage من $_pageTotal'),
                ),
              ),
              IconButton(
                tooltip: 'الصفحة التالية',
                icon: const Icon(Icons.chevron_left),
                onPressed: _currentPage < _pageTotal
                    ? () => _goToPage(_currentPage + 1)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// نافذة الانتقال إلى صفحة. تملك المتحكم بنفسها، فتُتلف مع إغلاقها.
class _PageJumpDialog extends StatefulWidget {
  const _PageJumpDialog({required this.total});

  final int total;

  @override
  State<_PageJumpDialog> createState() => _PageJumpDialogState();
}

class _PageJumpDialogState extends State<_PageJumpDialog> {
  static const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// يقبل الأرقام اللاتينية والعربية.
  int? _parse(String input) {
    final buffer = StringBuffer();
    for (final ch in input.trim().split('')) {
      final arabicIndex = _arabicDigits.indexOf(ch);
      if (arabicIndex >= 0) {
        buffer.write(arabicIndex);
      } else if ('0123456789'.contains(ch)) {
        buffer.write(ch);
      } else {
        return null;
      }
    }
    return int.tryParse(buffer.toString());
  }

  void _submit() {
    final page = _parse(_controller.text);
    if (page == null || page < 1 || page > widget.total) {
      setState(() => _error = 'أدخل رقمًا من 1 إلى ${widget.total}');
      return;
    }
    Navigator.of(context).pop(page);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('الانتقال إلى صفحة'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: '1 - ${widget.total}',
          border: const OutlineInputBorder(),
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('انتقال'),
        ),
      ],
    );
  }
}
