# تَتْلُو | TATLU

تطبيق قرآن كريم باللغة العربية يتيح قراءة القرآن بالرسم العثماني، البحث في الآيات، الحفظ والملاحظات، متابعة الختمة، التسبيح، والوضع الليلي.

## بنية المشروع

- `mobile_app/`: مشروع Flutter كامل.
- `mobile_app/android/`: مشروع Android الرسمي المولد بواسطة Flutter.
- `mobile_app/lib/`: كود التطبيق ومكوناته.
- `mobile_app/assets/`: نص القرآن والخطوط وملفات الأذكار ومصادر الصوت.
- `mobile_app/test/`: اختبارات المشروع.
- `.github/workflows/build-apk.yml`: تحليل واختبار وبناء APK تلقائيًا عبر GitHub Actions.

## التشغيل والبناء عبر GitHub Actions

من تبويب **Actions** اختر **Build TATLU APK** ثم شغّل workflow يدويًا. كما يتم تشغيله تلقائيًا عند الدفع إلى فرع `main`.

ينفذ workflow الخطوات التالية:

1. تثبيت Flutter وJava.
2. جلب الاعتماديات.
3. تشغيل `flutter analyze`.
4. تشغيل `flutter test`.
5. بناء Debug APK.
6. رفع APK كـ Artifact.

## مصادر المحتوى

نص القرآن الكريم من مشروع Tanzil، وفق الترخيص الموضح داخل `mobile_app/assets/quran/TANZIL_LICENSE.txt`.
