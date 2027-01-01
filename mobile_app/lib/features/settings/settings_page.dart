import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/quran/last_reading_store.dart';
import '../../core/theme/app_theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late double _fontSize;

  @override
  void initState() {
    super.initState();
    _fontSize = LastReadingStore.fontSize;
  }

  void _setFontSize(double value) {
    setState(() => _fontSize = value);
    unawaited(LastReadingStore.saveFontSize(value));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('المظهر', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeModeNotifier,
            builder: (context, mode, _) {
              return SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    label: Text('نهاري'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    label: Text('ليلي'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    label: Text('تلقائي'),
                    icon: Icon(Icons.brightness_auto_outlined),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (selection) {
                  themeModeNotifier.value = selection.first;
                },
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            'يُحفظ اختيار المظهر تلقائيًا على هذا الجهاز.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          Text('القراءة', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.text_fields),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('حجم خط القرآن')),
                      Text(_fontSize.round().toString()),
                    ],
                  ),
                  Slider(
                    min: 16,
                    max: 34,
                    divisions: 9,
                    value: _fontSize.clamp(16, 34).toDouble(),
                    label: _fontSize.round().toString(),
                    onChanged: _setFontSize,
                  ),
                  Text(
                    'يُطبّق الحجم عند فتح المصحف أو القراءة النصية، ويُحفظ تلقائيًا.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('عن التطبيق', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('تَتْلُو (TATLU)'),
                  SizedBox(height: 4),
                  Text('الإصدار 0.3.0'),
                  SizedBox(height: 12),
                  Text(
                    'نص القرآن الكريم: Tanzil Project - https://tanzil.net - '
                    'مرخّص بموجب Creative Commons Attribution 3.0.',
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
