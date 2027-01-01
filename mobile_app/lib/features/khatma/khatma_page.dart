import 'package:flutter/material.dart';

import '../../core/quran/last_reading_store.dart';
import '../../core/storage/local_store.dart';
import '../quran/mushaf_page.dart';

class KhatmaPage extends StatefulWidget {
  const KhatmaPage({super.key});

  @override
  State<KhatmaPage> createState() => _KhatmaPageState();
}

class _KhatmaPageState extends State<KhatmaPage> {
  static const int _totalPages = 604;
  static const List<int> _durations = [7, 15, 30, 60];

  static const String _lastPageKey = 'khatma_last_page_v1';
  static const String _startDateKey = 'khatma_start_date_v1';
  static const String _targetDaysKey = 'khatma_target_days_v1';

  late DateTime _startDate;
  late int _targetDays;
  late int _lastPage;
  bool _wirdReadyToComplete = false;

  @override
  void initState() {
    super.initState();
    _lastPage = _loadLastPage();
    _targetDays = _loadTargetDays();
    _startDate = _loadStartDate();
  }

  // ---------- الحفظ والتحميل ----------

  int _loadLastPage() {
    final value = LocalStore.getInt(_lastPageKey) ?? 0;
    if (value < 0) return 0;
    if (value > _totalPages) return _totalPages;
    return value;
  }

  int _loadTargetDays() {
    final value = LocalStore.getInt(_targetDaysKey);
    if (value != null && _durations.contains(value)) return value;
    return 30;
  }

  DateTime _loadStartDate() {
    final raw = LocalStore.getString(_startDateKey);
    final parsed = DateTime.tryParse(raw ?? '');
    if (parsed != null) return parsed;

    // أول مرة: نسجّل تاريخ البداية حتى لا يتغير مع كل فتح للتطبيق.
    final now = DateTime.now();
    LocalStore.setString(_startDateKey, now.toIso8601String());
    LocalStore.setString('khatma_updated_at_v1', now.toUtc().toIso8601String());
    return now;
  }

  void _persist() {
    LocalStore.setInt(_lastPageKey, _lastPage);
    LocalStore.setInt(_targetDaysKey, _targetDays);
    LocalStore.setString(_startDateKey, _startDate.toIso8601String());
    LocalStore.setString(
      'khatma_updated_at_v1',
      DateTime.now().toUtc().toIso8601String(),
    );
  }

  // ---------- الحساب ----------

  int get _pagesPerDay => (_totalPages / _targetDays).ceil();

  bool get _finished => _lastPage >= _totalPages;

  int get _todayFrom => _lastPage + 1;

  int get _todayTo {
    final end = _lastPage + _pagesPerDay;
    return end > _totalPages ? _totalPages : end;
  }

  int get _expectedPage {
    final elapsedDays = DateTime.now().difference(_startDate).inDays;
    final expected = (elapsedDays + 1) * _pagesPerDay;
    return expected > _totalPages ? _totalPages : expected;
  }

  // ---------- الإجراءات ----------

  void _setLastPage(int page) {
    final int safe;
    if (page < 0) {
      safe = 0;
    } else if (page > _totalPages) {
      safe = _totalPages;
    } else {
      safe = page;
    }
    setState(() => _lastPage = safe);
    _persist();
  }

  Future<void> _openTodayWird() async {
    if (_finished || _wirdReadyToComplete) return;
    final savedPage = LastReadingStore.page;
    final startPage = savedPage >= _todayFrom && savedPage <= _todayTo
        ? savedPage
        : _todayFrom;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MushafPage(initialPage: startPage, maxPage: _todayTo),
      ),
    );
    if (!mounted) return;
    if (LastReadingStore.page >= _todayTo) {
      setState(() => _wirdReadyToComplete = true);
    }
  }

  void _completeWird() {
    if (!_wirdReadyToComplete || _finished) return;
    final completedThrough = _todayTo;
    _setLastPage(completedThrough);
    setState(() => _wirdReadyToComplete = false);
  }

  void _setDuration(int days) {
    setState(() => _targetDays = days);
    _persist();
  }

  Future<void> _confirmRestart() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          content: const Text(
            'هل تريد بدء الختمة من جديد؟ سيُصفّر التقدم الحالي.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('بدء من جديد'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      setState(() {
        _lastPage = 0;
        _startDate = DateTime.now();
      });
      _persist();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final percent = (_lastPage * 100 / _totalPages).round();
    final expected = _expectedPage;
    final behind = expected - _lastPage;

    final String statusText;
    final Color statusColor;
    if (_finished) {
      statusText = 'تمت الختمة، تقبّل الله منك';
      statusColor = scheme.primary;
    } else if (behind > 0) {
      statusText = 'باقي عليك $behind صفحة لتلحق المسار';
      statusColor = scheme.error;
    } else {
      statusText = 'أنت على المسار أو متقدم';
      statusColor = scheme.primary;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('الختمة ومتابعة الإنجاز'),
        actions: [
          IconButton(
            tooltip: 'بدء من جديد',
            icon: const Icon(Icons.restart_alt),
            onPressed: _lastPage == 0 ? null : _confirmRestart,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('التقدم', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    'وصلت إلى صفحة $_lastPage من $_totalPages',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: _lastPage / _totalPages),
                  const SizedBox(height: 8),
                  Text(
                    'نسبة الإنجاز $percent%',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('مدة الختمة', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _durations.map((days) {
                      return ChoiceChip(
                        label: Text('$days يوم'),
                        selected: _targetDays == days,
                        onSelected: (_) => _setDuration(days),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text('الورد اليومي: $_pagesPerDay صفحة'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ورد اليوم', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    _finished
                        ? 'تمت الختمة'
                        : 'من صفحة $_todayFrom إلى صفحة $_todayTo',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _finished || _wirdReadyToComplete
                        ? null
                        : _openTodayWird,
                    icon: const Icon(Icons.menu_book_rounded),
                    label: Text(
                      _lastPage == 0
                          ? 'اقرأ الورد اليومي'
                          : 'اقرأ الورد التالي',
                    ),
                  ),
                  if (_wirdReadyToComplete) ...[
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: _completeWird,
                      child: const Text('أتممت الورد'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('المتابعة', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text('المطلوب حتى نهاية اليوم: صفحة $expected'),
                  const SizedBox(height: 4),
                  Text(
                    statusText,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
