import 'package:flutter/material.dart';
import '../viewmodel/language_store.dart';
import 'app_colors.dart';
import 'favorites.dart';
import 'home.dart';
import 'profile.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  int _favoritesRefreshToken = 0;

  @override
  void initState() {
    super.initState();
    LanguageStore.instance.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    LanguageStore.instance.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 1) {
        _favoritesRefreshToken++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageStore.instance;

    final navItems = [
      {
        'label': lang.tr('tab_home'),
        'icon': Icons.home_outlined,
        'activeIcon': Icons.home_rounded,
      },
      {
        'label': lang.tr('tab_favorite'),
        'icon': Icons.favorite_border_rounded,
        'activeIcon': Icons.favorite_rounded,
      },
      {
        'label': lang.tr('tab_profile'),
        'icon': Icons.person_outline_rounded,
        'activeIcon': Icons.person_rounded,
      },
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                const HomePage(),
                FavoritesPage(refreshToken: _favoritesRefreshToken),
                ProfilePage(onOpenFavorites: () => _selectTab(1)),
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).padding.bottom + 10,
            child: Container(
              height: 70,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xF212121A),
                borderRadius: BorderRadius.circular(35),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.7),
                    blurRadius: 20,
                    spreadRadius: 2,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    blurRadius: 15,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(navItems.length, (index) {
                  final item = navItems[index];
                  final isSelected = _selectedIndex == index;
                  return Expanded(
                    child: InkWell(
                      onTap: () => _selectTab(index),
                      borderRadius: BorderRadius.circular(26),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeInOut,
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.22)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(26),
                          border: isSelected
                              ? Border.all(color: AppColors.primary.withValues(alpha: 0.5), width: 1)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected
                                  ? (item['activeIcon'] as IconData)
                                  : (item['icon'] as IconData),
                              color: isSelected
                                  ? (index == 1 ? AppColors.error : AppColors.primary)
                                  : AppColors.textSecondary,
                              size: isSelected ? 21 : 19,
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item['label'] as String,
                                maxLines: 1,
                                style: TextStyle(
                                  color: isSelected
                                      ? (index == 1 ? AppColors.error : AppColors.primary)
                                      : AppColors.textSecondary,
                                  fontSize: 10,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
