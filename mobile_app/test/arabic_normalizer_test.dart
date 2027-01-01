import 'package:flutter_test/flutter_test.dart';

import 'package:tatlu_quran/core/quran/arabic_normalizer.dart';

void main() {
  group('ArabicNormalizer.normalize', () {
    test('removes tashkeel, Quranic marks, and tatweel', () {
      expect(
        ArabicNormalizer.normalize('بِسْمِ اللَّهِ الرَّحْمَٰنِ'),
        'بسم الله الرحمن',
      );
      expect(ArabicNormalizer.normalize('الرَّحْمَٰنُ۞'), 'الرحمن');
      expect(ArabicNormalizer.normalize('مَالِكِ'), 'مالك');
    });

    test('normalizes alef variants and hamza carriers', () {
      expect(
        ArabicNormalizer.normalize('إِنَّ أَحْمَدَ آدَمَ ٱلْقُرْآن'),
        'ان احمد ادم القران',
      );
      expect(ArabicNormalizer.normalize('سُؤَالٌ شَيْئٌ'), 'سوال شيي');
    });

    test('normalizes alef maqsura and taa marbuta', () {
      expect(ArabicNormalizer.normalize('هُدَىٰ رَحْمَةٌ'), 'هدي رحمه');
    });

    test('collapses whitespace and trims the result', () {
      expect(
        ArabicNormalizer.normalize('  قُلْ   هُوَ\nاللَّهُ  '),
        'قل هو الله',
      );
      expect(ArabicNormalizer.normalize('   '), isEmpty);
    });

    test('preserves ordinary Arabic letters and digits', () {
      expect(ArabicNormalizer.normalize('الحمد 123 لله'), 'الحمد 123 لله');
    });
  });
}
