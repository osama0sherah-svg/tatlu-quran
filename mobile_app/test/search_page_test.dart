import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatlu_quran/core/quran/quran_repository.dart';
import 'package:tatlu_quran/features/search/search_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('search result opens the matching Mushaf page', (tester) async {
    // Read real bundled data outside fake async. The page receives completed
    // data loaders so this widget test exercises search and navigation without
    // starting a platform-channel asset read from the fake-async zone.
    late final List<Ayah> ayahs;
    late final String metadata;
    await tester.runAsync(() async {
      ayahs = await QuranRepository().loadAyahs();
      metadata = await rootBundle.loadString(QuranRepository.metadataAssetPath);
    });

    SearchSelection? openedSelection;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  openedSelection = await Navigator.of(context).push<SearchSelection>(
                    MaterialPageRoute<SearchSelection>(
                      builder: (_) => SearchPage(
                        ayahLoader: () async => ayahs,
                        metadataLoader: () async => metadata,
                      ),
                    ),
                  );
                },
                child: const Text('افتح البحث'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('افتح البحث'));
    await tester.pump();

    // The injected loaders resolve immediately; pump their FutureBuilder
    // continuations without waiting for autofocus/focus animations to settle.
    await tester.pump();
    await tester.pump();

    expect(find.text('البحث في القرآن'), findsOneWidget);
    expect(
      find.byType(TextField),
      findsOneWidget,
      reason: 'محتوى الشاشة بعد التحميل: ${tester.widgetList<Text>(find.byType(Text)).map((w) => w.data).join(' | ')}',
    );

    await tester.enterText(find.byType(TextField), 'الحمد لله');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final pageLabel = find.textContaining('صفحة ');
    expect(pageLabel, findsWidgets);

    final label = tester.widget<Text>(pageLabel.first).data!;
    final match = RegExp(r'صفحة (\d+)').firstMatch(label);
    expect(match, isNotNull);
    final expectedPage = int.parse(match!.group(1)!);

    await tester.tap(find.byType(ListTile).first);
    await tester.pump();

    expect(openedSelection?.page, expectedPage);
    expect(openedSelection?.surah, isNotNull);
    expect(openedSelection?.ayah, isNotNull);
  });
}
