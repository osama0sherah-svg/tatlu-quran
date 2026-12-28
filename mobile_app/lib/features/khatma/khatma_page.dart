import 'package:flutter/material.dart';

import '../../core/khatma/khatma_store.dart';
import '../../core/notifications/khatma_notification_service.dart';
import '../../core/storage/local_store.dart';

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

  final TextEditingController _pageController = TextEditingController();
  late DateTime _startDate;
  late int _targetDays;
  late int _lastPage;
  late List<KhatmaDay> _history;
  TimeOfDay? _reminderTime;

  @override
  void initState() {
    super.initState();
    _lastPage = _loadLastPage();
    _targetDays = _loadTargetDays();
    _startDate = _loadStartDate();
    _history = KhatmaStore.history();
    final hour = KhatmaStore.reminderHour();
    final minute = KhatmaStore.reminderMinute();
    if (hour != null && minute != null) {
      _reminderTime = TimeOfDay(hour: hour, minute: minute);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
    return now;
  }

  void _persist() {
    LocalStore.setInt(_lastPageKey, _lastPage);
    LocalStore.setInt(_targetDaysKey, _targetDays);
    LocalStore.setString(_startDateKey, _startDate.toIso8601String());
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
    final previous = _lastPage;
    setState(() => _lastPage = safe);
    _persist();
    if (safe > previous) {
      KhatmaStore.addDay(previous + 1, safe).then((_) {
        if (!mounted) return;
        setState(() => _history = KhatmaStore.history());
      });
    }
  }

  int? _parsePage(String input) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    final buffer = StringBuffer();
    for (final ch in input.trim().split('')) {
      final index = arabicDigits.indexOf(ch);
      buffer.write(index >= 0 ? index.toString() : ch);
    }
    return int.tryParse(buffer.toString());
  }

  void _saveFromField() {
    final page = _parsePage(_pageController.text);
    if (page == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب رقم صفحة صحيحًا بين 1 و 604')),
      );
      return;
    }
    _setLastPage(page);
    _pageController.clear();
    FocusScope.of(context).unfocus();
  }

  void _markTodayDone() {
    _setLastPage(_lastPage + _pagesPerDay);
  }

  void _setDuration(int days) {
    setState(() => _targetDays = days);
    _persist();
  }

  Future<void> _chooseReminder() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? const TimeOfDay(hour: 20, minute: 0),
    );
    if (picked == null || !mounted) return;
    final granted = await KhatmaNotificationService.requestPermission();
    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى السماح بالإشعارات لتفعيل التذكير')),
      );
      return;
    }
    await KhatmaStore.setReminder(picked.hour, picked.minute);
    await KhatmaNotificationService.scheduleDaily(
      hour: picked.hour,
      minute: picked.minute,
    );
    setState(() => _reminderTime = picked);
  }

  Future<void> _clearReminder() async {
    await KhatmaStore.clearReminder();
    await KhatmaNotificationService.cancel();
    if (!mounted) return;
    setState(() => _reminderTime = null);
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
      KhatmaStore.clearHistory().then((_) {
        if (mounted) setState(() => _history = const []);
      });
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
                  FilledButton(
                    onPressed: _finished ? null : _markTodayDone,
                    child: const Text('أنهيت ورد اليوم'),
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
                  Text('تذكير الختمة', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    _reminderTime == null
                        ? 'لا يوجد تذكير يومي'
                        : 'التذكير اليومي عند ${_reminderTime!.format(context)}',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      FilledButton(
                        onPressed: _chooseReminder,
                        child: const Text('اختيار الوقت'),
                      ),
                      if (_reminderTime != null) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _clearReminder,
                          child: const Text('إيقاف'),
                        ),
                      ],
                    ],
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
                  Text('السجل اليومي', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (_history.isEmpty)
                    const Text('سيظهر تقدمك اليومي عند تسجيل صفحات جديدة')
                  else
                    ..._history.take(7).map(
                          (day) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              '${day.date}: من صفحة ${day.fromPage} إلى ${day.toPage}',
                            ),
                          ),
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
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تسجيل الصفحة الحالية',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _pageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'رقم آخر صفحة وصلت إليها',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _saveFromField(),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _saveFromField,
                    child: const Text('حفظ'),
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
