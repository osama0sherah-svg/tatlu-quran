import '../storage/local_store.dart';

/// يحفظ آخر صفحة قرأها المستخدم على هذا الجهاز، دون الحاجة إلى حساب.
class LastReadingStore {
  LastReadingStore._();

  static const String _key = 'tatlu_last_reading_page_v1';
  static const String _fontSizeKey = 'tatlu_quran_font_size_v1';
  static const String _updatedAtKey = 'tatlu_last_reading_updated_at_v1';
  static const int totalPages = 604;

  static int get page {
    final saved = LocalStore.getInt(_key) ?? 1;
    return saved.clamp(1, totalPages).toInt();
  }

  static double get fontSize =>
      (LocalStore.getInt(_fontSizeKey) ?? 22).clamp(16, 34).toDouble();

  static Future<void> saveFontSize(double value) async {
    await LocalStore.setInt(_fontSizeKey, value.round().clamp(16, 34).toInt());
  }

  static DateTime get lastUpdatedAt =>
      DateTime.tryParse(LocalStore.getString(_updatedAtKey) ?? '') ??
      DateTime.fromMillisecondsSinceEpoch(0);

  static Future<void> savePage(int value) async {
    await LocalStore.setInt(_key, value.clamp(1, totalPages).toInt());
    await LocalStore.setString(_updatedAtKey, DateTime.now().toUtc().toIso8601String());
  }
}
