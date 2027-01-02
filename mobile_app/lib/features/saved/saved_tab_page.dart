import 'package:flutter/material.dart';

import '../../core/saved/saved_store.dart';
import '../notes/notes_page.dart';
import '../quran/mushaf_page.dart';

class SavedTabPage extends StatefulWidget {
  const SavedTabPage({super.key});

  @override
  State<SavedTabPage> createState() => _SavedTabPageState();
}

class _SavedTabPageState extends State<SavedTabPage> {
  static const int _totalPages = 604;

  final TextEditingController _pageController = TextEditingController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  int? _parsePage(String input) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    final buffer = StringBuffer();
    for (final ch in input.trim().split('')) {
      final index = arabicDigits.indexOf(ch);
      buffer.write(index >= 0 ? index.toString() : ch);
    }
    final value = int.tryParse(buffer.toString());
    if (value == null || value < 1 || value > _totalPages) return null;
    return value;
  }

  Future<void> _addBookmark() async {
    _pageController.clear();
    final page = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('إضافة علامة'),
          content: TextField(
            controller: _pageController,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'رقم الصفحة من 1 إلى 604',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final value = _parsePage(_pageController.text);
                if (value == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('اكتب رقم صفحة صحيحًا بين 1 و 604'),
                    ),
                  );
                  return;
                }
                Navigator.of(dialogContext).pop(value);
              },
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );

    if (page == null || !mounted) return;
    SavedStore.addBookmark(page);
  }

  Widget _emptyNote(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('المفضلة', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        ValueListenableBuilder<List<SavedAyah>>(
          valueListenable: SavedStore.favorites,
          builder: (context, favorites, _) {
            if (favorites.isEmpty) {
              return _emptyNote(context, 'لا توجد آيات في المفضلة بعد.');
            }
            return Column(
              children: favorites.map((a) {
                return Card(
                  child: ListTile(
                    title: Text('${a.surahName} - آية ${a.number}'),
                    subtitle: Text(
                      a.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                    ),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MushafPage(initialPage: a.page, highlightSurah: a.surah, highlightAyah: a.number, rememberReadingPosition: false))),
                    trailing: IconButton(
                      tooltip: 'حذف من المفضلة',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () =>
                          SavedStore.removeFavorite(a.surah, a.number),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                'العلامات المرجعية',
                style: theme.textTheme.titleLarge,
              ),
            ),
            FilledButton.icon(
              onPressed: _addBookmark,
              icon: const Icon(Icons.add),
              label: const Text('إضافة'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<List<int>>(
          valueListenable: SavedStore.bookmarks,
          builder: (context, bookmarks, _) {
            if (bookmarks.isEmpty) {
              return _emptyNote(context, 'لا توجد علامات مرجعية بعد.');
            }
            return Column(
              children: bookmarks.map((page) {
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.bookmark_rounded),
                    title: Text('صفحة $page'),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MushafPage(initialPage: page, rememberReadingPosition: false))),
                    trailing: IconButton(
                      tooltip: 'حذف العلامة',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => SavedStore.removeBookmark(page),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 24),
        Text(
          'الملاحظات ودفتر التدبر',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<List<AyahNote>>(
          valueListenable: SavedStore.notes,
          builder: (context, notes, _) {
            return Card(
              child: ListTile(
                leading: const Icon(Icons.edit_note_rounded),
                title: const Text('فتح الدفتر'),
                subtitle: Text(
                  notes.isEmpty
                      ? 'لا توجد ملاحظات بعد'
                      : 'عدد الملاحظات: ${notes.length}',
                ),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NotesPage(),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
