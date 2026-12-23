import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../settings/settings_page.dart';

class MoreTabPage extends StatelessWidget {
  const MoreTabPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.nightCard : AppColors.dayCard;
    final textColor = isDark ? AppColors.nightText : AppColors.deepPetrol;
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;
    final accent = isDark ? AppColors.nightAccent : AppColors.darkGold;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'المزيد',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'المظهر',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<ThemeMode>(
                valueListenable: themeModeNotifier,
                builder: (context, mode, _) {
                  return SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('نهاري'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('ليلي'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('تلقائي'),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (selection) {
                        themeModeNotifier.value = selection.first;
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _MoreItem(
          title: 'الحساب والدخول',
          subtitle: 'تسجيل الدخول والمزامنة قريبًا',
          icon: Icons.person_outline,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          onTap: () => _showSoon(context, 'الحساب والدخول'),
        ),
        const SizedBox(height: 12),
        _MoreItem(
          title: 'الإعدادات',
          subtitle: 'المظهر والقراءة وعن التطبيق',
          icon: Icons.settings_outlined,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsPage(),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _MoreItem(
          title: 'حول التطبيق',
          subtitle: 'الإصدار التجريبي 0.3.0',
          icon: Icons.info_outline,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          onTap: () {
            showAboutDialog(
              context: context,
              applicationName: 'تَتْلُو',
              applicationVersion: '0.3.0',
              applicationLegalese: 'نسخة تجريبية غير منشورة',
            );
          },
        ),
      ],
    );
  }

  void _showSoon(BuildContext context, String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name: قريبًا في المرحلة القادمة')),
    );
  }
}

class _MoreItem extends StatelessWidget {
  const _MoreItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.cardColor,
    required this.textColor,
    required this.secondaryColor,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color cardColor;
  final Color textColor;
  final Color secondaryColor;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: accent, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: secondaryColor),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: secondaryColor),
            ],
          ),
        ),
      ),
    );
  }
}
