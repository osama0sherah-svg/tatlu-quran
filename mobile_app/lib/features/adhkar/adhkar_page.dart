import 'package:flutter/material.dart';

import '../../core/adhkar/adhkar_progress_store.dart';
import '../../core/adhkar/adhkar_repository.dart';
import '../../core/quran/quran_repository.dart';

class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

enum _AdhkarSection { morning, evening }

class _AdhkarPageState extends State<AdhkarPage> {
  final QuranRepository _quran = QuranRepository();
  late final Future<_LoadedAdhkar> _loading;
  _AdhkarSection _section = _AdhkarSection.morning;
  final Map<String, int> _progress = {};

  @override
  void initState() {
    super.initState();
    _loading = _load();
  }

  Future<_LoadedAdhkar> _load() async {
    final collection = await AdhkarRepository.load();
    await _quran.loadAyahs();
    _loadProgress(collection);
    return _LoadedAdhkar(collection, _quran);
  }

  void _loadProgress(AdhkarCollection collection) {
    for (var i = 0; i < collection.morning.length; i++) {
      _progress['morning:$i'] = AdhkarProgressStore.get('morning', i);
    }
    for (var i = 0; i < collection.evening.length; i++) {
      _progress['evening:$i'] = AdhkarProgressStore.get('evening', i);
    }
  }

  List<AdhkarItem> _items(AdhkarCollection collection) {
    return _section == _AdhkarSection.morning
        ? collection.morning
        : collection.evening;
  }

  String get _sectionKey =>
      _section == _AdhkarSection.morning ? 'morning' : 'evening';

  String get _sectionTitle =>
      _section == _AdhkarSection.morning ? 'أذكار الصباح' : 'أذكار المساء';

  int _count(int index) => _progress['$_sectionKey:$index'] ?? 0;

  Future<void> _markDone(int index) async {
    final loaded = await _loading;
    final item = _items(loaded.collection)[index];
    final current = _count(index);
    final next = current >= item.count ? item.count : current + 1;
    setState(() => _progress['$_sectionKey:$index'] = next);
    await AdhkarProgressStore.set(_sectionKey, index, next);
  }

  Future<void> _resetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تصفير التقدم'),
        content: Text('هل تريد تصفير تقدم $_sectionTitle؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تصفير'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final loaded = await _loading;
    final items = _items(loaded.collection);
    setState(() {
      for (var i = 0; i < items.length; i++) {
        _progress.remove('$_sectionKey:$i');
      }
    });
    await AdhkarProgressStore.reset(_sectionKey);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_LoadedAdhkar>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('الأذكار')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'تعذر تحميل الأذكار:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            appBar: _AdhkarAppBar(),
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return _buildPage(snapshot.data!);
      },
    );
  }

  Widget _buildPage(_LoadedAdhkar loaded) {
    final items = _items(loaded.collection);
    final completed = List.generate(
      items.length,
      (index) => _count(index) >= items[index].count,
    ).where((value) => value).length;
    final progress = items.isEmpty ? 0.0 : completed / items.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الأذكار'),
        actions: [
          IconButton(
            tooltip: 'تصفير التقدم',
            icon: const Icon(Icons.restart_alt),
            onPressed: _resetProgress,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          SegmentedButton<_AdhkarSection>(
            segments: const [
              ButtonSegment(
                value: _AdhkarSection.morning,
                label: Text('الصباح'),
                icon: Icon(Icons.wb_sunny_outlined),
              ),
              ButtonSegment(
                value: _AdhkarSection.evening,
                label: Text('المساء'),
                icon: Icon(Icons.nightlight_outlined),
              ),
            ],
            selected: {_section},
            onSelectionChanged: (selection) {
              setState(() => _section = selection.first);
            },
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _sectionTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text('أتممت $completed من ${items.length} ذكر'),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(value: progress),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(
            items.length,
            (index) => _buildItem(items[index], loaded.quran, index),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(AdhkarItem item, QuranRepository quran, int index) {
    final progress = _count(index);
    final done = progress >= item.count;
    final remaining = item.count - progress;
    final text = item.resolveText(quran);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item.isQuran)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Chip(
                  avatar: const Icon(Icons.menu_book_outlined, size: 18),
                  label: Text(item.quranRef!),
                ),
              ),
            Text(
              text,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontSize: 18, height: 1.9),
            ),
            if (item.narrator != null || item.source.isNotEmpty) ...[
              const SizedBox(height: 12),
              if (item.narrator != null)
                Text(
                  item.narrator!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (item.source.isNotEmpty)
                Text(
                  item.source,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
            const SizedBox(height: 12),
            if (item.count > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  done
                      ? 'اكتمل $item.count مرات'
                      : 'بقي $remaining من ${item.count} مرات',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            FilledButton.icon(
              onPressed: done ? null : () => _markDone(index),
              icon: Icon(done ? Icons.check : Icons.done_all),
              label: Text(
                done
                    ? 'تم الذكر'
                    : (item.count > 1 ? 'الذكر التالي' : 'تم الذكر'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadedAdhkar {
  const _LoadedAdhkar(this.collection, this.quran);

  final AdhkarCollection collection;
  final QuranRepository quran;
}

class _AdhkarAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _AdhkarAppBar();

  @override
  Widget build(BuildContext context) => AppBar(title: const Text('الأذكار'));

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
