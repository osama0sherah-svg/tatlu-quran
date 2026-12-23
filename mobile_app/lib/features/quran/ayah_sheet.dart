import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/quran/quran_repository.dart';
import '../audio/surah_player_page.dart';

/// يفتح نافذة سفلية فيها تفاصيل الآية وأدواتها.
Future<void> showAyahSheet(
  BuildContext context,
  Ayah ayah,
  String surahName,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$surahName - الآية ${ayah.number}',
                textAlign: TextAlign.center,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Text(
                ayah.text,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: const TextStyle(fontSize: 22, height: 1.9),
              ),
              const Divider(height: 24),
              ListTile(
                leading: const Icon(Icons.copy),
                title: const Text('نسخ الآية'),
                onTap: () {
                  final messenger = ScaffoldMessenger.of(context);
                  Clipboard.setData(
                    ClipboardData(
                      text: '${ayah.text} ﴿${ayah.number}﴾ '
                          '[$surahName - ${ayah.number}]',
                    ),
                  );
                  Navigator.pop(sheetContext);
                  messenger.showSnackBar(
                    const SnackBar(content: Text('تم نسخ الآية')),
                  );
                },
              ),
              const ListTile(
                leading: Icon(Icons.menu_book_outlined),
                title: Text('التفسير'),
                subtitle: Text('يُفعّل في مرحلة التفسير'),
                enabled: false,
              ),
              ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: const Text('الاستماع'),
                subtitle: const Text('تشغيل السورة بالقارئ المختار'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SurahPlayerPage(
                        surah: ayah.surah,
                        surahName: surahName,
                      ),
                    ),
                  );
                },
              ),
              const ListTile(
                leading: Icon(Icons.bookmark_border),
                title: Text('إضافة للمفضلة'),
                subtitle: Text('يُفعّل في مرحلة العلامات المرجعية'),
                enabled: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
    }
