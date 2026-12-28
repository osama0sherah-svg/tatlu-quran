import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/quran_integrity.dart';
import 'privacy_page.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  Future<void> _runCheck(BuildContext context) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('جارٍ الفحص...'),
          ],
        ),
      ),
    );

    final result = await QuranIntegrityCheck.run();

    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(result.passed ? 'الفحص ناجح' : 'الفحص فيه ملاحظات'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in result.lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(line),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('حول التطبيق')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            children: [
              Text(
                'تَتْلُو',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'فَيَطْمَئِنُّ قَلْبُكَ',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'الإصدار 0.3.0 — نسخة تجريبية غير منشورة',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 20),
          _InfoCard(
            title: 'نص القرآن الكريم',
            children: [
              const Text(
                'نص القرآن بالرسم العثماني، وبيانات السور والأجزاء والأحزاب: '
                'مشروع تنزيل (Tanzil Project).',
              ),
              const SizedBox(height: 6),
              const Text('الموقع: tanzil.net'),
              const Text('الترخيص: Creative Commons Attribution 3.0'),
              const Text('النص في التطبيق كما هو دون أي تعديل.'),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('نسخ رابط Tanzil'),
                onPressed: () {
                  Clipboard.setData(
                    const ClipboardData(text: 'https://tanzil.net'),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ الرابط')),
                  );
                },
              ),
            ],
          ),
          _InfoCard(
            title: 'خط الواجهة',
            children: const [
              Text(
                'الواجهة بخط Tajawal، مرخّص بموجب SIL Open Font License 1.1.',
              ),
            ],
          ),
          _InfoCard(
            title: 'خط النص القرآني',
            children: const [
              Text(
                'النص القرآني بخط Amiri Quran، مرخّص بموجب SIL Open Font '
                'License 1.1. حقوق الخط لـ The Amiri Quran Project Authors.',
              ),
              SizedBox(height: 6),
              Text('المصدر: github.com/aliftype/amiri'),
            ],
          ),
          _InfoCard(
            title: 'الخصوصية والأمان',
            children: [
              const Text(
                'كل بياناتك تبقى على هاتفك، ولا يرسل التطبيق أي شيء دون علمك.',
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.privacy_tip_outlined),
                label: const Text('اقرأ سياسة الخصوصية'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PrivacyPage()),
                  );
                },
              ),
            ],
          ),
          _InfoCard(
            title: 'فحص سلامة النص',
            children: [
              const Text(
                'يفحص عدد السور والآيات وتسلسلها، ويطابق عدد آيات كل سورة '
                'وعدد الأجزاء والأحزاب والصفحات مع بيانات الملف. '
                'الفحص يعمل محليًا دون إنترنت، ولا يعدّل النص.',
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                icon: const Icon(Icons.verified_outlined),
                label: const Text('تشغيل الفحص'),
                onPressed: () => _runCheck(context),
              ),
            ],
          ),
          _InfoCard(
            title: 'محتويات أخرى',
            children: const [
              Text(
                'الأذكار: نصوص الأذكار أعقبت بمراجعها من كتب السنة، '
                'ولا يُعد ذلك إجازة نقل أو فحصًا شرعيًا مستقلًا للترتيب '
                'والصياغة.',
              ),
              SizedBox(height: 10),
              Text(
                'صفحات المصحف: صور مصحف المدينة مضمّنة داخل التطبيق '
                'للعمل دون إنترنت. المصدر: Quran.com Images، المولّد '
                'المفتوح المصدر يستخدم خطوطًا من مجمع الملك فهد لطباعة '
                'المصحف الشريف.',
              ),
              SizedBox(height: 6),
              Text(
                'حقوق بيانات الصور تتبع أصحابها، وليست بالضرورة تحت رخصة '
                'كود المشروع GPL-3. توثيق Quran Android يطلب استخدامًا '
                'غير ربحي ويذكر أن تراخيص البيانات تختلف، وغالبها '
                'CC BY-NC-ND. لا توزّع هذا التطبيق تجاريًا دون إذن صريح '
                'من أصحاب حقوق الصفحات.',
              ),
              SizedBox(height: 6),
              Text(
                'أُدرجت ملفات الصور من Quran-PNG (نسخة PNG مولّدة '
                'من المشروع الأصلي)، commit b189391.',
              ),
              SizedBox(height: 10),
              Text(
                'التلاوات: البث يستخدم خوادم MP3Quran لأسماء مشاري العفاسي '
                'وعبد الباسط عبد الصمد ومحمود خليل الحصري.',
              ),
              SizedBox(height: 6),
              Text(
                'لم يُتحقق بعد من ترخيص تعاقدي صريح يسمح بإعادة توزيع '
                'التسجيلات تجاريًا. سجل الملكية والترخيص لدى صاحب التسجيل '
                'قبل نشر نسخة تجارية.',
              ),
              SizedBox(height: 10),
              _LicenseLinkButton(
                label: 'رخصة مشروع القرآن Android',
                url: 'https://github.com/quran/quran_android/blob/master/LICENSE',
              ),
              SizedBox(height: 8),
              _LicenseLinkButton(
                label: 'مصدر صور المصحف',
                url: 'https://github.com/quran/quran.com-images',
              ),
              SizedBox(height: 8),
              _LicenseLinkButton(
                label: 'نسخة ملفات صفحات المصحف',
                url: 'https://github.com/GovarJabbar/Quran-PNG',
              ),
              SizedBox(height: 8),
              _LicenseLinkButton(
                label: 'بيان المصدر وشروط الاستخدام',
                url: 'https://github.com/quran/quran_android#using-quran-for-android-code-in-other-projects',
              ),
              SizedBox(height: 8),
              _LicenseLinkButton(
                label: 'خوادم التلاوات',
                url: 'https://mp3quran.net',
              ),
              SizedBox(height: 8),
              _LicenseLinkButton(
                label: 'التفسير والتدبر',
                url: 'https://quran.com',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _InfoCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _LicenseLinkButton extends StatelessWidget {
  final String label;
  final String url;

  const _LicenseLinkButton({
    required this.label,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.copy),
      label: Text(label),
      onPressed: () {
        Clipboard.setData(ClipboardData(text: url));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم نسخ الرابط')),
        );
      },
    );
  }
}
