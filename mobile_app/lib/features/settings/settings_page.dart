import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
      ),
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
            'يُطبَّق المظهر فورًا، ولا يُحفظ بعد إغلاق التطبيق حتى نربط التخزين الدائم.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          Text('القراءة', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              leading: Icon(Icons.text_fields),
              title: Text('حجم الخط'),
              subtitle: Text('يُضبط من داخل القراءة النصية حاليًا'),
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
