# إشعارات ونسب المصادر — تَتْلُو

## نص القرآن الكريم

نص القرآن بالرسم العثماني وبيانات السور والصفحات من Tanzil Project.

- الموقع: https://tanzil.net
- الترخيص المعلن في ملفات المشروع: Creative Commons Attribution 3.0 (CC BY 3.0).
- يُحفظ النص كما ورد من المصدر دون تعديل، مع إبقاء إشعار النسبة والترخيص.

## الخطوط

- Tajawal: Copyright 2018 Boutros International. مرخّص بموجب SIL Open Font License 1.1. النص الكامل مرفق في `mobile_app/assets/fonts/Tajawal-OFL.txt`. المصدر: https://github.com/googlefonts/tajawal.
- Amiri Quran: Copyright 2010-2022 The Amiri Quran Project Authors. مرخّص بموجب SIL Open Font License 1.1. إشعار الحقوق والنص الكامل مرفقان في `mobile_app/assets/fonts/OFL.txt`. المصدر: https://github.com/aliftype/amiri.

## التفسير الميسّر

- الناشر: مجمع الملك فهد لطباعة المصحف الشريف.
- النسخة الرقمية: AlQuran.cloud (`ar.muyassar`).
- المصدر: https://api.alquran.cloud/v1/quran/ar.muyassar
- سجل `edriso/ayah/NOTICE`: https://github.com/edriso/ayah/blob/main/NOTICE
- يذكر سجل المشروع استخدامًا تعليميًا غير تجاري، لكنه ليس ترخيصًا صادرًا لتطبيق تَتْلُو. لا يُدّعى وجود إذن تجاري أو حق إعادة توزيع مستقل؛ يلزم توثيق موافقة الناشر قبل النشر التجاري.

## التلاوات

- دليل القراء وبيانات التلاوات: MP3Quran.net.
- سياسة الحقوق الرسمية: https://mp3quran.org/eng/privacy — تنص على إتاحة الحقوق للجميع وتجيز للزائر أو المطور استخدام مواد الموقع أو روابطه.
- صفحة التواصل تكرر التصريح: https://mp3quran.org/eng/contact-us.
- توثيق API: https://docs.mp3quran.net/ (توثيق تقني وليس ترخيص ملفات مستقلًا).
- يستخدم التطبيق روابط MP3Quran مباشرة ولا يضمّن ملفات صوتية داخل APK. نحافظ على اسم القارئ والمصدر، ونطلب تأكيدًا إضافيًا قبل إعادة استضافة الملفات أو توزيعها كحزمة مستقلة.

## الحزم البرمجية

الحزم المباشرة موضحة في mobile_app/pubspec.yaml، والحزم غير المباشرة في mobile_app/pubspec.lock. تعرض شاشة «حول التطبيق» سجل Flutter المدمج عبر `showLicensePage`؛ ويجب حفظ ناتج `flutter pub licenses` ضمن مستندات كل إصدار.
