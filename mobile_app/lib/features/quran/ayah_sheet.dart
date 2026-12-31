import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';

import '../../core/audio/reciter_catalog.dart';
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

class _AyahSheet extends StatefulWidget {
  const _AyahSheet({
    required this.ayah,
    required this.surahName,
    required this.text,
  });

  final Ayah ayah;
  final String surahName;
  final String text;

  @override
  State<_AyahSheet> createState() => _AyahSheetState();
}

class _AyahSheetState extends State<_AyahSheet> {
  bool _showingTafsir = false;
  late Future<String?> _tafsirFuture;

  Ayah get ayah => widget.ayah;
  String get surahName => widget.surahName;
  String get text => widget.text;

  String get _copyText =>
      '$text ﴿${ayah.number}﴾\n$surahName - صفحة ${ayah.page}';

  void _showTafsir() {
    setState(() {
      _tafsirFuture = TafsirRepository.forAyah(ayah.surah, ayah.number);
      _showingTafsir = true;
    });
  }

  Widget _buildTafsir(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'العودة إلى خيارات الآية',
                  onPressed: () => setState(() => _showingTafsir = false),
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(
                  child: Text(
                    'تفسير $surahName - الآية ${ayah.number}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                text,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, height: 1.8, fontFamily: kQuranFontFamily),
              ),
            ),
            const SizedBox(height: 12),
            _AyahPlaybackTile(ayah: ayah, surahName: surahName),
            const Divider(),
            FutureBuilder<String?>(
              future: _tafsirFuture,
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
    if (_showingTafsir) return _buildTafsir(context);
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
            _AyahPlaybackTile(ayah: ayah, surahName: surahName),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.menu_book_outlined, color: primary),
              title: const Text('التفسير الميسّر'),
              subtitle: const Text('عرض تفسير هذه الآية'),
              onTap: _showTafsir,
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


/// تشغيل الآية المحددة من ملف السورة، اعتمادًا على توقيت الآيات المنشور
/// في واجهة MP3Quran. يتوقف التشغيل تلقائيًا عند نهاية الآية.
class _AyahPlaybackTile extends StatefulWidget {
  const _AyahPlaybackTile({required this.ayah, required this.surahName});

  final Ayah ayah;
  final String surahName;

  @override
  State<_AyahPlaybackTile> createState() => _AyahPlaybackTileState();
}

class _AyahPlaybackTileState extends State<_AyahPlaybackTile> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<Duration>? _positionSubscription;
  bool _loading = false;
  bool _playing = false;
  String? _error;
  int? _startMs;
  int? _endMs;
  bool _repeatEnabled = false;
  bool _handlingEnd = false;
  bool _disposed = false;
  String? _rangeLabel;

  @override
  void initState() {
    super.initState();
    _positionSubscription = _player.positionStream.listen((position) {
      if (_disposed || !mounted) return;
      final end = _endMs;
      if (end != null &&
          position.inMilliseconds >= end &&
          _player.playing &&
          !_handlingEnd) {
        if (_repeatEnabled && _startMs != null) {
          _handlingEnd = true;
          unawaited(
            _player
                .pause()
                .then((_) => _player.seek(Duration(milliseconds: _startMs!)))
                .then((_) => _player.play())
                .whenComplete(() {
                  _handlingEnd = false;
                }),
          );
        } else {
          _player.pause();
          if (mounted) setState(() => _playing = false);
        }
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _positionSubscription?.cancel();
    unawaited(_player.dispose());
    super.dispose();
  }

  void _playWithoutWaiting() {
    if (!mounted || _disposed) return;
    setState(() => _playing = true);
    unawaited(_player.play().catchError((Object error) {
      if (!mounted) return;
      setState(() {
        _playing = false;
        _error = 'تعذّر تشغيل التلاوة. تحقق من اتصال الإنترنت وحاول مجددًا.';
      });
    }));
  }

  Future<void> _togglePlayback() async {
    if (!mounted || _disposed) return;
    try {
      if (_player.playing) {
        await _player.pause();
        if (mounted && !_disposed) setState(() => _playing = false);
        return;
      }

      if (_startMs != null && _endMs != null) {
        if (_player.position.inMilliseconds >= _endMs!) {
          await _player.seek(Duration(milliseconds: _startMs!));
        }
        if (!mounted || _disposed) return;
        _playWithoutWaiting();
        return;
      }

      await _loadAndPlayAyah();
    } catch (_) {
      if (mounted && !_disposed) {
        setState(() {
          _playing = false;
          _error = 'تعذّر التحكم في التلاوة. أغلق نافذة الآية وحاول مجددًا.';
        });
      }
    }
  }

  Future<void> _chooseAyahRange() async {
    final repository = QuranRepository();
    await repository.loadAyahs();
    if (!mounted) return;
    final totalAyahs = repository.ayahsOfSurah(widget.ayah.surah).length;
    final controller = TextEditingController(
      text: widget.ayah.number.toString(),
    );
    final endAyah = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تحديد نهاية المقطع'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'رقم الآية الأخيرة',
            helperText: 'من ' + widget.ayah.number.toString() + ' إلى ' + totalAyahs.toString(),
          ),
          onSubmitted: (_) => Navigator.pop(
            dialogContext,
            int.tryParse(controller.text.trim()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              int.tryParse(controller.text.trim()),
            ),
            child: const Text('تشغيل المقطع'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (endAyah == null || !mounted) return;
    if (endAyah < widget.ayah.number || endAyah > totalAyahs) {
      setState(() => _error = 'رقم الآية الأخيرة خارج النطاق المحدد.');
      return;
    }
    await _loadAndPlayAyah(
      startAyah: widget.ayah.number,
      endAyah: endAyah,
    );
  }

  Future<void> _loadAndPlayAyah({
    int? startAyah,
    int? endAyah,
  }) async {
    if (!mounted || _disposed) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await ReciterCatalog.restoreSelected();
      if (!mounted || _disposed) return;
      final reciter = ReciterCatalog.selected.value;
      if (reciter == null) {
        throw StateError('اختر قارئًا من مكتبة القراء أولًا.');
      }
      if (!reciter.hasSurah(widget.ayah.surah)) {
        throw StateError('السورة غير متاحة للقارئ المختار.');
      }

      // رقم القارئ/المصحف في قائمة القراء ليس بالضرورة رقم القراءة
      // في خدمة توقيت الآيات؛ نطابق مصدر الصوت مع قائمة القراءات التي
      // توفر التوقيتات بدل افتراض أن آخر جزء من المعرّف هو read ID.
      final readsUri = Uri.https('mp3quran.net', '/api/v3/ayat_timing/reads');
      final readsResponse = await http
          .get(readsUri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
      if (!mounted || _disposed) return;
      if (readsResponse.statusCode != 200) {
        throw StateError('تعذر جلب قائمة القراءات التي تدعم توقيت الآيات.');
      }
      final readsDecoded = jsonDecode(utf8.decode(readsResponse.bodyBytes));
      if (readsDecoded is! List) {
        throw StateError('استجابة قائمة توقيتات القراء غير متوقعة.');
      }
      String normalizeAudioBase(String value) {
        final parsed = Uri.tryParse(value.trim());
        if (parsed == null || !parsed.hasAuthority) return value.trim();
        var normalized = '${parsed.host.toLowerCase()}${parsed.path}';
        while (normalized.endsWith('/')) {
          normalized = normalized.substring(0, normalized.length - 1);
        }
        return normalized;
      }

      final selectedBase = normalizeAudioBase(reciter.base);
      Map<String, dynamic>? matchedRead;
      for (final row in readsDecoded) {
        if (row is! Map) continue;
        final candidate = Map<String, dynamic>.from(row);
        final folder = candidate['folder_url']?.toString() ?? '';
        if (folder.isNotEmpty && normalizeAudioBase(folder) == selectedBase) {
          matchedRead = candidate;
          break;
        }
      }
      final readId = int.tryParse(matchedRead?['id']?.toString() ?? '');
      if (readId == null) {
        throw StateError('تعذر مطابقة القارئ مع خدمة توقيت الآيات.');
      }

      final uri = Uri.https(
        'mp3quran.net',
        '/api/v3/ayat_timing',
        {
          'surah': widget.ayah.surah.toString(),
          'read': readId.toString(),
        },
      );
      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
      if (!mounted || _disposed) return;
      if (response.statusCode != 200) {
        throw StateError('لا تتوفر بيانات توقيت لهذه التلاوة حاليًا.');
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        throw StateError('صيغة توقيت الآيات غير متوقعة.');
      }
      final firstAyah = startAyah ?? widget.ayah.number;
      final lastAyah = endAyah ?? widget.ayah.number;
      final timings = <int, Map<String, dynamic>>{};
      for (final row in decoded) {
        if (row is Map<String, dynamic>) {
          final number = int.tryParse(row['ayah'].toString());
          if (number != null) timings[number] = row;
        }
      }
      final firstTiming = timings[firstAyah];
      final lastTiming = timings[lastAyah];
      if (firstTiming == null || lastTiming == null) {
        throw StateError('لا تتوفر بيانات توقيت لهذا المقطع مع القارئ المختار.');
      }

      final start = int.tryParse(firstTiming['start_time'].toString());
      final end = int.tryParse(lastTiming['end_time'].toString());
      if (start == null || end == null || end <= start) {
        throw StateError('بيانات توقيت الآية غير صالحة.');
      }

      await _player.setAudioSource(
        AudioSource.uri(Uri.parse(reciter.surahUrl(widget.ayah.surah))),
      );
      if (!mounted || _disposed) return;
      await _player.seek(Duration(milliseconds: start));
      if (!mounted || _disposed) return;
      _startMs = start;
      _endMs = end;
      _rangeLabel = firstAyah == lastAyah
          ? 'الآية ' + firstAyah.toString()
          : 'الآيات ' + firstAyah.toString() + ' - ' + lastAyah.toString();
      _playWithoutWaiting();
    } catch (error) {
      if (!mounted || _disposed) return;
      final message = error is StateError
          ? error.message
          : 'تعذر تشغيل الآية. تحقق من اتصال الإنترنت وحاول مجددًا.';
      setState(() => _error = message.toString());
    } finally {
      if (mounted && !_disposed) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            _playing ? Icons.pause_circle_outline : Icons.volume_up_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: Text(_playing ? 'إيقاف تلاوة الآية' : 'استماع إلى الآية'),
          subtitle: const Text('بالقارئ المختار، وتتوقف التلاوة عند نهاية الآية'),
          trailing: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: _loading ? null : _togglePlayback,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _loading ? null : _chooseAyahRange,
            icon: const Icon(Icons.queue_music_outlined),
            label: const Text('اختيار مقطع من هذه الآية'),
          ),
        ),
        if (_rangeLabel != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'المقطع المحدد: $_rangeLabel',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _startMs == null
                ? null
                : () => setState(() => _repeatEnabled = !_repeatEnabled),
            icon: Icon(
              _repeatEnabled ? Icons.repeat_one_rounded : Icons.repeat_one_rounded,
              color: _repeatEnabled
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            label: Text(_repeatEnabled ? 'إيقاف تكرار الآية' : 'تكرار الآية'),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              _error!,
              textAlign: TextAlign.start,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
), '');
      }
      final selectedBase = normalizeAudioBase(reciter.base);
      Map<String, dynamic>? matchedRead;
      for (final row in readsDecoded) {
        if (row is! Map) continue;
        final candidate = Map<String, dynamic>.from(row);
        final folder = candidate['folder_url']?.toString() ?? '';
        if (folder.isNotEmpty && normalizeAudioBase(folder) == selectedBase) {
          matchedRead = candidate;
          break;
        }
      }
      final readId = int.tryParse(matchedRead?['id']?.toString() ?? '');
      if (readId == null) {
        throw StateError(
          'القارئ المختار لا يملك توقيتات آيات متاحة في مصدر التلاوة. اختر قارئًا آخر.',
        );
      }

      final uri = Uri.https('mp3quran.net', '/api/v3/ayat_timing', {
        'surah': widget.ayah.surah.toString(),
        'read': readId.toString(),
      });
      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
      if (!mounted || _disposed) return;
      if (response.statusCode != 200) {
        throw StateError('لا تتوفر بيانات توقيت لهذه التلاوة حاليًا.');
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        throw StateError('صيغة توقيت الآيات غير متوقعة.');
      }
      final firstAyah = startAyah ?? widget.ayah.number;
      final lastAyah = endAyah ?? widget.ayah.number;
      final timings = <int, Map<String, dynamic>>{};
      for (final row in decoded) {
        if (row is Map<String, dynamic>) {
          final number = int.tryParse(row['ayah'].toString());
          if (number != null) timings[number] = row;
        }
      }
      final firstTiming = timings[firstAyah];
      final lastTiming = timings[lastAyah];
      if (firstTiming == null || lastTiming == null) {
        throw StateError('لا تتوفر بيانات توقيت لهذا المقطع مع القارئ المختار.');
      }

      final start = int.tryParse(firstTiming['start_time'].toString());
      final end = int.tryParse(lastTiming['end_time'].toString());
      if (start == null || end == null || end <= start) {
        throw StateError('بيانات توقيت الآية غير صالحة.');
      }

      await _player.setAudioSource(
        AudioSource.uri(Uri.parse(reciter.surahUrl(widget.ayah.surah))),
      );
      if (!mounted || _disposed) return;
      await _player.seek(Duration(milliseconds: start));
      if (!mounted || _disposed) return;
      _startMs = start;
      _endMs = end;
      _rangeLabel = firstAyah == lastAyah
          ? 'الآية ' + firstAyah.toString()
          : 'الآيات ' + firstAyah.toString() + ' - ' + lastAyah.toString();
      _playWithoutWaiting();
    } catch (error) {
      if (!mounted || _disposed) return;
      final message = error is StateError
          ? error.message
          : 'تعذر تشغيل الآية. تحقق من اتصال الإنترنت وحاول مجددًا.';
      setState(() => _error = message.toString());
    } finally {
      if (mounted && !_disposed) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            _playing ? Icons.pause_circle_outline : Icons.volume_up_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: Text(_playing ? 'إيقاف تلاوة الآية' : 'استماع إلى الآية'),
          subtitle: const Text('بالقارئ المختار، وتتوقف التلاوة عند نهاية الآية'),
          trailing: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: _loading ? null : _togglePlayback,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _loading ? null : _chooseAyahRange,
            icon: const Icon(Icons.queue_music_outlined),
            label: const Text('اختيار مقطع من هذه الآية'),
          ),
        ),
        if (_rangeLabel != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'المقطع المحدد: $_rangeLabel',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _startMs == null
                ? null
                : () => setState(() => _repeatEnabled = !_repeatEnabled),
            icon: Icon(
              _repeatEnabled ? Icons.repeat_one_rounded : Icons.repeat_one_rounded,
              color: _repeatEnabled
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            label: Text(_repeatEnabled ? 'إيقاف تكرار الآية' : 'تكرار الآية'),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              _error!,
              textAlign: TextAlign.start,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
