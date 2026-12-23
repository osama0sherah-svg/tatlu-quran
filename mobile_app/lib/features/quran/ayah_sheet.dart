import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/quran_repository.dart';
import '../audio/surah_player_page.dart';

Future<void> showAyahSheet(
  BuildContext context,
  Ayah ayah,
  String surahName,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return _AyahSheetBody(
        ayah: ayah,
        surahName: surahName,
        hostContext: context,
      );
    },
  );
}

class _AyahSheetBody extends StatelessWidget {
  const _AyahSheetBody({
    required this.ayah,
    required this.surahName,
    required this.hostContext,
  });

  final Ayah ayah;
  final String surahName;
  final BuildContext hostContext;

  String get _copyText =>
      '${ayah.text} ﴿${ayah.number}﴾ [سورة $surahName - ${ayah.number}]';

  Future<void> _copy(BuildContext sheetContext) async {
    await Clipboard.setData(ClipboardData(text: _copyText));
    if (!sheetContext.mounted) return;
    Navigator.of(sheetContext).pop();
    ScaffoldMessenger.of(hostContext).showSnackBar(
      const SnackBar(content: Text('تم نسخ الآية')),
    );
  }

  void _listen(BuildContext sheetContext) {
    Navigator.of(sheetContext).pop();
    Navigator.of(hostContext).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahPlayerPage(
          surah: ayah.surah,
          surahName: surahName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'سورة $surahName - آية ${ayah.number}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                ayah.text,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  height: 1.9,
                  fontSize: 22,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _copy(context),
                    icon: const Icon(Icons.copy),
                    label: const Text('نسخ'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _listen(context),
                    icon: const Icon(Icons.headphones),
                    label: const Text('الاستماع'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.menu_book),
                    label: const Text('التفسير'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.favorite_border),
                    label: const Text('المفضلة'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'التفسير والمفضلة قريبًا',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
