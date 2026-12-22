import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class SavedTabPage extends StatelessWidget {
  const SavedTabPage({super.key});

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
          'المحفوظات',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'كل ما تحفظه من آيات وملاحظات في مكان واحد',
          style: TextStyle(fontSize: 14, color: secondaryColor),
        ),
        const SizedBox(height: 20),
        _SavedCard(
          title: 'المفضلة',
          subtitle: 'الآيات التي أضفتها للمفضلة',
          icon: Icons.favorite_border,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
        ),
        const SizedBox(height: 12),
        _SavedCard(
          title: 'العلامات المرجعية',
          subtitle: 'مواضع توقفك في القراءة',
          icon: Icons.bookmark_border,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
        ),
        const SizedBox(height: 12),
        _SavedCard(
          title: 'الملاحظات ودفتر التدبر',
          subtitle: 'تأملاتك الشخصية على الآيات',
          icon: Icons.edit_note_outlined,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
        ),
      ],
    );
  }
}

class _SavedCard extends StatelessWidget {
  const _SavedCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.cardColor,
    required this.textColor,
    required this.secondaryColor,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color cardColor;
  final Color textColor;
  final Color secondaryColor;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title: قريبًا في المرحلة القادمة')),
          );
        },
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
