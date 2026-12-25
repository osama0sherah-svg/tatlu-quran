import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.nightCard : AppColors.dayCard;
    final textColor = isDark ? AppColors.nightText : AppColors.deepPetrol;
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;

    return Scaffold(
      appBar: AppBar(title: const Text('الخصوصية والأمان')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _Block(
            title: 'باختصار',
            body:
                'تَتْلُو لا يرسل بياناتك إلى أي جهة، ولا يطلب منك حسابًا. '
                'كل ما تضيفه (المفضلة والعلامات والملاحظات والختمة والتسبيح) '
                'يبقى على هاتفك وحده.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'ما الذي يُحفظ على هاتفك',
            body:
                '• المفضلة والعلامات المرجعية والملاحظات المرتبطة بالآيات.\n'
                '• تقدم الختمة وإعداداتها.\n'
                '• عداد التسبيح والهدف.\n'
                '• اختيار المظهر (نهاري أو ليلي أو تلقائي).\n\n'
                'هذه البيانات تُخزَّن محليًا في التطبيق، ولا تُنقل إلى أي خادم.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'ما الذي لا يفعله التطبيق',
            body:
                '• لا يرسل بيانات الاستخدام أو الإحصاءات إلى أي جهة.\n'
                '• لا يستخدم أدوات تحليل أو تتبع.\n'
                '• لا يعرض إعلانات.\n'
                '• لا يطلب إنشاء حساب أو تسجيل دخول.\n'
                '• لا يحتاج الوصول إلى الموقع أو جهات الاتصال أو الصور.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'القرآن والاستخدام دون إنترنت',
            body:
                'نص القرآن مضمّن داخل التطبيق، فتقرأ القرآن والتسبيح والأدوات '
                'دون حاجة إلى إنترنت.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'حذف بياناتك',
            body:
                'بياناتك المحلية تُحذف عند إزالة التطبيق من الهاتف. '
                'ويمكنك أيضًا مسح بياناته من إعدادات الهاتف: '
                'الإعدادات ← التطبيقات ← تَتْلُو ← التخزين ← مسح البيانات.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'ملاحظة للنسخة التجريبية',
            body:
                'النسخة التجريبية التي تبنيها من أداة التطوير قد تطلب صلاحية '
                'الإنترنت لأسباب تقنية تخص التطوير، ولا يستخدمها التطبيق لإرسال '
                'بياناتك. ستُراجع هذه الصلاحية قبل النشر.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'التغييرات المستقبلية',
            body:
                'إذا أضفنا لاحقًا حسابًا أو مزامنة بين الأجهزة أو أي تحليلات، '
                'سنحدّث هذه الصفحة قبل نشر التحديث، ونطلب موافقتك الواضحة.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.title,
    required this.body,
    required this.cardColor,
    required this.textColor,
    required this.secondaryColor,
  });

  final String title;
  final String body;
  final Color cardColor;
  final Color textColor;
  final Color secondaryColor;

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
        ],
      ),
    );
  }
}
