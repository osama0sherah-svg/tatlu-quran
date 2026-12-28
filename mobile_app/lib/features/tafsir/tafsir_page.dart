import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/quran/quran_repository.dart';

class TafsirPage extends StatefulWidget {
  const TafsirPage({
    super.key,
    this.initialSurah = 1,
    this.initialAyah = 1,
  });

  final int initialSurah;
  final int initialAyah;

  @override
  State<TafsirPage> createState() => _TafsirPageState();
}

class _TafsirPageState extends State<TafsirPage> {
  static final RegExp _surahTag = RegExp(
    r'<sura index="(\d+)" ayas="(\d+)"[^>]*name="([^"]+)"',
  );

  final TextEditingController _ayahController = TextEditingController();
  late final Future<Map<int, _SurahInfo>> _loading;
  int _surah = 1;
  int _ayah = 1;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _surah = widget.initialSurah.clamp(1, 114);
    _ayah = widget.initialAyah;
    _ayahController.text = _ayah.toString();
    _loading = _loadSurahs();
  }

  @override
  void dispose() {
    _ayahController.dispose();
    super.dispose();
  }

  Future<Map<int, _SurahInfo>> _loadSurahs() async {
    final xml =
        await rootBundle.loadString(QuranRepository.metadataAssetPath);
    return {
      for (final match in _surahTag.allMatches(xml))
        int.parse(match.group(1)!): _SurahInfo(
          name: match.group(3)!,
          ayahCount: int.parse(match.group(2)!),
        ),
    };
  }

  static Uri buildUri(int surah, int ayah) =>
      Uri.parse('https://quran.com/$surah/$ayah/tafsirs');

  Uri get _tafsirUri => buildUri(_surah, _ayah);

  Future<void> _openTafsir() async {
    final parsed = int.tryParse(_ayahController.text.trim());
    final surahInfo = (await _loading)[_surah];
    if (parsed == null || surahInfo == null) return;
    if (parsed < 1 || parsed > surahInfo.ayahCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'اختر رقم آية من 1 إلى ${surahInfo.ayahCount}',
          ),
        ),
      );
      return;
    }
    setState(() {
      _ayah = parsed;
      _opening = true;
    });

    final launched = await launchUrl(
      _tafsirUri,
      mode: LaunchMode.externalApplication,
    );
    if (!mounted) return;
    setState(() => _opening = false);
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح تفسير الآية في المتصفح')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('التفسير والتدبر')),
      body: FutureBuilder<Map<int, _SurahInfo>>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('تعذر تحميل فهرس السور:\n${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final surahs = snapshot.data!;
          final surahInfo = surahs[_surah]!;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'اختر الآية',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _surah,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'السورة',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (var surah = 1; surah <= 114; surah++)
                            DropdownMenuItem(
                              value: surah,
                              child: Text(surahs[surah]?.name ?? 'سورة $surah'),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _surah = value;
                            final count = surahs[value]!.ayahCount;
                            if (_ayah > count) _ayah = count;
                            _ayahController.text = _ayah.toString();
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _ayahController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText:
                              'رقم الآية (1 - ${surahInfo.ayahCount})',
                          border: const OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _openTafsir(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _opening ? null : _openTafsir,
                icon: _opening
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.open_in_new),
                label: const Text('فتح التفسير والتدبر'),
              ),
              const SizedBox(height: 12),
              Text(
                'يفتح تفسير الآية المختارة على Quran.com في المتصفح الخارجي.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Text(
                'ملاحظة: التفسير يعتمد على مصدر خارجي، وقد يتطلب اتصالًا بالإنترنت.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SurahInfo {
  const _SurahInfo({
    required this.name,
    required this.ayahCount,
  });

  final String name;
  final int ayahCount;
}
