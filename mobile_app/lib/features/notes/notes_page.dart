import 'package:flutter/material.dart';

import '../../core/quran/quran_repository.dart';
import '../../core/saved/saved_store.dart';
import '../quran/mushaf_page.dart';

class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  Future<void> _openEditor(BuildContext context, [AyahNote? existing]) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditPage(existing: existing),
      ),
    );
  }

  Future<void> _openLinkedAyah(BuildContext context, AyahNote note) async {
    final surah = note.surah;
    final number = note.number;
    if (surah == null || number == null) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final repository = QuranRepository();
      await repository.loadAyahs();
      final ayah = repository.ayahByReference(surah, number);
      if (!context.mounted) return;
      if (ayah == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('تعذر العثور على الآية المرتبطة بالملاحظة.')),
        );
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MushafPage(
            initialPage: ayah.page,
            highlightSurah: ayah.surah,
            highlightAyah: ayah.number,
            rememberReadingPosition: false,
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('تعذر فتح موضع الآية. حاول مجددًا.')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, AyahNote note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          content: const Text('هل تريد حذف هذه الملاحظة؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('حذف'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      SavedStore.removeNote(note.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الملاحظات ودفتر التدبر'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('ملاحظة جديدة'),
      ),
      body: ValueListenableBuilder<List<AyahNote>>(
        valueListenable: SavedStore.notes,
        builder: (context, notes, _) {
          if (notes.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'لا توجد ملاحظات بعد.\nاضغط "ملاحظة جديدة" لتبدأ.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final note = notes[index];
              return Card(
                child: ListTile(
                  title: Text(
                    note.title.isEmpty ? 'بدون عنوان' : note.title,
                  ),
                  subtitle: Text(
                    [
                      if (note.isLinkedToAyah)
                        'مرتبطة بالقرآن: سورة ${note.surah} - آية ${note.number}',
                      note.body,
                    ].join(' • '),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => _openEditor(context, note),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (note.isLinkedToAyah)
                        IconButton(
                          tooltip: 'فتح موضع الآية في المصحف',
                          icon: const Icon(Icons.menu_book_outlined),
                          onPressed: () => _openLinkedAyah(context, note),
                        ),
                      IconButton(
                        tooltip: 'تعديل الملاحظة',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _openEditor(context, note),
                      ),
                      IconButton(
                        tooltip: 'حذف الملاحظة',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _confirmDelete(context, note),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class NoteEditPage extends StatefulWidget {
  const NoteEditPage({super.key, this.existing});

  final AyahNote? existing;

  @override
  State<NoteEditPage> createState() => _NoteEditPageState();
}

class _NoteEditPageState extends State<NoteEditPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.existing?.title ?? '');
    _bodyController = TextEditingController(text: widget.existing?.body ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _save() {
    final body = _bodyController.text.trim();
    if (body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب نص الملاحظة أولًا')),
      );
      return;
    }

    final existing = widget.existing;
    if (existing == null) {
      SavedStore.addNote(title: _titleController.text, body: body);
    } else {
      SavedStore.updateNote(
        existing.id,
        title: _titleController.text,
        body: body,
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? 'ملاحظة جديدة' : 'تعديل الملاحظة'),
        actions: [
          IconButton(
            tooltip: 'حفظ',
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'العنوان (اختياري، مثل: البقرة 255)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _bodyController,
            minLines: 8,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(
              labelText: 'نص الملاحظة',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _save,
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}
