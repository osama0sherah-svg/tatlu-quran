import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'mushaf_page.dart';
import 'quran_reading_page.dart';

class QuranTabPage extends StatelessWidget {
  const QuranTabPage({super.key});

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
          'القرآن الكريم',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'اختر طريقة القراءة',
          style: TextStyle(fontSize: 14, color: secondaryColor),
        ),
        const SizedBox(height: 20),
        _OptionCard(
          title: 'المصحف التقليدي',
          subtitle: 'تقليب الصفحات كما في المصحف',
          icon: Icons.menu_book_rounded,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MushafPage()),
          ),
        ),
        const SizedBox(height: 12),
        _OptionCard(
          title: 'القراءة النصية',
          subtitle: 'قراءة متتابعة مع تكبير الخط',
          icon: Icons.article_outlined,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const QuranReadingPage(),
            ),
          ),
        ),
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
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
              Icon(icon, color: accent, size: 30),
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
