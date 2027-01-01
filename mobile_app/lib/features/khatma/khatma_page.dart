import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/khatma/khatma_index.dart';
import '../../core/storage/local_store.dart';
import '../quran/mushaf_page.dart';

class KhatmaPage extends StatefulWidget {
  const KhatmaPage({super.key});
  @override
  State<KhatmaPage> createState() => _KhatmaPageState();
}

class _KhatmaPageState extends State<KhatmaPage> {
  static const _durations = [7, 15, 30, 60];
  static const _divisionKey = 'khatma_division_v2';
  static const _daysKey = 'khatma_target_days_v1';
  static const _startKey = 'khatma_start_date_v1';
  static const _pendingKey = 'khatma_pending_wird_v2';
  static const _pendingUnitsKey = 'khatma_pending_units_per_day_v2';
  late KhatmaDivision _division;
  late int _days;
  late DateTime _startDate;
  late int _completed;
  late int _dailyUnits;
  late bool _pending;
  int? _pendingUnitsPerDay;
  late Future<KhatmaIndex> _indexFuture;

  String get _progressKey => 'khatma_completed_units_v2_${_division.name}';
  String _dailyUnitsKey(KhatmaDivision division) =>
      'khatma_daily_units_v2_${division.name}';

  int _totalUnitsFor(KhatmaDivision division) => switch (division) {
        KhatmaDivision.page => 604,
        KhatmaDivision.quarterHizb => 240,
        KhatmaDivision.halfHizb => 120,
        KhatmaDivision.hizb => 60,
        KhatmaDivision.juz => 30,
      };

  @override
  void initState() {
    super.initState();
    _division = KhatmaDivision.values.firstWhere(
      (v) => v.name == LocalStore.getString(_divisionKey),
      orElse: () => KhatmaDivision.page,
    );
    _days = LocalStore.getInt(_daysKey) ?? 30;
    if (!_durations.contains(_days)) _days = 30;
    _startDate = DateTime.tryParse(LocalStore.getString(_startKey) ?? '') ??
        DateTime.now();
    _completed = _readProgress(_division);
    _dailyUnits = LocalStore.getInt(_dailyUnitsKey(_division)) ??
        (_totalUnitsFor(_division) / _days).ceil();
    _dailyUnits = _dailyUnits.clamp(1, _totalUnitsFor(_division)).toInt();
    _pending = LocalStore.getInt(_pendingKey) == 1;
    _pendingUnitsPerDay = LocalStore.getInt(_pendingUnitsKey);
    _indexFuture = _loadIndex();
  }

  int _readProgress(KhatmaDivision division) {
    final saved = LocalStore.getInt('khatma_completed_units_v2_${division.name}');
    if (saved != null) return saved.clamp(0, 10000).toInt();
    if (division == KhatmaDivision.page) {
      return (LocalStore.getInt('khatma_last_page_v1') ?? 0)
          .clamp(0, 604).toInt();
    }
    return 0;
  }

  Future<KhatmaIndex> _loadIndex() async => KhatmaIndex.fromXml(
        await rootBundle.loadString('assets/quran/quran-data.xml'),
      );

  Future<void> _save() async {
    await LocalStore.setInt(_progressKey, _completed);
    await LocalStore.setInt(_pendingKey, _pending ? 1 : 0);
    if (_pending && _pendingUnitsPerDay != null) {
      await LocalStore.setInt(_pendingUnitsKey, _pendingUnitsPerDay!);
    } else {
      await LocalStore.remove(_pendingUnitsKey);
    }
    await LocalStore.setInt(_dailyUnitsKey(_division), _dailyUnits);
    await LocalStore.setString(_divisionKey, _division.name);
    await LocalStore.setInt(_daysKey, _days);
    await LocalStore.setString(_startKey, _startDate.toIso8601String());
    if (_division == KhatmaDivision.page) {
      await LocalStore.setInt('khatma_last_page_v1', _completed);
    }
    await LocalStore.setString(
      'khatma_updated_at_v1',
      DateTime.now().toUtc().toIso8601String(),
    );
  }

  int _perDay(int total) => _dailyUnits.clamp(1, total).toInt();

