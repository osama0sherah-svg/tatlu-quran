import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/storage/local_store.dart';

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  static const List<int> _targets = [0, 33, 99, 100];

  static const String _countKey = 'tasbih_count_v1';
  static const String _targetKey = 'tasbih_target_v1';
  static const String _labelKey = 'tasbih_label_v1';

  final TextEditingController _labelController = TextEditingController();
  late int _count;
  late int _target;

  @override
  void initState() {
    super.initState();
    _count = _loadCount();
    _target = _loadTarget();
    _labelController.text = LocalStore.getString(_labelKey) ?? '';
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  // ---------- الحفظ والتحميل ----------

  int _loadCount() {
    final value = LocalStore.getInt(_countKey) ?? 0;
    return value < 0 ? 0 : value;
  }

  int _loadTarget() {
    final value = LocalStore.getInt(_targetKey);
    if (value != null && _targets.contains(value)) return value;
    return 0;
  }

  void _persistCount() {
    LocalStore.setInt(_countKey, _count);
  }

  void _persistTarget() {
    LocalStore.setInt(_targetKey, _target);
  }

  void _persistLabel() {
    LocalStore.setString(_labelKey, _labelController.text.trim());
  }

  // ---------- الإجراءات ----------

  void _increment() {
    final next = _count + 1;
    setState(() => _count = next);
    _persistCount();

    if (_target > 0 && next == _target) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم بلوغ الهدف')),
      );
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _setTarget(int target) {
    setState(() => _target = target);
    _persistTarget();
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          content: const Text('هل تريد تصفير العداد؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('تصفير'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      setState(() => _count = 0);
      _persistCount();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = _labelController.text.trim();
    final double progress =
        _target > 0 ? (_count / _target > 1 ? 1.0 : _count / _target) : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المسبحة'),
        actions: [
          IconButton(
            tooltip: 'تصفير',
            icon: const Icon(Icons.refresh),
            onPressed: _count == 0 ? null : _confirmReset,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _labelController,
              textAlign: TextAlign.center,
              onChanged: (_) {
                setState(() {});
                _persistLabel();
              },
              decoration: const InputDecoration(
                labelText: 'اسم الذكر (اختياري)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: _targets.map((t) {
                return ChoiceChip(
                  label: Text(t == 0 ? 'بدون هدف' : '$t'),
                  selected: _target == t,
                  onSelected: (_) => _setTarget(t),
                );
              }).toList(),
            ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (label.isNotEmpty)
                      Text(
                        label,
                        style: theme.textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                    const SizedBox(height: 8),
                    Text(
                      '$_count',
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                      ),
                    ),
                    if (_target > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        'من $_target',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: 200,
                        child: LinearProgressIndicator(value: progress),
                      ),
                    ],
                    const SizedBox(height: 32),
                    SizedBox(
                      width: 200,
                      height: 200,
                      child: FilledButton(
                        onPressed: _increment,
                        style: FilledButton.styleFrom(
                          shape: const CircleBorder(),
                        ),
                        child: const Text(
                          'اضغط',
                          style: TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
