import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/quran_repository.dart';
import '../../core/saved/saved_store.dart';
import '../../core/theme/quran_text_style.dart';

/// يفتح نافذة سفلية لآية واحدة: المفضلة، النسخ، العلامة المرجعية، والتفسير (قريبًا).
Future<void> showAyahSheet(
  BuildContext context,
  Ayah ayah,
  String surahName,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return _AyahSheet(ayah: ayah, surahName: surahName);
    },
  );
}

class _AyahSheet extends StatelessWidget {
  const _AyahSheet({required this.ayah, required this.surahName});

  final Ayah ayah;
  final String surahName;

  String get _copyText =>
      '${ayah.text} ﴿${ayah.number}﴾\n$surahName - صفحة ${ayah.page}';

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: _copyText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ الآية')),
    );
  }

  void _toggleFavorite(BuildContext context, bool isFavorite) {
    final saved = SavedAyah(
      surah: ayah.surah,
      number: ayah.number,
      page: ayah.page,
      surahName: surahName,
      text: ayah.text,
    );
    SavedStore.toggleFavorite(saved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite ? 'تمت إزالة الآية من المفضلة' : 'تمت إضافة الآية إلى المفضلة',
        ),
      ),
    );
  }

  void _addBookmark(BuildContext context) {
    SavedStore.addBookmark(ayah.page);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تمت إضافة علامة على الصفحة ${ayah.page}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$surahName - آية ${ayah.number}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border.all(color: primary.withValues(alpha: 0.4)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ayah.text,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontSize: 22,
                  height: 1.9,
                  fontFamily: kQuranFontFamily,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<List<SavedAyah>>(
              valueListenable: SavedStore.favorites,
              builder: (context, favorites, _) {
                final isFavorite = favorites.any(
                  (a) => a.surah == ayah.surah && a.number == ayah.number,
                );
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: primary,
                  ),
                  title: Text(isFavorite ? 'في المفضلة' : 'إضافة إلى المفضلة'),
                  onTap: () => _toggleFavorite(context, isFavorite),
                );
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.bookmark_add_outlined, color: primary),
              title: Text('علامة على الصفحة ${ayah.page}'),
              onTap: () => _addBookmark(context),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.copy_outlined, color: primary),
              title: const Text('نسخ الآية'),
              onTap: () => _copy(context),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: false,
              leading: Icon(Icons.menu_book_outlined),
              title: Text('التفسير'),
              subtitle: Text('قريبًا'),
            ),
          ],
        ),
      ),
    );
  }
}
