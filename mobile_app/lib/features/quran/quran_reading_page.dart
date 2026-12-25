import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/quran/quran_repository.dart';
import '../../core/theme/quran_text_style.dart';
import '../search/search_page.dart';
import 'ayah_sheet.dart';

class QuranReadingPage extends StatefulWidget {
  const QuranReadingPage({super.key, this.initialPage});

  /// رقم الصفحة الذي تبدأ منه القراءة (اختياري، الافتراضي 1).
  final int? initialPage;

  @override
  State<QuranReadingPage> createState() => _QuranReadingPageState();
}

class _QuranReadingPageState extends State<QuranReadingPage> {
  static const int _pageTotal = 604;
  static const double _minFont = 16;
  static const double _maxFont = 34;
  static const List<String> _arabicDigits = [
    '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
  ];
  static final RegExp _surahTag = RegExp(
    r'<sura index="(\d+)" ayas="\d+" start="\d+" name="([^"]+)"',
  );

  final QuranRepository _repo = QuranRepository();
  final Map<int, String> _surahNames = {};
  final Map<int, TapGestureRecognizer> _tapRecognizers = {};
  late final PageController _pageController;
  late final Future<void> _loading;

  double _fontSize = 22;
  int _currentPage = 1;

  /// يحصر رقم الصفحة بين 1 و604 ويرجع int دائمًا.
  static int _clampPage(int page) {
    if (page < 1) return 1;
    if (page > _pageTotal) return _pageTotal;
    return page;
  }

  /// علامات التشكيل والمدّ التي تُتجاهل عند المقارنة.
  static bool _isMark(int c) =>
      (c >= 0x064B && c <= 0x065F) ||
      c == 0x0670 ||
      (c >= 0x06D6 && c <= 0x06ED);

  /// يحوّل النص إلى رموز بعد حذف التشكيل والتطويل، وتوحيد ألف الوصل.
  static List<int> _normalizeCodes(String text) {
    final out = <int>[];
    for (final c in text.runes) {
      if (_isMark(c) || c == 0x0640) continue;
      out.add(c == 0x0671 ? 0x0627 : c);
    }
    return out;
  }

  /// إن بدأ النص بالبسملة يرجع ما بعدها، وإلا يرجع النص كما هو.
  static String _withoutBasmala(String text, List<int> basmalaCodes) {
    final runes = text.runes.toList();
    var matched = 0;
    var i = 0;
    while (i < runes.length && matched < basmalaCodes.length) {
      final c = runes[i];
      i++;
      if (_isMark(c) || c == 0x0640) continue;
      final n = c == 0x0671 ? 0x0627 : c;
      if (n != basmalaCodes[matched]) return text;
      matched++;
    }
    if (matched < basmalaCodes.length) return text;
    while (i < runes.length && _isMark(runes[i])) {
      i++;
    }
    return String.fromCharCodes(runes.sublist(i)).trimLeft();
  }

