import 'package:flutter/material.dart';

import '../../core/adhkar/adhkar_progress_store.dart';
import '../../core/adhkar/adhkar_repository.dart';
import '../../core/quran/quran_repository.dart';

class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

enum _AdhkarSection { morning, evening, afterPrayer, sleep, waking, homeEntry, homeExit, mosqueEntry, mosqueExit, food, wudu, toiletEntry, toiletExit, quranDuas, tasbih }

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
    for (final section in _AdhkarSection.values) {
      final items = _itemsForSection(collection, section);
      for (var i = 0; i < items.length; i++) {
        _progress['${section.name}:$i'] = AdhkarProgressStore.get(section.name, i);
      }
    }
  }

  List<AdhkarItem> _itemsForSection(AdhkarCollection collection, _AdhkarSection section) {
    switch (section) {
      case _AdhkarSection.morning: return collection.morning;
      case _AdhkarSection.evening: return collection.evening;
      case _AdhkarSection.afterPrayer: return collection.afterPrayer;
      case _AdhkarSection.sleep: return collection.sleep;
      case _AdhkarSection.waking: return collection.waking;
      case _AdhkarSection.homeEntry: return collection.homeEntry;
      case _AdhkarSection.homeExit: return collection.homeExit;
      case _AdhkarSection.mosqueEntry: return collection.mosqueEntry;
      case _AdhkarSection.mosqueExit: return collection.mosqueExit;
      case _AdhkarSection.food: return collection.food;
      case _AdhkarSection.wudu: return collection.wudu;
      case _AdhkarSection.toiletEntry: return collection.toiletEntry;
      case _AdhkarSection.toiletExit: return collection.toiletExit;
      case _AdhkarSection.quranDuas: return collection.quranDuas;
      case _AdhkarSection.tasbih: return collection.tasbih;
    }
  }

  List<AdhkarItem> _items(AdhkarCollection collection) {
    switch (_section) {
      case _AdhkarSection.morning: return collection.morning;
      case _AdhkarSection.evening: return collection.evening;
      case _AdhkarSection.afterPrayer: return collection.afterPrayer;
      case _AdhkarSection.sleep: return collection.sleep;
      case _AdhkarSection.waking: return collection.waking;
      case _AdhkarSection.homeEntry: return collection.homeEntry;
      case _AdhkarSection.homeExit: return collection.homeExit;
      case _AdhkarSection.mosqueEntry: return collection.mosqueEntry;
      case _AdhkarSection.mosqueExit: return collection.mosqueExit;
      case _AdhkarSection.food: return collection.food;
      case _AdhkarSection.wudu: return collection.wudu;
      case _AdhkarSection.toiletEntry: return collection.toiletEntry;
      case _AdhkarSection.toiletExit: return collection.toiletExit;
      case _AdhkarSection.quranDuas: return collection.quranDuas;
      case _AdhkarSection.tasbih: return collection.tasbih;
    }
  }

  String get _sectionKey => _section.name;

  String get _sectionTitle {
    switch (_section) {
      case _AdhkarSection.morning: return 'أذكار الصباح';
      case _AdhkarSection.evening: return 'أذكار المساء';
      case _AdhkarSection.afterPrayer: return 'أذكار بعد الصلاة';
      case _AdhkarSection.sleep: return 'أذكار النوم';
      case _AdhkarSection.waking: return 'أذكار الاستيقاظ';
      case _AdhkarSection.homeEntry: return 'دخول المنزل';
      case _AdhkarSection.homeExit: return 'الخروج من المنزل';
      case _AdhkarSection.mosqueEntry: return 'دخول المسجد';
      case _AdhkarSection.mosqueExit: return 'الخروج من المسجد';
      case _AdhkarSection.food: return 'أذكار الطعام';
      case _AdhkarSection.wudu: return 'ذكر الوضوء';
      case _AdhkarSection.toiletEntry: return 'دخول الخلاء';
      case _AdhkarSection.toiletExit: return 'الخروج من الخلاء';
      case _AdhkarSection.quranDuas: return 'أدعية من القرآن الكريم';
      case _AdhkarSection.tasbih: return 'التسبيح والاستغفار والصلاة على النبي ﷺ';
    }
  }

  int _count(int index) => _progress['$_sectionKey:$index'] ?? 0;

  Future<void> _increment(int index, AdhkarItem item) async {
    final next = item.isOpenCounter
        ? (_count(index) + 1).clamp(0, 2147483647).toInt()
        : (_count(index) + 1).clamp(0, item.repeatCount).toInt();
    if (next == _count(index)) return;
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
    final fixedItems = items.where((item) => !item.isOpenCounter).toList();
    final completed = fixedItems.where((item) {
      final index = items.indexOf(item);
      return _count(index) >= item.repeatCount;
    }).length;
    final progress = fixedItems.isEmpty ? 0.0 : completed / fixedItems.length;
    final totalOpenCount = items.asMap().entries
        .where((entry) => entry.value.isOpenCounter)
        .fold<int>(0, (sum, entry) => sum + _count(entry.key));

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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _sectionChip(_AdhkarSection.morning, 'الصباح', Icons.wb_sunny_outlined),
              _sectionChip(_AdhkarSection.evening, 'المساء', Icons.nightlight_outlined),
              _sectionChip(_AdhkarSection.afterPrayer, 'بعد الصلاة', Icons.self_improvement_outlined),
              _sectionChip(_AdhkarSection.sleep, 'النوم', Icons.bedtime_outlined),
              _sectionChip(_AdhkarSection.waking, 'الاستيقاظ', Icons.wb_twilight_outlined),
              _sectionChip(_AdhkarSection.homeEntry, 'دخول المنزل', Icons.login),
              _sectionChip(_AdhkarSection.homeExit, 'الخروج من المنزل', Icons.logout),
              _sectionChip(_AdhkarSection.mosqueEntry, 'دخول المسجد', Icons.account_balance_outlined),
              _sectionChip(_AdhkarSection.mosqueExit, 'الخروج من المسجد', Icons.door_front_door_outlined),
              _sectionChip(_AdhkarSection.food, 'الطعام', Icons.restaurant_outlined),
              _sectionChip(_AdhkarSection.wudu, 'الوضوء', Icons.water_drop_outlined),
              _sectionChip(_AdhkarSection.toiletEntry, 'دخول الخلاء', Icons.login_outlined),
              _sectionChip(_AdhkarSection.toiletExit, 'الخروج من الخلاء', Icons.logout_outlined),
              _sectionChip(_AdhkarSection.quranDuas, 'أدعية قرآنية', Icons.menu_book_outlined),
              _sectionChip(_AdhkarSection.tasbih, 'التسبيح والذكر', Icons.fingerprint_outlined),
            ],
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
                  if (fixedItems.isNotEmpty) ...[
                    Text('أتممت $completed من ${fixedItems.length} ذكر'),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(value: progress),
                  ],
                  if (items.any((item) => item.isOpenCounter))
                    Text('إجمالي مرات الذكر المسجلة: $totalOpenCount'),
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

  Widget _sectionChip(_AdhkarSection section, String label, IconData icon) {
    return ChoiceChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      selected: _section == section,
      onSelected: (_) => setState(() => _section = section),
    );
  }

  Widget _buildItem(AdhkarItem item, QuranRepository quran, int index) {
    final count = item.isOpenCounter
        ? _count(index)
        : _count(index).clamp(0, item.repeatCount).toInt();
    final done = !item.isOpenCounter && count >= item.repeatCount;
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.isOpenCounter ? 'العدد: $count' : 'التكرار: $count / ${item.repeatCount}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                FilledButton.icon(
                  onPressed: done ? null : () => _increment(index, item),
                  icon: Icon(done ? Icons.check : Icons.add),
                  label: Text(done ? 'اكتمل' : item.isOpenCounter ? 'سبّح +1' : 'تسجيل التكرار'),
                ),
              ],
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
