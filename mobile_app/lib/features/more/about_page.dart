import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import 'privacy_page.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const String appVersion = '0.3.0';
  static const String tanzilUrl = 'https://tanzil.net';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.nightCard : AppColors.dayCard;
    final textColor = isDark ? AppColors.nightText : AppColors.deepPetrol;
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;
    final accent = isDark ? AppColors.nightAccent : AppColors.darkGold;

    return Scaffold(
      appBar: AppBar(title: const Text('حول التطبيق')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Text(
                  'تَتْلُو',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'فَيَطْمَئِنُّ قَلْبُكَ',
                  style: TextStyle(fontSize: 16, color: textColor),
                ),
                const SizedBox(height: 10),
                Text(
                  'الإصدار التجريبي $appVersion',
                  style: TextStyle(fontSize: 13, color: secondaryColor),
                ),
                Text(
                  'نسخة تجريبية غير منشورة',
                  style: TextStyle(fontSize: 12, color: secondaryColor),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _InfoCard(
            title: 'نص القرآن الكريم',
            body:
                'نص القرآن بالرسم العثماني، وبيانات السور والأجزاء والأحزاب: مشروع تنزيل (Tanzil Project).\n'
                'الموقع: tanzil.net\n'
                'الترخيص: Creative Commons Attribution 3.0\n\n'
                'النص في التطبيق كما هو دون أي تعديل.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
            action: TextButton.icon(
              onPressed: () {
                Clipboard.setData(const ClipboardData(text: tanzilUrl));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ رابط تنزيل')),
                );
              },
              icon: Icon(Icons.copy, color: accent, size: 18),
              label: Text('نسخ رابط Tanzil', style: TextStyle(color: accent)),
            ),
          ),
          const SizedBox(height: 12),
          _InfoCard(
            title: 'خط الواجهة',
            body: 'خط Tajawal، مرخّص بموجب SIL Open Font License 1.1.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _InfoCard(
            title: 'خط النص القرآني',
            body: 'خط Amiri Quran، مرخّص بموجب SIL Open Font License 1.1.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Icon(Icons.shield_outlined, color: accent),
              title: Text(
                'الخصوصية والأمان',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              subtitle: Text(
                'ما الذي يُحفظ على هاتفك وما الذي لا يُرسل',
                style: TextStyle(fontSize: 12, color: secondaryColor),
              ),
              trailing: Icon(Icons.chevron_left, color: secondaryColor),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyPage(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _InfoCard(
            title: 'محتويات أخرى',
            body:
                'تراخيص التفسير والأذكار والتلاوات لم تُضَف بعد، وستظهر هنا بعد اعتمادها. '
                'لا يوجد حاليًا محتوى من هذه المصادر داخل التطبيق.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.body,
    required this.cardColor,
    required this.textColor,
    required this.secondaryColor,
    this.action,
  });

  final String title;
  final String body;
  final Color cardColor;
  final Color textColor;
  final Color secondaryColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(fontSize: 14, height: 1.7, color: secondaryColor),
          ),
          if (action != null) ...[
            const SizedBox(height: 4),
            action!,
          ],
        ],
      ),
    );
  }
}
