import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/quran_repository.dart';
import '../audio/surah_player_page.dart';

/// يتيح اختيار السورة بعد اختيار القارئ من مكتبة التلاوات.
class SurahSelectionPage extends StatefulWidget {
  const SurahSelectionPage({super.key});

  @override
  State<SurahSelectionPage> createState() => _SurahSelectionPageState();
}

class _SurahSelectionPageState extends State<SurahSelectionPage> {
  static final RegExp _surahTag = RegExp(
    r'<sura index="(\\d+)" ayas="\\d+" start="\\d+" name="([^"]+)"',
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
          return ListView.separated(
            itemCount: 114,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final number = index + 1;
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
