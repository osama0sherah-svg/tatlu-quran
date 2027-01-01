import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_update/app_update_service.dart';
import '../../core/theme/app_theme.dart';
import '../home/home_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), _goToHome);
  }

  Future<void> _goToHome() async {
    if (!mounted) return;
    final update = await AppUpdateService.checkForUpdate();
    if (!mounted) return;

    if (update != null) {
      await showDialog<void>(
        context: context,
        barrierDismissible: !update.isMandatory,
        builder: (dialogContext) => PopScope(
          canPop: !update.isMandatory,
          child: AlertDialog(
            icon: const Icon(Icons.system_update_alt, color: AppColors.turquoise),
            title: Text(
              update.isMandatory ? 'يلزم تحديث تَتْلُو' : 'يتوفر تحديث جديد',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الإصدار الجديد: ${update.latestVersion}'),
                  if (update.releaseNotes.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text('أبرز التحديثات:',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(update.releaseNotes),
                  ],
                  if (update.isMandatory) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'يلزم تثبيت هذا التحديث لمتابعة استخدام التطبيق.',
                      style: TextStyle(color: AppColors.turquoise),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              if (!update.isMandatory)
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('لاحقاً'),
                ),
              FilledButton(
                onPressed: () async {
                  final opened = await launchUrl(
                    update.downloadUrl,
                    mode: LaunchMode.externalApplication,
                  );
                  if (!opened && dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('تعذر فتح رابط التحديث. تحقق من الاتصال وحاول مجدداً.'),
                      ),
                    );
                  }
                },
                child: const Text('تحديث التطبيق'),
              ),
            ],
          ),
        ),
      );
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primary, AppColors.deepPetrol],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'تَتْلُو',
                style: TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gold,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'فَيَطْمَئِنُّ قَلْبُكَ',
                style: TextStyle(
                  fontSize: 20,
                  color: AppColors.ivory,
                ),
              ),
              SizedBox(height: 40),
              CircularProgressIndicator(color: AppColors.gold),
            ],
          ),
        ),
      ),
    );
  }
}
