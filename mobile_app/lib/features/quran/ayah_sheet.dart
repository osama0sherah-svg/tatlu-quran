import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/quran_repository.dart';
import '../../core/quran/tafsir_repository.dart';
import '../../core/saved/saved_store.dart';
import '../../core/theme/quran_text_style.dart';

/// يفتح نافذة سفلية لآية واحدة: المفضلة، الملاحظات، العلامة المرجعية، النسخ، والتفسير (قريبًا).
/// [displayText] نص الآية كما يُعرض (مثلًا بعد إزالة البسملة من أول آية السورة).
/// إن لم يُمرَّر، يُستخدم نص الآية الأصلي.
Future<void> showAyahSheet(
  BuildContext context,
  Ayah ayah,
  String surahName, {
  String? displayText,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return _AyahSheet(
        ayah: ayah,
        surahName: surahName,
        text: displayText ?? ayah.text,
      );
    },
  );
}

class _AyahSheet extends StatelessWidget {
  const _AyahSheet({
    required this.ayah,
    required this.surahName,
    required this.text,
  });

  final Ayah ayah;
  final String surahName;
  final String text;

  String get _copyText =>
      '$text ﴿${ayah.number}﴾\n$surahName - صفحة ${ayah.page}';

  void _showTafsir(BuildContext context) {
    final future = TafsirRepository.forAyah(ayah.surah, ayah.number);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'تفسير $surahName - الآية ${ayah.number}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                FutureBuilder<String?>(
                  future: future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return const Text(
                        'تعذر تحميل التفسير. تحقق من سلامة ملفات التطبيق.',
                        textAlign: TextAlign.center,
                      );
                    }
                    final tafsir = snapshot.data;
                    if (tafsir == null || tafsir.isEmpty) {
                      return const Text(
                        'لا تتوفر بيانات تفسير لهذه الآية حاليًا.',
                        textAlign: TextAlign.center,
                      );
                    }
                    return Text(
                      tafsir,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.justify,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.9),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  TafsirRepository.attribution,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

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
      text: text,
    );
    SavedStore.toggleFavorite(saved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite
              ? 'تمت إزالة الآية من المفضلة'
              : 'تمت إضافة الآية إلى المفضلة',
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

  Future<void> _addNote(BuildContext context) async {
    final draft = await showDialog<_NoteDraft>(
      context: context,
      builder: (_) => _NoteEditorDialog(
        heading: '$surahName - آية ${ayah.number}',
      ),
    );
    if (draft == null || !context.mounted) return;
    SavedStore.addAyahNote(
      surah: ayah.surah,
      number: ayah.number,
      title: draft.title,
      body: draft.body,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تمت إضافة الملاحظة')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return SafeArea(
      child: SingleChildScrollView(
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
                text,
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
            ValueListenableBuilder<List<AyahNote>>(
              valueListenable: SavedStore.notes,
              builder: (context, allNotes, _) {
                final mine = allNotes
                    .where(
                        (n) => n.surah == ayah.surah && n.number == ayah.number)
                    .toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.edit_note, color: primary),
                      title: const Text('إضافة ملاحظة'),
                      subtitle: Text(
                        mine.isEmpty
                            ? 'لا توجد ملاحظات على هذه الآية'
                            : 'عدد ملاحظاتك على هذه الآية: ${mine.length}',
                      ),
                      onTap: () => _addNote(context),
                    ),
                    for (final note in mine)
                      _NoteTile(note: note, primary: primary),
                  ],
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
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.menu_book_outlined, color: primary),
              title: const Text('التفسير الميسّر'),
              subtitle: const Text('عرض تفسير هذه الآية'),
              onTap: () => _showTafsir(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// عرض ملاحظة واحدة مرتبطة بالآية مع زر حذف.
class _NoteTile extends StatelessWidget {
  const _NoteTile({required this.note, required this.primary});

  final AyahNote note;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        border: Border.all(color: primary.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (note.title.isNotEmpty)
                  Text(
                    note.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: primary,
                    ),
                  ),
                Text(
                  note.body,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(height: 1.6),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'حذف الملاحظة',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => SavedStore.removeNote(note.id),
          ),
        ],
      ),
    );
  }
}

class _NoteDraft {
  const _NoteDraft({required this.title, required this.body});

  final String title;
  final String body;
}

/// نافذة كتابة الملاحظة. تملك المتحكمات بنفسها، فتُتلف مع إغلاق النافذة.
class _NoteEditorDialog extends StatefulWidget {
  const _NoteEditorDialog({required this.heading});

  final String heading;

  @override
  State<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends State<_NoteEditorDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _save() {
    final body = _bodyController.text.trim();
    if (body.isEmpty) {
      setState(() => _error = 'اكتب نص الملاحظة');
      return;
    }
    Navigator.of(context).pop(
      _NoteDraft(title: _titleController.text.trim(), body: body),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.heading),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'عنوان (اختياري)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bodyController,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: 'نص الملاحظة',
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
