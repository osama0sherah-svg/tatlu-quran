import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/quran_repository.dart';
import '../../core/quran/tafsir_repository.dart';

/// صفحة مستقلة لقراءة التفسير الميسّر آيةً آية.
class TafsirPage extends StatefulWidget {
  const TafsirPage({super.key});

  @override
  State<TafsirPage> createState() => _TafsirPageState();
}

class _TafsirPageState extends State<TafsirPage> {
  static final RegExp _surahTag = RegExp(
    r'<sura index="(\d+)" ayas="\d+" start="\d+" name="([^"]+)"',
  );

  final QuranRepository _quran = QuranRepository();
  late final Future<void> _loading;
  Map<int, String> _surahNames = {};
  int _selectedSurah = 1;

  @override
  void initState() {
    super.initState();
    _loading = _load();
  }

  Future<void> _load() async {
    await _quran.loadAyahs();
    final xml = await rootBundle.loadString(QuranRepository.metadataAssetPath);
    _surahNames = {
      for (final match in _surahTag.allMatches(xml))
        int.parse(match.group(1)!): match.group(2)!,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التفسير الميسّر')),
      body: FutureBuilder<void>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('تعذر تحميل بيانات القرآن أو التفسير.'),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          final ayahs = _quran.ayahsOfSurah(_selectedSurah);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: DropdownButtonFormField<int>(
                  value: _selectedSurah,
                  decoration: const InputDecoration(
                    labelText: 'اختر السورة',
                    border: OutlineInputBorder(),
                  ),
                  isExpanded: true,
                  items: List.generate(114, (index) {
                    final number = index + 1;
                    return DropdownMenuItem<int>(
                      value: number,
                      child: Text(
                        'سورة ${_surahNames[number] ?? number}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
                  onChanged: (value) {
                    if (value != null) setState(() => _selectedSurah = value);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${_surahNames[_selectedSurah] ?? ''} • ${ayahs.length} آية',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  itemCount: ayahs.length,
                  itemBuilder: (context, index) {
                    final ayah = ayahs[index];
                    return _TafsirAyahCard(
                      ayah: ayah,
                      surahName: _surahNames[_selectedSurah] ??
                          'السورة $_selectedSurah',
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text(
                  TafsirRepository.attribution,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TafsirAyahCard extends StatelessWidget {
  const _TafsirAyahCard({
    required this.ayah,
    required this.surahName,
  });

  final Ayah ayah;
  final String surahName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  child: Text('${ayah.number}'),
                ),
                const SizedBox(width: 8),
                Text(
                  '$surahName - الآية ${ayah.number}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              ayah.text,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.justify,
              style: const TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: 21,
                height: 1.9,
              ),
            ),
            const Divider(height: 24),
            FutureBuilder<String?>(
              future: TafsirRepository.forAyah(ayah.surah, ayah.number),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(8),
                    child: Center(child: LinearProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return const Text('تعذر تحميل تفسير هذه الآية.');
                }
                final text = snapshot.data;
                if (text == null || text.isEmpty) {
                  return const Text('لا يتوفر تفسير لهذه الآية.');
                }
                return Text(
                  text,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.justify,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.85),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
