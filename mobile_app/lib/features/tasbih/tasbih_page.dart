import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  static const List<int> _targets = [0, 33, 99, 100];

  final TextEditingController _labelController = TextEditingController();
  int _count = 0;
  int _target = 0;

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  void _increment() {
    final next = _count + 1;
    setState(() => _count = next);

    if (_target > 0 && next == _target) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم بلوغ الهدف')),
      );
    } else {
      HapticFeedback.selectionClick();
    }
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = _labelController.text.trim();
    final progress = _target > 0 ? (_count / _target).clamp(0.0, 1.0) : 0.0;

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
              onChanged: (_) => setState(() {}),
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
                  onSelected: (_) => setState(() => _target = t),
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