  Future<void> _openWird(KhatmaIndex index) async {
    final starts = index.startsFor(_division);
    final perDay = _pending && _pendingUnitsPerDay != null
        ? _pendingUnitsPerDay!
        : _perDay(starts.length);
    if (_completed >= starts.length) return;
    final range = index.rangeForDay(
      division: _division,
      dayIndex: _completed ~/ perDay,
      unitsPerDay: perDay,
    );
    // نحفظ حالة الورد قبل فتح المصحف؛ وإذا عاد المستخدم لاحقًا
    // أو أُغلق التطبيق، يستطيع استكمال الورد نفسه دون فقد التقدم.
    if (!_pending) {
      setState(() {
        _pending = true;
        _pendingUnitsPerDay = perDay;
      });
      await _save();
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MushafPage(
          initialPage: range.startPage,
          minPage: range.startPage,
          maxPage: range.endPage,
          highlightSurah: range.start.surah,
          highlightAyah: range.start.ayah,
        ),
      ),
    );
  }

  Future<void> _completeWird(KhatmaIndex index) async {
    if (!_pending) return;
    final starts = index.startsFor(_division);
    final perDay = _pendingUnitsPerDay ?? _perDay(starts.length);
    final range = index.rangeForDay(
      division: _division,
      dayIndex: _completed ~/ perDay,
      unitsPerDay: perDay,
    );
    setState(() {
      _completed = range.endUnit;
      _pending = false;
      _pendingUnitsPerDay = null;
    });
    await _save();
  }

  Future<void> _changeDivision(KhatmaDivision value) async {
    if (value == _division || _pending) return;
    final savedUnits = LocalStore.getInt(_dailyUnitsKey(value));
    final total = _totalUnitsFor(value);
    setState(() {
      _division = value;
      _completed = _readProgress(value);
      _dailyUnits = (savedUnits ?? (total / _days).ceil())
          .clamp(1, total).toInt();
    });
    await _save();
  }

  Future<void> _changeDays(int value, int total) async {
    setState(() {
      _days = value;
      _dailyUnits = (total / value).ceil().clamp(1, total).toInt();
    });
    await _save();
  }

  Future<void> _changeDailyUnits(int value, int total) async {
    setState(() {
      _dailyUnits = value.clamp(1, total).toInt();
      _days = (total / _dailyUnits).ceil();
    });
    await _save();
  }

  Future<void> _restart() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('بدء ختمة جديدة'),
        content: const Text('سيتم تصفير تقدم الختمة الحالية. هل تريد المتابعة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('بدء جديد'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _completed = 0;
      _pending = false;
      _pendingUnitsPerDay = null;
      _startDate = DateTime.now();
    });
    await _save();
  }

  String _label(KhatmaDivision value) => switch (value) {
        KhatmaDivision.page => 'الصفحات',
        KhatmaDivision.quarterHizb => 'أرباع الأحزاب',
        KhatmaDivision.halfHizb => 'أنصاف الأحزاب',
        KhatmaDivision.hizb => 'الأحزاب',
        KhatmaDivision.juz => 'الأجزاء',
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('الختمة والورد اليومي'),
          actions: [
            IconButton(
              tooltip: 'بدء ختمة جديدة',
              onPressed: _restart,
              icon: const Icon(Icons.restart_alt),
            ),
          ],
        ),
        body: FutureBuilder<KhatmaIndex>(
          future: _indexFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('تعذر تحميل تقسيمات المصحف: ${snapshot.error}'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return _content(context, snapshot.data!);
          },
        ),
      );

  Widget _content(BuildContext context, KhatmaIndex index) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = index.startsFor(_division).length;
    final done = _completed.clamp(0, total).toInt();
    final perDay = _perDay(total);
    final estimatedDays = (total / perDay).ceil();
    final finished = done >= total;
    final range = finished
        ? null
        : index.rangeForDay(
            division: _division,
            dayIndex: done ~/ (_pending && _pendingUnitsPerDay != null
                ? _pendingUnitsPerDay!
                : perDay),
            unitsPerDay: _pending && _pendingUnitsPerDay != null
                ? _pendingUnitsPerDay!
                : perDay,
          );
    final percent = (done * 100 / total).round();
    final expected = (((DateTime.now().difference(_startDate).inDays + 1) *
                perDay)
            .clamp(0, total))
        .toInt();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تقدم الختمة', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text('$done من $total ${_label(_division)}'),
                const SizedBox(height: 10),
                LinearProgressIndicator(value: done / total),
                const SizedBox(height: 8),
                Text('نسبة الإنجاز $percent%'),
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
                Text('تقسيم الختمة', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: KhatmaDivision.values.map((value) => ChoiceChip(
                    label: Text(_label(value)),
                    selected: _division == value,
                    onSelected: _pending ? null : (_) => _changeDivision(value),
                  )).toList(),
                ),
                const SizedBox(height: 14),
                Text('مقدار الورد اليومي', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'تقليل مقدار الورد',
                      onPressed: perDay > 1
                          ? () => _changeDailyUnits(perDay - 1, total)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Expanded(
                      child: Text(
                        '$perDay ${_label(_division)} يوميًا',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'زيادة مقدار الورد',
                      onPressed: perDay < total
                          ? () => _changeDailyUnits(perDay + 1, total)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('مدة الختمة المتوقعة: $estimatedDays يومًا'),
                const SizedBox(height: 10),
                Text('اختيار مدة جاهزة', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: _durations.map((value) => ChoiceChip(
                    label: Text('$value يوم'),
                    selected: perDay == (total / value).ceil(),
                    onSelected: (_) => _changeDays(value, total),
                  )).toList(),
                ),
                if (_pending) ...[
                  const SizedBox(height: 8),
                  Text(
                    'يمكنك تعديل مقدار الأوراد التالية، وسيبقى الورد المفتوح محفوظًا كما هو. لا يمكن تغيير نوع التقسيم حتى إتمام هذا الورد.',
                    style: theme.textTheme.bodySmall,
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
                Text('ورد اليوم', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (finished)
                  const Text('أتممت الختمة، تقبّل الله منك.')
                else ...[
                  Text(
                    'من ${range!.start.surah}:${range.start.ayah} — إلى '
                    '${range.endExclusive == null ? 'نهاية المصحف' : '${range.endExclusive!.surah}:${range.endExclusive!.ayah} (قبلها)'}',
                  ),
                  Text('صفحات الورد: ${range.startPage} – ${range.endPage}'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _openWird(index),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: Text(
                      _pending ? 'متابعة قراءة الورد في المصحف' : 'افتح الورد في المصحف',
                    ),
                  ),
                  if (_pending) ...[
                    const SizedBox(height: 8),
                    Text(
                      'هذا الورد لم يُسجّل مكتملًا بعد. يمكنك العودة لقراءته، ثم تأكيد إتمامه.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () => _completeWird(index),
                      child: const Text('أتممت الورد اليومي'),
                    ),
                  ],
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
                Text('متابعة الإنجاز', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text('المتوقع حتى اليوم: $expected من $total ${_label(_division)}'),
                Text(
                  finished
                      ? 'اكتملت الختمة'
                      : done < expected
                          ? 'يمكنك متابعة ما فاتك من الورد'
                          : 'أنت على المسار أو متقدم',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
