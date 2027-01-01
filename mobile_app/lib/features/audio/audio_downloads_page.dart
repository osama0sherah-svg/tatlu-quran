import 'package:flutter/material.dart';

import '../../core/audio/audio_download_store.dart';
import '../../core/audio/reciter_catalog.dart';
import 'surah_player_page.dart';

class AudioDownloadsPage extends StatefulWidget {
  const AudioDownloadsPage({super.key});

  @override
  State<AudioDownloadsPage> createState() => _AudioDownloadsPageState();
}

class _AudioDownloadsPageState extends State<AudioDownloadsPage> {
  late Future<List<DownloadedSurah>> _downloads;

  @override
  void initState() {
    super.initState();
    _downloads = AudioDownloadStore.list();
  }

  Future<void> _refresh() async {
    setState(() => _downloads = AudioDownloadStore.list());
    await _downloads;
  }

  Future<void> _play(DownloadedSurah item) async {
    final reciters = await ReciterCatalog.load();
    Reciter? reciter;
    for (final candidate in reciters) {
      if (candidate.id == item.reciterId) {
        reciter = candidate;
        break;
      }
    }
    // قد لا يعود القارئ موجودًا في الدليل بعد تحديثه أو عند انقطاع الإنترنت.
    // الملف المحلي يحمل بيانات كافية لفتح مشغل مستقل لهذه السورة.
    final localReciter = reciter ??
        Reciter(
          id: item.reciterId,
          name: item.reciterName,
          base: '',
          pattern: '',
          surahList: {item.surah},
        );
    if (reciter != null) {
      await ReciterCatalog.setSelected(reciter);
    }
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SurahPlayerPage(
        surah: item.surah,
        surahName: item.surahName,
        initialReciter: localReciter,
      ),
    ));
  }

  Future<void> _delete(DownloadedSurah item) async {
    await AudioDownloadStore.remove(item);
    if (!mounted) return;
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التلاوات المحمّلة'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<DownloadedSurah>>(
        future: _downloads,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('تعذر قراءة قائمة التنزيلات.'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? const <DownloadedSurah>[];
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'لا توجد تلاوات محمّلة بعد.\nيمكنك تنزيل السورة من صفحة مشغل التلاوة.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.music_note_outlined),
                ),
                title: Text(item.surahName),
                subtitle: Text(
                  '${item.reciterName} • ${AudioDownloadStore.formatBytes(item.bytes)}',
                ),
                onTap: () => _play(item),
                trailing: IconButton(
                  tooltip: 'حذف التنزيل',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(item),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
