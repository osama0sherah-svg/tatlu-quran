import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/theme/app_theme.dart';

class MushafPage extends StatefulWidget {
  const MushafPage({super.key});

  static const int totalPages = 604;
  static const String imageBaseUrl =
      'https://files.quran.app/hafs/madani_1421';

  static String pageImageUrl(int pageNumber) {
    final padded = pageNumber.clamp(1, totalPages).toString().padLeft(3, '0');
    return '$imageBaseUrl/page$padded.png';
  }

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
    final pageColor = isDark ? AppColors.nightCard : const Color(0xFFFCF8EF);
    final textColor = isDark ? AppColors.nightText : const Color(0xFF191F1D);
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;
    final pageUrl = MushafPage.pageImageUrl(pageNumber);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: pageColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.gold, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: CachedNetworkImage(
            imageUrl: pageUrl,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
            placeholder: (context, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(
                    'تحميل صفحة $pageNumber',
                    style: TextStyle(color: textColor),
                  ),
                ],
              ),
            ),
            errorWidget: (context, _, __) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off, color: secondaryColor),
                    const SizedBox(height: 12),
                    Text(
                      'تعذر تحميل صفحة $pageNumber',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: textColor),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'تحقق من اتصال الإنترنت',
                      style: TextStyle(color: secondaryColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
