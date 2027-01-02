import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/arabic_normalizer.dart';
import '../../core/quran/quran_repository.dart';

/// نتيجة البحث التي تعيد موضع الآية بدقة إلى شاشة المصحف.
class SearchSelection {
  const SearchSelection({required this.page, this.surah, this.ayah});

  final int page;
  final int? surah;
  final int? ayah;
}

/// صفحة البحث. تعيد الصفحة والآية المحددتين عند اختيار نتيجة.
class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    this.ayahLoader,
    this.metadataLoader,
  });

  /// Optional asset loaders keep the page testable without platform-channel
  /// asset reads inside Flutter's widget-test fake-async zone.
  final Future<List<Ayah>> Function()? ayahLoader;
  final Future<String> Function()? metadataLoader;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const int _maxResults = 300;
  static final RegExp _surahTag = RegExp(
    r'<sura index="(\d+)" ayas="\d+" start="\d+" name="([^"]+)"',
  );

  final QuranRepository _repo = QuranRepository();
  final Map<int, String> _surahNames = {};
  List<Ayah> _loadedAyahs = const [];
  final TextEditingController _controller = TextEditingController();
  late final Future<void> _loading;

  List<_Indexed> _index = const [];
  List<_Indexed> _results = const [];
  List<int> _surahResults = const [];
  int _totalMatches = 0;
  bool _allWords = true;
  int? _surahFilter;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loading = _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final ayahs = await (widget.ayahLoader ?? _repo.loadAyahs)();
    _loadedAyahs = ayahs;
    final xml = await (widget.metadataLoader ??
        () => rootBundle.loadString(QuranRepository.metadataAssetPath))();
    for (final match in _surahTag.allMatches(xml)) {
      _surahNames[int.parse(match.group(1)!)] = match.group(2)!;
    }
    // نجهّز نسخة مبسّطة من كل آية مرة واحدة، لتسريع البحث.
    _index = [
      for (final a in ayahs)
        _Indexed(a, ' ${ArabicNormalizer.normalize(a.text)} '),
    ];
  }

  String _surahName(int surah) => _surahNames[surah] ?? 'سورة $surah';

  void _runSearch() {
    final q = ArabicNormalizer.normalize(_query);
    final words = q.isEmpty ? <String>[] : q.split(' ');
    final matches = <_Indexed>[];
    final surahMatches = <int>[];

    if (q.isNotEmpty) {
      final surahQuery = q.startsWith('سوره ')
          ? q.substring('سوره '.length).trim()
          : q;
      for (final entry in _surahNames.entries) {
        if (_surahFilter != null && entry.key != _surahFilter) continue;
        final name = ArabicNormalizer.normalize(entry.value);
        final fullName = ArabicNormalizer.normalize('سورة ${entry.value}');
        if (name.contains(surahQuery) || fullName.contains(q)) {
          surahMatches.add(entry.key);
        }
      }
      surahMatches.sort();
      for (final item in _index) {
        if (_surahFilter != null && item.ayah.surah != _surahFilter) continue;
        final found = _allWords
            ? words.every((w) => item.padded.contains(' $w '))
            : item.padded.contains(' $q ');
        if (found) matches.add(item);
      }
    }

    setState(() {
      _totalMatches = matches.length + surahMatches.length;
      _surahResults = surahMatches;
      _results = matches.take(_maxResults).toList();
    });
  }

  String _summaryText() {
    if (_query.trim().isEmpty) return 'اكتب ما تريد البحث عنه';
    if (_totalMatches == 0) return 'لا توجد نتائج';
    if (_totalMatches - _surahResults.length > _maxResults) {
      return 'عُرضت أول $_maxResults نتيجة من $_totalMatches، '
          'ضيّق البحث باختيار السورة';
    }
    return 'عدد النتائج: $_totalMatches';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('البحث في القرآن')),
      body: FutureBuilder<void>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'تعذّر تحميل القرآن:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildBody(context);
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (value) {
              _query = value;
              _runSearch();
            },
            onSubmitted: (_) => _runSearch(),
            decoration: InputDecoration(
              hintText: 'اكتب كلمة أو عبارة',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controller.clear();
                        _query = '';
                        _runSearch();
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButton<int?>(
            isExpanded: true,
            value: _surahFilter,
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('كل السور'),
              ),
              for (var s = 1; s <= 114; s++)
                DropdownMenuItem<int?>(
                  value: s,
                  child: Text(_surahName(s)),
                ),
            ],
            onChanged: (value) {
              _surahFilter = value;
              _runSearch();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(
                value: true,
                label: Text('كل الكلمات'),
              ),
              ButtonSegment<bool>(
                value: false,
                label: Text('العبارة كما هي'),
              ),
            ],
            selected: {_allWords},
            onSelectionChanged: (value) {
              _allWords = value.first;
              _runSearch();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(_summaryText()),
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: _surahResults.length + _results.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, i) {
              if (i < _surahResults.length) {
                final surah = _surahResults[i];
                final surahAyahs = _loadedAyahs.where((a) => a.surah == surah);
                final page = surahAyahs.isEmpty ? 1 : surahAyahs.first.page;
                return ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(_surahName(surah)),
                  subtitle: Text('بداية السورة - صفحة $page'),
                  onTap: () => Navigator.pop(context, SearchSelection(page: page)),
                );
              }
              final a = _results[i - _surahResults.length].ayah;
              return ListTile(
                title: Text(
                  a.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontSize: 18, height: 1.8),
                ),
                subtitle: Text(
                  '${_surahName(a.surah)} - الآية ${a.number} - صفحة ${a.page}',
                ),
                onTap: () => Navigator.pop(
                    context,
                    SearchSelection(page: a.page, surah: a.surah, ayah: a.number),
                  ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Indexed {
  const _Indexed(this.ayah, this.padded);

  final Ayah ayah;
  final String padded;
}
