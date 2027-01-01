import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatlu_quran/features/search/search_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('search result opens the matching Mushaf page', (tester) async {
    int? openedPage;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  openedPage = await Navigator.of(context).push<int>(
                    MaterialPageRoute<int>(
                      builder: (_) => const SearchPage(),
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

    // SearchPage loads the Quran index asynchronously. Do not use
    // pumpAndSettle while its indeterminate progress indicator is visible.
    for (var i = 0; i < 100 && find.byType(TextField).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('البحث في القرآن'), findsOneWidget);
    expect(
      find.byType(TextField),
      findsOneWidget,
      reason: 'محتوى الشاشة بعد التحميل: ${tester.widgetList<Text>(find.byType(Text)).map((w) => w.data).join(' | ')}',
    );

    await tester.enterText(find.byType(TextField), 'الحمد لله');
    await tester.pump();

    final pageLabel = find.textContaining('صفحة ');
    expect(pageLabel, findsWidgets);

    final label = tester.widget<Text>(pageLabel.first).data!;
    final match = RegExp(r'صفحة (\d+)').firstMatch(label);
    expect(match, isNotNull);
    final expectedPage = int.parse(match!.group(1)!);

    await tester.tap(find.byType(ListTile).first);
    await tester.pump();

    expect(openedPage, expectedPage);
  });
}
