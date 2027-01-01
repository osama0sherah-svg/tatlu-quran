import 'package:flutter/material.dart';

import '../../core/quran/last_reading_store.dart';
import '../../core/theme/app_theme.dart';
import '../adhkar/adhkar_page.dart';
import '../audio/surah_selection_page.dart';
import '../khatma/khatma_page.dart';
import '../more/more_tab_page.dart';
import '../quran/quran_reading_page.dart';
import '../quran/quran_tab_page.dart';
import '../reciters/reciters_page.dart';
import '../saved/saved_tab_page.dart';
import '../search/search_page.dart';
import '../tasbih/tasbih_page.dart';
import '../tafsir/tafsir_page.dart';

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

  static const List<String> _titles = [
    'تَتْلُو',
    'القرآن الكريم',
    'المحفوظات',
    'المزيد',
  ];

  static const List<_ServiceItem> _services = [
    _ServiceItem('المصحف', 'القراءة بالرسم العثماني', Icons.menu_book_rounded),
    _ServiceItem('التلاوات', 'الاستماع إلى القراء', Icons.headphones_rounded),
    _ServiceItem('البحث', 'ابحث في القرآن الكريم', Icons.search_rounded),
    _ServiceItem('التفسير', 'التفسير والتدبر', Icons.auto_stories_outlined),
    _ServiceItem('الأذكار', 'أذكار وأدعية', Icons.wb_twilight),
    _ServiceItem('التسبيح', 'مسبحة إلكترونية', Icons.adjust),
  ];

  void _push(Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  Future<void> _openSearch() async {
    final page = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(builder: (_) => const SearchPage()),
    );
    if (page == null || !mounted) return;
    _push(QuranReadingPage(initialPage: page));
  }

  Future<void> _openRecitations() async {
    final reciter = await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const RecitersPage()),
    );
    if (reciter == null || !mounted) return;
    _push(const SurahSelectionPage());
  }

  void _openService(String title) {
    switch (title) {
      case 'المصحف':
        setState(() => _currentTab = 1);
        return;
      case 'التلاوات':
        _openRecitations();
        return;
      case 'البحث':
        _openSearch();
        return;
      case 'التفسير':
        _push(const TafsirPage());
        return;
      case 'التسبيح':
        _push(const TasbihPage());
        return;
      case 'الأذكار':
        _push(const AdhkarPage());
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_currentTab],
          style: const TextStyle(fontWeight: FontWeight.w800),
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
      body: _buildBody(isDark),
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

  Widget _buildBody(bool isDark) {
    switch (_currentTab) {
      case 1:
        return const QuranTabPage();
      case 2:
        return const SavedTabPage();
      case 3:
        return const MoreTabPage();
      default:
        return _buildHome(isDark);
    }
  }

  Widget _buildHome(bool isDark) {
    final cardColor = isDark ? AppColors.nightCard : AppColors.dayCard;
    final textColor = isDark ? AppColors.nightText : AppColors.deepPetrol;
    final secondaryColor =
        isDark ? AppColors.nightTextSecondary : AppColors.dayTextSecondary;
    final accent = isDark ? AppColors.nightAccent : AppColors.darkGold;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'فَيَطْمَئِنُّ قَلْبُكَ',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'اجعل لك مع القرآن وردًا كل يوم',
            style: TextStyle(fontSize: 14, color: secondaryColor),
          ),
          const SizedBox(height: 18),
          _buildDailyWirdCard(cardColor, textColor, secondaryColor, accent),
          const SizedBox(height: 12),
          _buildContinueReadingCard(
            cardColor, textColor, secondaryColor, accent,
          ),
          const SizedBox(height: 24),
          Text(
            'أقسام تَتْلُو',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: _services
                .map((item) => _buildServiceCard(
                      item, cardColor, textColor, secondaryColor, accent,
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyWirdCard(
    Color cardColor,
    Color textColor,
    Color secondaryColor,
    Color accent,
  ) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _push(const KhatmaPage()),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.ivory.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: AppColors.gold,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'وردك اليومي',
                      style: TextStyle(
                        color: AppColors.ivory,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'تابع ختمتك وأكمل وردك اليوم',
                      style: TextStyle(
                        color: AppColors.ivory,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left, color: AppColors.gold, size: 28),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContinueReadingCard(
    Color cardColor,
    Color textColor,
    Color secondaryColor,
    Color accent,
  ) {
    final page = LastReadingStore.page;
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _push(QuranReadingPage(initialPage: page)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.bookmark_added_outlined, color: accent, size: 27),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'متابعة القراءة',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'آخر موضع قراءة محفوظ: صفحة $page',
                      style: TextStyle(color: secondaryColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: secondaryColor),
            ],
          ),
        ),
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
}
