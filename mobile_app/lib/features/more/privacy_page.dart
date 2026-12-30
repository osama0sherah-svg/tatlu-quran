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
            body: 'تَتْلُو لا يطلب منك حسابًا في النسخة الحالية. تحفظ بيانات القراءة والمفضلة والملاحظات والختمة محليًا على هاتفك. وعند استخدام التلاوات يتصل التطبيق بخوادم MP3Quran لجلب قائمة القراء وتشغيل الملفات الصوتية.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'ما الذي يُحفظ على هاتفك',
            body: '• المفضلة والعلامات المرجعية والملاحظات المرتبطة بالآيات.\n'
                '• تقدم الختمة وإعداداتها.\n'
                '• عداد التسبيح والهدف.\n'
                '• اختيار المظهر (نهاري أو ليلي أو تلقائي).\n\n'
                'هذه البيانات تُخزَّن محليًا في التطبيق، ولا تُزامَن إلى خادم في النسخة الحالية.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'ما الذي لا يفعله التطبيق',
            body: '• لا يرسل بيانات الاستخدام أو الإحصاءات إلى أي جهة.\n'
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
                'نص القرآن والتفسير المضمّنان يعملان دون إنترنت. قائمة القراء وتشغيل التلاوات عبر الإنترنت تحتاج اتصالًا. ويمكن حفظ السور صوتيًا داخل مساحة التطبيق الخاصة للاستماع دون اتصال.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'حذف بياناتك',
            body: 'بياناتك المحلية تُحذف عند إزالة التطبيق من الهاتف. '
                'ويمكنك أيضًا مسح بياناته من إعدادات الهاتف: '
                'الإعدادات ← التطبيقات ← تَتْلُو ← التخزين ← مسح البيانات.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'ملاحظة للنسخة التجريبية',
            body: 'يستخدم التطبيق اتصال الإنترنت للوصول إلى MP3Quran عند تحديث قائمة القراء وتشغيل التلاوات أو تنزيلها. قد يستقبل مزود الخدمة بيانات الاتصال المعتادة مثل عنوان IP وبيانات الطلب. لا يرسل التطبيق إليه المفضلة أو الملاحظات أو سجل القراءة.',
            cardColor: cardColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
          ),
          const SizedBox(height: 12),
          _Block(
            title: 'التغييرات المستقبلية',
            body:
                'إذا أُضيفت لاحقًا حسابات أو مزامنة أو خدمات أخرى، فستُحدّث هذه السياسة وتُوضح البيانات التي تُرسل والجهات التي تستقبلها قبل تفعيلها.',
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
