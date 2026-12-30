import '../storage/local_store.dart';

/// يحفظ آخر صفحة قرأها المستخدم على هذا الجهاز، دون الحاجة إلى حساب.
class LastReadingStore {
  LastReadingStore._();

  static const String _key = 'tatlu_last_reading_page_v1';
  static const int totalPages = 604;

  static int get page {
    final saved = LocalStore.getInt(_key) ?? 1;
    return saved.clamp(1, totalPages).toInt();
  }

  static Future<void> savePage(int value) async {
    await LocalStore.setInt(_key, value.clamp(1, totalPages));
  }
}
