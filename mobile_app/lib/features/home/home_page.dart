import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../quran/quran_tab_page.dart';
import '../quran/mushaf_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _ServiceItem {
  final String title;
  final String subtitle;
  final IconData icon;

  const _ServiceItem(this.title, this.subtitle, this.icon);
}

class _HomePageState extends State<HomePage> {
  int _currentTab = 0;

  static const List<_ServiceItem> _services = [
    _ServiceItem('المصحف', 'القراءة بالرسم العثماني', Icons.menu_book_rounded),
    _ServiceItem('التلاوات', 'الاستماع والتنزيل', Icons.headphones_rounded),
    _ServiceItem('البحث', 'ابحث في القرآن', Icons.search_rounded),
    _ServiceItem('التفسير', 'التفسير والتدبر', Icons.auto_stories_outlined),
    _ServiceItem('الأذكار', 'أذكار وأدعية', Icons.wb_twilight),
    _ServiceItem('التسبيح', 'مسبحة إلكترونية', Icons.adjust),
  ];

  void _openService(String name) {
    if (name == 'المصحف') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const QuranTabPage()),
      );
      return;
    }
    _showComingSoon(name);
  }

  void _showComingSoon(String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name: قريبًا في المرحلة القادمة')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'تَتْلُو',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () {
              themeModeNotifier.value =
                  isDark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
        ],
      ),
      body: _currentTab == 0
          ? _buildHome(isDark)
          : _currentTab == 1
              ? const QuranTabPage()
              : _buildComingSoon(isDark),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (index) {
          setState(() => _currentTab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'القرآن',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'المحفوظات',
          ),
          NavigationDestination(
            icon: Icon(Icons.more_horiz),
            selectedIcon: Icon(Icons.more_horiz),
            label: 'المزيد',
          ),
        ],
      ),
    );
  }

  Widget _buildHome(bool isDark) {
    final cardColor = isDark ? AppColors.nightCard : AppColors.dayCard;
    final textColor = isDark ? AppColors.nightText : AppColors.deepPetrol;
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;
    final accent = isDark ? AppColors.nightAccent : AppColors.darkGold;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'فَيَطْمَئِنُّ قَلْبُكَ',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'اختر ما تريد أن تبدأ به',
            style: TextStyle(fontSize: 14, color: secondaryColor),
          ),
          const SizedBox(height: 20),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: _services
                .map((item) => _buildServiceCard(
                      item,
                      cardColor,
                      textColor,
                      secondaryColor,
                      accent,
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          _buildKhatmaCard(cardColor, textColor, secondaryColor, accent),
        ],
      ),
    );
  }

  Widget _buildServiceCard(
    _ServiceItem item,
    Color cardColor,
    Color textColor,
    Color secondaryColor,
    Color accent,
  ) {
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openService(item.title),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, color: accent, size: 28),
              const Spacer(),
              Text(
                item.title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.subtitle,
                style: TextStyle(fontSize: 12, color: secondaryColor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKhatmaCard(
    Color cardColor,
    Color textColor,
    Color secondaryColor,
    Color accent,
  ) {
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showComingSoon('الختمة'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.event_note_outlined, color: accent, size: 30),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الختمة ومتابعة الإنجاز',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'تنظيم وردك اليومي قريبًا',
                      style: TextStyle(fontSize: 12, color: secondaryColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComingSoon(bool isDark) {
    final textColor = isDark ? AppColors.nightText : AppColors.deepPetrol;
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.construction_rounded, size: 56, color: secondaryColor),
          const SizedBox(height: 16),
          Text(
            'قريبًا',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'هذا القسم قيد التطوير',
            style: TextStyle(fontSize: 14, color: secondaryColor),
          ),
        ],
      ),
    );
  }
}
