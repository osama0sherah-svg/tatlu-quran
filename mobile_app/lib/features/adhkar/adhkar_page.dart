import 'dart:async';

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
  bool _showingSections = true;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _loading = _load();
  }

  @override
  void dispose() {
    for (final section in _AdhkarSection.values) {
      unawaited(AdhkarProgressStore.reset(section.name));
    }
    super.dispose();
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

  String _sectionLabel(_AdhkarSection section) {
    switch (section) {
      case _AdhkarSection.morning: return 'الصباح';
      case _AdhkarSection.evening: return 'المساء';
      case _AdhkarSection.afterPrayer: return 'بعد الصلاة';
      case _AdhkarSection.sleep: return 'النوم';
      case _AdhkarSection.waking: return 'الاستيقاظ';
      case _AdhkarSection.homeEntry: return 'دخول المنزل';
      case _AdhkarSection.homeExit: return 'الخروج من المنزل';
      case _AdhkarSection.mosqueEntry: return 'دخول المسجد';
      case _AdhkarSection.mosqueExit: return 'الخروج من المسجد';
      case _AdhkarSection.food: return 'الطعام';
      case _AdhkarSection.wudu: return 'الوضوء';
      case _AdhkarSection.toiletEntry: return 'دخول الخلاء';
      case _AdhkarSection.toiletExit: return 'الخروج من الخلاء';
      case _AdhkarSection.quranDuas: return 'أدعية قرآنية';
      case _AdhkarSection.tasbih: return 'التسبيح والذكر';
    }
  }

  IconData _sectionIcon(_AdhkarSection section) {
    switch (section) {
      case _AdhkarSection.morning: return Icons.wb_sunny_outlined;
      case _AdhkarSection.evening: return Icons.nightlight_outlined;
      case _AdhkarSection.afterPrayer: return Icons.self_improvement_outlined;
      case _AdhkarSection.sleep: return Icons.bedtime_outlined;
      case _AdhkarSection.waking: return Icons.wb_twilight_outlined;
      case _AdhkarSection.homeEntry: return Icons.login;
      case _AdhkarSection.homeExit: return Icons.logout;
      case _AdhkarSection.mosqueEntry: return Icons.account_balance_outlined;
      case _AdhkarSection.mosqueExit: return Icons.door_front_door_outlined;
      case _AdhkarSection.food: return Icons.restaurant_outlined;
      case _AdhkarSection.wudu: return Icons.water_drop_outlined;
      case _AdhkarSection.toiletEntry: return Icons.login_outlined;
      case _AdhkarSection.toiletExit: return Icons.logout_outlined;
      case _AdhkarSection.quranDuas: return Icons.menu_book_outlined;
      case _AdhkarSection.tasbih: return Icons.fingerprint_outlined;
    }
  }

  int _completedCount(List<AdhkarItem> items, _AdhkarSection section) {
    var completed = 0;
    for (var i = 0; i < items.length; i++) {
      if (items[i].hasRepeatTarget &&
          AdhkarProgressStore.get(section.name, i) >= items[i].repeatCount) {
        completed++;
      }
    }
    return completed;
  }

  int _firstIncomplete(List<AdhkarItem> items) {
    for (var i = 0; i < items.length; i++) {
      if (!items[i].hasRepeatTarget || _count(i) < items[i].repeatCount) {
        return i;
      }
    }
    return items.length;
  }

  Future<void> _increment(int index, AdhkarItem item) async {
    final section = _section;
    final sectionKey = section.name;
    final next = !item.hasRepeatTarget
        ? (_count(index) + 1).clamp(0, 2147483647).toInt()
        : (_count(index) + 1).clamp(0, item.repeatCount).toInt();
    if (next == _count(index)) return;

    var nextIndex = index;
    List<AdhkarItem>? sectionItems;
    if (item.hasRepeatTarget && next >= item.repeatCount) {
      nextIndex = index + 1;
      final loaded = await _loading;
      sectionItems = _itemsForSection(loaded.collection, section);
      while (nextIndex < sectionItems.length) {
        final candidate = sectionItems[nextIndex];
        if (!candidate.hasRepeatTarget ||
            AdhkarProgressStore.get(sectionKey, nextIndex) < candidate.repeatCount) {
          break;
        }
        nextIndex++;
      }
    }

    await AdhkarProgressStore.set(sectionKey, index, next);
    if (!mounted || _section != section) return;

    final completedSection = item.hasRepeatTarget &&
        next >= item.repeatCount &&
        sectionItems != null &&
        nextIndex >= sectionItems.length &&
        sectionItems.asMap().entries.every((entry) {
          final candidate = entry.value;
          if (!candidate.hasRepeatTarget) return true;
          final count = entry.key == index
              ? next
              : AdhkarProgressStore.get(sectionKey, entry.key);
          return count >= candidate.repeatCount;
        });

    if (completedSection) {
      setState(() {
        for (var i = 0; i < sectionItems!.length; i++) {
          _progress.remove('$sectionKey:$i');
        }
        _activeIndex = 0;
      });
      await AdhkarProgressStore.reset(sectionKey);
      if (mounted && _section == section) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أتممت أذكار هذا القسم، وتم تصفير العداد تلقائيًا.')),
        );
      }
      return;
    }

    setState(() {
      _progress['$sectionKey:$index'] = next;
      if (item.hasRepeatTarget && next >= item.repeatCount) {
        _activeIndex = nextIndex;
      }
    });
  }

  Future<void> _skipCurrent(int index, List<AdhkarItem> items) async {
    if (index >= items.length) return;
    final section = _section;
    var nextIndex = index + 1;
    while (nextIndex < items.length) {
      final candidate = items[nextIndex];
      if (!candidate.hasRepeatTarget ||
          AdhkarProgressStore.get(section.name, nextIndex) <
              candidate.repeatCount) {
        break;
      }
      nextIndex++;
    }
    if (!mounted || _section != section) return;
    setState(() {
      _activeIndex = nextIndex;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم تخطي هذا الذكر دون احتسابه مكتملًا.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _restartCurrent(int index) async {
    final section = _section;
    await AdhkarProgressStore.set(section.name, index, 0);
    if (!mounted || _section != section) return;
    setState(() {
      _progress['${section.name}:$index'] = 0;
      _activeIndex = index;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تمت إعادة عداد الذكر الحالي.'),
        duration: Duration(seconds: 2),
      ),
    );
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
      _activeIndex = 0;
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
    return WillPopScope(
      onWillPop: () async {
        if (!_showingSections) {
          setState(() => _showingSections = true);
          return false;
        }
        return true;
      },
      child: _showingSections
          ? _buildSectionsPage(loaded.collection)
          : _buildSectionPage(loaded),
    );
  }

  Widget _buildSectionsPage(AdhkarCollection collection) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _AdhkarSection.values.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.35,
        ),
        itemBuilder: (context, index) {
          final section = _AdhkarSection.values[index];
          final items = _itemsForSection(collection, section);
          final completed = _completedCount(items, section);
          final total = items.where((item) => item.hasRepeatTarget).length;
          return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                setState(() {
                  _section = section;
                  _activeIndex = _firstIncomplete(items);
                  _showingSections = false;
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_sectionIcon(section), size: 30,
                        color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 8),
                    Text(_sectionLabel(section),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    Text(total == 0 ? '${items.length} أذكار' : '$completed من $total'),
                    if (total > 0) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: completed / total),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionPage(_LoadedAdhkar loaded) {
    final items = _items(loaded.collection);
    final fixedItems = items.where((item) => item.hasRepeatTarget).toList();
    final completed = _completedCount(items, _section);
    final progress = fixedItems.isEmpty ? 0.0 : completed / fixedItems.length;
    final activeItem = _activeIndex < items.length ? items[_activeIndex] : null;
    final totalOpenCount = items.asMap().entries
        .where((entry) => !entry.value.hasRepeatTarget)
        .fold<int>(0, (sum, entry) => sum + _count(entry.key));

    return Scaffold(
      appBar: AppBar(
        title: Text(_sectionTitle),
        leading: IconButton(
          tooltip: 'كل أبواب الأذكار',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _showingSections = true),
        ),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(fixedItems.isEmpty
                      ? 'عدد الأذكار: ${items.length}'
                      : 'أتممت $completed من ${fixedItems.length} ذكر'),
                  if (fixedItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    LinearProgressIndicator(value: progress),
                  ],
                  if (items.any((item) => !item.hasRepeatTarget)) ...[
                    const SizedBox(height: 6),
                    Text('إجمالي مرات الذكر المسجلة: $totalOpenCount'),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            const Center(child: Text('لا توجد أذكار في هذا الباب حاليًا.'))
          else if (activeItem == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      fixedItems.isNotEmpty && completed == fixedItems.length
                          ? Icons.check_circle_outline
                          : Icons.flag_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      fixedItems.isNotEmpty && completed == fixedItems.length
                          ? 'أتممت جميع الأذكار المحددة في هذا الباب'
                          : 'وصلت إلى نهاية قائمة الأذكار',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (fixedItems.isEmpty || completed < fixedItems.length) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'الأذكار التي تخطيتها لم تُحتسب مكتملة، ويمكنك الرجوع إليها.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => setState(
                          () => _activeIndex = _firstIncomplete(items),
                        ),
                        icon: const Icon(Icons.replay),
                        label: const Text('العودة لأول ذكر غير مكتمل'),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            _buildItem(activeItem, loaded.quran, _activeIndex, items),
        ],
      ),
    );
  }

  Widget _buildItem(AdhkarItem item, QuranRepository quran, int index, List<AdhkarItem> items) {
    final count = !item.hasRepeatTarget
        ? _count(index)
        : _count(index).clamp(0, item.repeatCount).toInt();
    final done = item.hasRepeatTarget && count >= item.repeatCount;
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
            const SizedBox(height: 14),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Chip(
                avatar: Icon(!item.hasRepeatTarget ? Icons.touch_app_outlined : Icons.repeat, size: 18),
                label: Text(item.isOpenCounter ? 'عداد مفتوح' : !item.hasSpecifiedRepeatCount ? 'لا يوجد عدد محدد' : item.repeatCount == 1 ? 'يُقال مرة واحدة' : 'يُكرر ${item.repeatCount} مرة'),
              ),
            ),
            if (item.narrator != null || item.source.isNotEmpty || item.repeatSource != null) ...[
              const SizedBox(height: 12),
              if (item.narrator != null)
                Text(
                  item.narrator!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (item.source.isNotEmpty)
                Text(
                  'المصدر: ${item.source}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (item.repeatSource != null && item.repeatSource!.isNotEmpty)
                Text(
                  'دليل عدد التكرار: ${item.repeatSource}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
            if (item.hasRepeatTarget && item.repeatCount > 1) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(minHeight: 7, value: count / item.repeatCount),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              !item.hasRepeatTarget
                  ? 'المرات المسجلة: $count'
                  : 'المطلوب: ${item.repeatCount} • أتممت: $count',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: done ? null : () => _increment(index, item),
                  icon: Icon(done ? Icons.check : Icons.add),
                  label: Text(done ? 'اكتمل' : item.isOpenCounter ? 'سبّح +1' : 'سجّل مرة'),
                ),
                OutlinedButton.icon(
                  onPressed: count == 0 ? null : () => _restartCurrent(index),
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('إعادة العداد'),
                ),
                TextButton.icon(
                  onPressed: () => _skipCurrent(index, items),
                  icon: const Icon(Icons.skip_next),
                  label: const Text('تخطي'),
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
