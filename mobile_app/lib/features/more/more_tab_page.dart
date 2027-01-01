import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/cloud/supabase_config.dart';
import '../admin/admin_mobile_page.dart';
import '../account/account_page.dart';
import 'announcements_page.dart';
import '../khatma/daily_reminder_page.dart';
import '../audio/audio_downloads_page.dart';
import '../settings/settings_page.dart';
import 'about_page.dart';

class MoreTabPage extends StatelessWidget {
  const MoreTabPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.nightCard : AppColors.dayCard;
    final textColor = isDark ? AppColors.nightText : AppColors.deepPetrol;
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;
    final accent = isDark ? AppColors.nightAccent : AppColors.darkGold;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'المزيد',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const SizedBox(height: 20),
        _Section(
          title: 'المظهر',
          subtitle: 'نهاري وليلي وتلقائي',
          icon: Icons.palette_outlined,
          initiallyExpanded: true,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: ValueListenableBuilder<ThemeMode>(
                valueListenable: themeModeNotifier,
                builder: (context, mode, _) {
                  return SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('نهاري'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('ليلي'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('تلقائي'),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (selection) {
                        themeModeNotifier.value = selection.first;
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'التلاوات',
          subtitle: 'إدارة السور المحمّلة والاستماع دون إنترنت',
          icon: Icons.headphones_outlined,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          children: [
            _MoreItem(
              title: 'التلاوات المحمّلة',
              subtitle: 'تشغيل أو حذف الملفات الصوتية المحفوظة',
              icon: Icons.download_for_offline_outlined,
              textColor: textColor,
              secondaryColor: secondaryColor,
              accent: accent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AudioDownloadsPage(),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'الورد اليومي',
          subtitle: 'متابعة الختمة وضبط موعد التذكير',
          icon: Icons.auto_stories_outlined,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          children: [
            _MoreItem(
              title: 'تذكير الورد اليومي',
              subtitle: 'تنبيه محلي في الوقت الذي تختاره',
              icon: Icons.notifications_active_outlined,
              textColor: textColor,
              secondaryColor: secondaryColor,
              accent: accent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DailyReminderPage(),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'إعلانات تَتْلُو',
          subtitle: 'آخر التنبيهات والإعلانات داخل التطبيق',
          icon: Icons.campaign_outlined,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          children: [
            _MoreItem(
              title: 'إعلانات التطبيق',
              subtitle: 'عرض الرسائل المنشورة من الإدارة',
              icon: Icons.notifications_none_outlined,
              textColor: textColor,
              secondaryColor: secondaryColor,
              accent: accent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AnnouncementsPage(),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'الحساب',
          subtitle: 'تسجيل الدخول والمزامنة',
          icon: Icons.person_outline,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          children: [
            _MoreItem(
              title: 'الحساب والدخول',
              subtitle: 'تسجيل الدخول والمزامنة قريبًا',
              icon: Icons.person_outline,
              textColor: textColor,
              secondaryColor: secondaryColor,
              accent: accent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AccountPage(),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'الإعدادات',
          subtitle: 'المظهر والقراءة وعن التطبيق',
          icon: Icons.settings_outlined,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          children: [
            _MoreItem(
              title: 'الإعدادات',
              subtitle: 'المظهر والقراءة وعن التطبيق',
              icon: Icons.settings_outlined,
              textColor: textColor,
              secondaryColor: secondaryColor,
              accent: accent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsPage(),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        _adminSection(context, cardColor, textColor, secondaryColor, accent),
        const SizedBox(height: 12),
        _Section(
          title: 'حول التطبيق',
          subtitle: 'الإصدار التجريبي 0.3.0 والإسناد والتراخيص',
          icon: Icons.info_outline,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          children: [
            _MoreItem(
              title: 'حول تَتْلُو',
              subtitle: 'الإصدار التجريبي 0.3.0 والإسناد',
              icon: Icons.info_outline,
              textColor: textColor,
              secondaryColor: secondaryColor,
              accent: accent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AboutPage(),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _adminSection(
    BuildContext context,
    Color cardColor,
    Color textColor,
    Color secondaryColor,
    Color accent,
  ) {
    if (!SupabaseConfig.isConfigured) return const SizedBox.shrink();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final user = snapshot.data?.session?.user ??
            Supabase.instance.client.auth.currentUser;
        final role = user?.appMetadata['role']?.toString();
        const allowedRoles = {
          'owner',
          'admin',
          'app_manager',
          'content_manager',
          'auditor',
        };
        if (!allowedRoles.contains(role)) return const SizedBox.shrink();
        return _Section(
          title: 'إدارة تَتْلُو',
          subtitle: 'أدوات إدارية سريعة — الدور: $role',
          icon: Icons.admin_panel_settings_outlined,
          cardColor: cardColor,
          textColor: textColor,
          secondaryColor: secondaryColor,
          accent: accent,
          children: [
            _MoreItem(
              title: 'لوحة الإدارة المصغّرة',
              subtitle: 'مهام سريعة وفق صلاحية الحساب',
              icon: Icons.dashboard_customize_outlined,
              textColor: textColor,
              secondaryColor: secondaryColor,
              accent: accent,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AdminMobilePage(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.cardColor,
    required this.textColor,
    required this.secondaryColor,
    required this.accent,
    required this.children,
    this.initiallyExpanded = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color cardColor;
  final Color textColor;
  final Color secondaryColor;
  final Color accent;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          shape: const RoundedRectangleBorder(side: BorderSide.none),
          collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          leading: Icon(icon, color: accent),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: secondaryColor),
          ),
          iconColor: accent,
          collapsedIconColor: secondaryColor,
          children: children,
        ),
      ),
    );
  }
}

class _MoreItem extends StatelessWidget {
  const _MoreItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.textColor,
    required this.secondaryColor,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color textColor;
  final Color secondaryColor;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(icon, color: accent, size: 26),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: secondaryColor),
      ),
      trailing: Icon(Icons.chevron_left, color: secondaryColor),
      onTap: onTap,
    );
  }
}
