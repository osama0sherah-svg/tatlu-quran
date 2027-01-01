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
            title: 'صفحات المصحف المصوّرة',
            children: const [
              Text(
                'المصدر المرجعي: النسخة الرقمية لمصحف المدينة النبوية، '
                'رواية حفص عن عاصم، إصدار 1441، من مجمع الملك فهد لطباعة '
                'المصحف الشريف. جرى توثيق المصدر وشروط إتاحة النسخة الرقمية '
                'في ملف LICENSE_AUDIT.md بالمستودع.',
              ),
              SizedBox(height: 6),
              Text('المصدر: https://qurancomplex.gov.sa/mushaf-printing'),
              SizedBox(height: 6),
              Text(
                'الإسناد: صفحات مصحف المدينة النبوية برواية حفص عن عاصم، '
                'من إصدار مجمع الملك فهد لطباعة المصحف الشريف بالمدينة المنورة، '
                'بخط الشيخ عثمان طه.',
              ),
              SizedBox(height: 6),
              Text(
                'ملاحظة: استخدام النسخة الرقمية في البرامج موضح من المجمع؛ '
                'ولا يعني ذلك تصريحًا بطباعة مصاحف ورقية للبيع.',
              ),
            ],
          ),
          _InfoCard(
            title: 'التفسير الميسّر',
            children: const [
              Text(
                'النسخة الرقمية المستخدمة من AlQuran.cloud (ar.muyassar)، '
                'والناشر الأصلي مجمع الملك فهد. سجل المصدر المتاح يذكر قيد '
                'الاستخدام التعليمي غير التجاري؛ لذلك لا نعتمدها للنشر التجاري '
                'قبل الحصول على إذن مكتوب أو استبدالها بمصدر ذي ترخيص واضح.',
              ),
              SizedBox(height: 6),
              Text('سجل المصدر: https://github.com/edriso/ayah/blob/main/NOTICE'),
            ],
          ),
          _InfoCard(
            title: 'التلاوات الصوتية',
            children: const [
              Text(
                'بيانات القراء وروابط التلاوات تعتمد على MP3Quran.net. '
                'تنص سياسة الحقوق المنشورة للموقع على إتاحة الحقوق للجميع '
                'وتجيز استخدام مواد الموقع أو روابطه. يستخدم التطبيق الروابط '
                'المباشرة مع نسبة المصدر والقارئ، ولا يضمّن ملفات الصوت داخل '
                'حزمة APK. أي إعادة استضافة أو توزيع مستقل يحتاج تحققًا إضافيًا.',
              ),
              SizedBox(height: 6),
              Text('سياسة الحقوق: https://mp3quran.org/eng/privacy'),
              SizedBox(height: 4),
              Text('توثيق API: https://docs.mp3quran.net/'),
            ],
          ),
          _InfoCard(
            title: 'المكتبات البرمجية',
            children: const [
              Text(
                'تختلف تراخيص حزم Flutter وDart المباشرة وغير المباشرة. '
                'سيُرفق تقرير flutter pub licenses المبني على ملف القفل '
                'الخاص بكل إصدار، مع الاحتفاظ بإشعارات كل حزمة.',
              ),
            ],
          ),
          _InfoCard(
            title: 'التجويد ومحرك المصحف',
            children: const [
              Text(
                'محرك qvp_flutter وبيانات QVP/QTD ما زالت قيد التقييم، '
                'وليست جزءًا مدمجًا في الإصدار الحالي. لن تُضاف رخصها '
                'على أنها مكونات مستخدمة إلا بعد دمجها والتحقق من إصدارات '
                'البيانات وشروط إعادة توزيعها.',
              ),
              SizedBox(height: 6),
              Text('المصدر التقني: https://github.com/quran-ws/quran-engine'),
            ],
          ),
          _InfoCard(
            title: 'تراخيص مكتبات التطبيق',
            children: [
              const Text(
                'يعرض Flutter إشعارات التراخيص التي تسجلها الحزم البرمجية '
                'المستخدمة في هذا البناء، بما فيها الحزم غير المباشرة.',
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.article_outlined),
                label: const Text('عرض جميع تراخيص المكتبات'),
                onPressed: () {
                  showLicensePage(
                    context: context,
                    applicationName: 'تَتْلُو',
                    applicationVersion: '0.3.0',
                    applicationLegalese: 'تطبيق تَتْلُو — جميع الحقوق محفوظة '
                        'لأصحاب المشروع، مع مراعاة تراخيص المكونات الخارجية.',
                  );
                },
              ),
            ],
          ),
          _InfoCard(
            title: 'مراجعة الحقوق قبل النشر',
            children: const [
              Text(
                'التفسير الميسّر والتلاوات يحتاجان إلى استكمال التحقق من '
                'حقوق إعادة التوزيع، كما يجب أرشفة تقرير تراخيص الحزم لكل '
                'بناء. تفاصيل التدقيق وحالات التحقق محفوظة في '
                'LICENSE_AUDIT.md وTHIRD_PARTY_NOTICES.md داخل المستودع.',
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
