import 'package:flutter/material.dart';

import '../../core/quran/quran_structure.dart';

/// يفتح فهرس السور والأجزاء والأحزاب في ثلاثة تبويبات،
/// ويرجع رقم الصفحة المختارة، أو null إذا أُغلق الفهرس.
Future<int?> showQuranIndexSheet(
  BuildContext context, {
  required String Function(int surah) surahName,
  required int Function(int surah) firstPageOfSurah,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.8,
        child: DefaultTabController(
          length: 3,
          child: Column(
            children: [
              const SizedBox(height: 8),
              const TabBar(
                tabs: [
                  Tab(text: 'السور'),
                  Tab(text: 'الأجزاء'),
                  Tab(text: 'الأحزاب'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _IndexList(
                      count: 114,
                      title: (i) => surahName(i + 1),
                      pageOf: (i) => firstPageOfSurah(i + 1),
                    ),
                    _IndexList(
                      count: QuranStructure.juzTotal,
                      title: (i) => 'الجزء ${i + 1}',
                      pageOf: (i) => QuranStructure.juzStartPage(i + 1),
                    ),
                    _IndexList(
                      count: QuranStructure.hizbTotal,
                      title: (i) => 'الحزب ${i + 1}',
                      pageOf: (i) => QuranStructure.hizbStartPage(i + 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _IndexList extends StatelessWidget {
  const _IndexList({
    required this.count,
    required this.title,
    required this.pageOf,
  });

  final int count;
  final String Function(int index) title;
  final int Function(int index) pageOf;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: count,
      itemBuilder: (ctx, i) {
        final page = pageOf(i);
        return ListTile(
          leading: CircleAvatar(child: Text('${i + 1}')),
          title: Text(title(i)),
          subtitle: Text('الصفحة $page'),
          onTap: () => Navigator.pop(ctx, page),
        );
      },
    );
  }
}
