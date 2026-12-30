import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/reciter_catalog.dart';
import '../../core/quran/quran_repository.dart';
import 'surah_player_page.dart';

/// يتيح اختيار سورة متاحة للقارئ المختار.
class SurahSelectionPage extends StatefulWidget {
  const SurahSelectionPage({super.key});

  @override
  State<SurahSelectionPage> createState() => _SurahSelectionPageState();
}

class _SurahSelectionPageState extends State<SurahSelectionPage> {
  static final RegExp _surahTag = RegExp(
    r'<sura index="(\d+)" ayas="\d+" start="\d+" name="([^"]+)"',
  );

  late final Future<Map<int, String>> _loading = _loadNames();

  Future<Map<int, String>> _loadNames() async {
    final xml = await rootBundle.loadString(QuranRepository.metadataAssetPath);
    return {
      for (final match in _surahTag.allMatches(xml))
        int.parse(match.group(1)!): match.group(2)!,
    };
  }

  void _openSurah(int number, String name) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SurahPlayerPage(surah: number, surahName: name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reciter = ReciterCatalog.selected.value;
    return Scaffold(
      appBar: AppBar(title: const Text('اختر السورة')),
      body: FutureBuilder<Map<int, String>>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('تعذر تحميل أسماء السور.'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final names = snapshot.data ?? const <int, String>{};
          final available = List<int>.generate(114, (index) => index + 1)
              .where((number) => reciter == null || reciter.hasSurah(number))
              .toList(growable: false);
          if (available.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'لا تتوفر سور لهذا القارئ في مصدر التلاوة الحالي.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: available.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final number = available[index];
              final name = names[number] ?? 'سورة $number';
              return ListTile(
                leading: CircleAvatar(child: Text('$number')),
                title: Text(name),
                trailing: const Icon(Icons.play_circle_outline),
                onTap: () => _openSurah(number, name),
              );
            },
          );
        },
      ),
    );
  }
}
