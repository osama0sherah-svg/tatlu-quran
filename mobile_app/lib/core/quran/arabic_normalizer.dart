/// يحوّل النص العربي إلى صيغة بسيطة للبحث.
/// يحذف التشكيل وعلامات الوقف والتطويل، ويوحّد الهمزات والألف المقصورة والتاء المربوطة.
class ArabicNormalizer {
  const ArabicNormalizer._();

  static final RegExp _marks = RegExp(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
  );

  static final RegExp _alefs = RegExp('[إأآٱ]');

  static String normalize(String input) {
    var s = input.replaceAll(_marks, '');
    s = s
        .replaceAll(_alefs, 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
