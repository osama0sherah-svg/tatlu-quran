import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class QuranReadingPage extends StatefulWidget {
  const QuranReadingPage({super.key});

  static const int totalPages = 604;

  @override
  State<QuranReadingPage> createState() => _QuranReadingPageState();
}

class _QuranReadingPageState extends State<QuranReadingPage> {
  static const double _minFont = 16;
  static const double _maxFont = 34;
  static const double _step = 2;

  double _fontSize = 22;

  void _changeFont(double delta) {
    setState(() {
      _fontSize = (_fontSize + delta).clamp(_minFont, _maxFont).toDouble();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pageColor = isDark ? AppColors.nightCard : const Color(0xFFFCF8EF);
    final textColor = isDark ? AppColors.nightText : const Color(0xFF191F1D);
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;
    final placeholderColor =
        isDark ? const Color(0xFF2A4A50) : const Color(0xFFD8D3C4);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'القراءة النصية',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease),
            onPressed:
                _fontSize <= _minFont ? null : () => _changeFont(-_step),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase),
            onPressed:
                _fontSize >= _maxFont ? null : () => _changeFont(_step),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        itemCount: QuranReadingPage.totalPages,
        itemBuilder: (context, index) {
          final pageNumber = index + 1;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: pageColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.gold, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'صفحة $pageNumber',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$pageNumber / ${QuranReadingPage.totalPages}',
                      style: TextStyle(fontSize: 12, color: secondaryColor),
                    ),
                  ],
                ),
                const Divider(color: AppColors.gold),
                const SizedBox(height: 8),
                ...List.generate(4, (line) {
                  final isShortLine = line == 3;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FractionallySizedBox(
                      widthFactor: isShortLine ? 0.6 : 1,
                      child: Container(
                        height: _fontSize * 0.9,
                        decoration: BoxDecoration(
                          color: placeholderColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 4),
                Text(
                  'موضع آيات الصفحة $pageNumber بالرسم العثماني بعد استيراد المصدر الموثوق',
                  style: TextStyle(fontSize: 11, color: secondaryColor),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
