import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class MushafPage extends StatefulWidget {
  const MushafPage({super.key});

  static const int totalPages = 604;

  @override
  State<MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<MushafPage> {
  final PageController _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _showJumpDialog() async {
    final input = TextEditingController();

    final result = await showDialog<int>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('الانتقال إلى صفحة'),
          content: TextField(
            controller: input,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(hintText: '1 - 604'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, int.tryParse(input.text.trim())),
              child: const Text('انتقال'),
            ),
          ],
        );
      },
    );

    if (result == null) return;

    final page = result < 1
        ? 1
        : (result > MushafPage.totalPages ? MushafPage.totalPages : result);
    _controller.jumpToPage(page - 1);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'المصحف',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'انتقال إلى صفحة',
            icon: const Icon(Icons.format_list_numbered_rtl),
            onPressed: _showJumpDialog,
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: MushafPage.totalPages,
        itemBuilder: (context, index) => _buildPage(index + 1, isDark),
      ),
    );
  }

  Widget _buildPage(int pageNumber, bool isDark) {
    final pageColor =
        isDark ? AppColors.nightCard : const Color(0xFFFCF8EF);
    final textColor =
        isDark ? AppColors.nightText : const Color(0xFF191F1D);
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;
    final lineColor =
        isDark ? const Color(0xFF2A4A50) : const Color(0xFFD8D3C4);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: pageColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold, width: 1.5),
        ),
        child: Column(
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
                  '$pageNumber / ${MushafPage.totalPages}',
                  style: TextStyle(fontSize: 12, color: secondaryColor),
                ),
              ],
            ),
            const Divider(color: AppColors.gold),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(15, (i) {
                  final isLastLine = i == 14;
                  return FractionallySizedBox(
                    widthFactor: isLastLine ? 0.5 : 1,
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: lineColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'هنا تظهر آيات الصفحة بالرسم العثماني بعد استيراد المصدر الموثوق',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: secondaryColor),
            ),
          ],
        ),
      ),
    );
  }
}