  @override
  void initState() {
    super.initState();
    _currentPage = _clampPage(widget.initialPage ?? 1);
    _pageController = PageController(initialPage: _currentPage - 1);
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

  Future<void> _load() async {
    await _repo.loadAyahs();
    final xml = await rootBundle.loadString(QuranRepository.metadataAssetPath);
    for (final match in _surahTag.allMatches(xml)) {
      _surahNames[int.parse(match.group(1)!)] = match.group(2)!;
    }
  }

  String _surahName(int surah) => _surahNames[surah] ?? 'سورة $surah';

  int _firstPageOfSurah(int surah) {
    final list = _repo.ayahsOfSurah(surah);
    return list.isEmpty ? 1 : list.first.page;
  }

  int _surahOfCurrentPage() {
    final list = _repo.ayahsOfPage(_currentPage);
    return list.isEmpty ? 1 : list.first.surah;
  }

  void _goToPage(int page) {
    _pageController.jumpToPage(_clampPage(page) - 1);
  }

  String _toArabic(int n) =>
      n.toString().split('').map((d) => _arabicDigits[int.parse(d)]).join();

  /// نص البسملة مأخوذ من الآية الأولى في الفاتحة داخل ملف النص.
  String _basmalaText() {
    final first = _repo.ayahsOfSurah(1);
    return first.isEmpty ? '' : first.first.text.trim();
  }

  List<int> _basmalaCodes() {
    final raw = _basmalaText();
    return raw.isEmpty ? const [] : _normalizeCodes(raw);
  }

  TapGestureRecognizer _recognizerFor(Ayah ayah) {
    final key = ayah.surah * 1000 + ayah.number;
    return _tapRecognizers.putIfAbsent(key, () {
      return TapGestureRecognizer()
        ..onTap = () => showAyahSheet(
              context,
              ayah,
              _surahName(ayah.surah),
            );
    });
  }

  Future<void> _openSurahIndex() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.7,
          child: ListView.builder(
            itemCount: 114,
            itemBuilder: (_, i) {
              final surah = i + 1;
              return ListTile(
                leading: CircleAvatar(child: Text('$surah')),
                title: Text(_surahName(surah)),
                subtitle: Text('الصفحة ${_firstPageOfSurah(surah)}'),
                onTap: () {
                  Navigator.pop(ctx);
                  _goToPage(_firstPageOfSurah(surah));
                },
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _openSearch() async {
    final page = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => const SearchPage()),
    );
    if (page != null) _goToPage(page);
  }

  Future<void> _askPage() async {
    final controller = TextEditingController();
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('الذهاب إلى صفحة'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(hintText: '1 - $_pageTotal'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () {
                final n = int.tryParse(controller.text);
                if (n == null || n < 1 || n > _pageTotal) return;
                Navigator.pop(ctx, n);
              },
              child: const Text('اذهب'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (value != null) _goToPage(value);
  }

  Widget _surahHeader(int surah) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        border: Border.all(color: primary),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _surahName(surah),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: primary,
        ),
      ),
    );
  }

  /// سطر البسملة المنفصل، في المنتصف، بخط القرآن.
  Widget _basmalaLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontSize: _fontSize,
          height: 2.0,
          fontFamily: kQuranFontFamily,
        ),
      ),
    );
  }

  Widget _buildPage(int page) {
    final ayahs = _repo.ayahsOfPage(page);
    final basmalaCodes = _basmalaCodes();
    final basmalaText = _basmalaText();
    final children = <Widget>[];
    final spans = <InlineSpan>[];

    void flush() {
      if (spans.isEmpty) return;
      children.add(
        Text.rich(
          TextSpan(
            children: List<InlineSpan>.of(spans),
            style: TextStyle(
              fontSize: _fontSize,
              height: 2.0,
              fontFamily: kQuranFontFamily,
            ),
          ),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
        ),
      );
      spans.clear();
    }

    for (final ayah in ayahs) {
      var text = ayah.text;
      if (ayah.number == 1) {
        flush();
        children.add(_surahHeader(ayah.surah));
        // الفاتحة: البسملة هي آيتها الأولى، فلا تُكرر.
        // التوبة: لا بسملة فيها.
        if (ayah.surah != 1 && ayah.surah != 9 && basmalaCodes.isNotEmpty) {
          children.add(_basmalaLine(basmalaText));
          text = _withoutBasmala(ayah.text, basmalaCodes);
        }
      }
      if (text.isEmpty) continue;
      spans.add(
        TextSpan(
          text: '$text ﴿${_toArabic(ayah.number)}﴾  ',
          recognizer: _recognizerFor(ayah),
        ),
      );
    }
    flush();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: children,
    );
  }

  Scaffold _loadingScaffold(Widget body) {
    return Scaffold(
      appBar: AppBar(title: const Text('القراءة النصية')),
      body: body,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _loadingScaffold(
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'تعذّر تحميل القرآن:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return _loadingScaffold(
            const Center(child: CircularProgressIndicator()),
          );
        }
        return _buildReader(context);
      },
    );
  }

  Widget _buildReader(BuildContext context) {
    final surah = _surahOfCurrentPage();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${_surahName(surah)} - صفحة $_currentPage',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'بحث',
            icon: const Icon(Icons.search),
            onPressed: _openSearch,
          ),
          IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease),
            onPressed: _fontSize > _minFont
                ? () => setState(() => _fontSize -= 2)
                : null,
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase),
            onPressed: _fontSize < _maxFont
                ? () => setState(() => _fontSize += 2)
                : null,
          ),
          IconButton(
            tooltip: 'فهرس السور',
            icon: const Icon(Icons.list),
            onPressed: _openSurahIndex,
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: _pageTotal,
        onPageChanged: (index) => setState(() => _currentPage = index + 1),
        itemBuilder: (context, index) => _buildPage(index + 1),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'الصفحة السابقة',
                icon: const Icon(Icons.chevron_right),
                onPressed: _currentPage > 1
                    ? () => _goToPage(_currentPage - 1)
                    : null,
              ),
              TextButton(
                onPressed: _askPage,
                child: Text('الصفحة $_currentPage من $_pageTotal'),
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
