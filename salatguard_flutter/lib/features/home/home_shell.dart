import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../compass/compass_screen.dart';
import '../home/home_screen.dart';
import '../settings/settings_screen.dart';
import '../discover/discover_screen.dart';
import '../../services/monetization_manager.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({Key? key}) : super(key: key);

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _currentIndex = 0;

  /// (#47) Lazy-build tabs — only construct visible tab to avoid
  /// compass sensor stream running when not visible
  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return const HomeScreen();
      case 1:
        return const CompassScreen();
      case 2:
        return const DiscoverScreen();
      case 3:
        return const SettingsScreen();
      default:
        return const HomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // (#43) Use theme-aware colors instead of hardcoded white
    final navBg = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final inactiveColor = isDark ? AppTheme.textSubDark : AppTheme.textSubLight;

    return Scaffold(
      body: _buildBody(),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: navBg,
          border: Border(
            top: BorderSide(
              color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
              width: 0.5,
            ),
          ),
        ),
        child: NavigationBar(
          backgroundColor: navBg,
          elevation: 0,
          indicatorColor: Colors.transparent,
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
            ref.read(monetizationManagerProvider).onNavigate(context);
          },
          destinations: [
            _navItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: 'Home',
              isActive: _currentIndex == 0,
              inactiveColor: inactiveColor,
            ),
            _navItem(
              icon: Icons.explore_outlined,
              activeIcon: Icons.explore,
              label: 'Qibla',
              isActive: _currentIndex == 1,
              inactiveColor: inactiveColor,
            ),
            _navItem(
              icon: Icons.auto_awesome_mosaic_outlined,
              activeIcon: Icons.auto_awesome_mosaic,
              label: 'Discover',
              isActive: _currentIndex == 2,
              inactiveColor: inactiveColor,
            ),
            _navItem(
              icon: Icons.settings_outlined,
              activeIcon: Icons.settings,
              label: 'Settings',
              isActive: _currentIndex == 3,
              inactiveColor: inactiveColor,
            ),
          ],
        ),
      ),
    );
  }

  NavigationDestination _navItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isActive,
    required Color inactiveColor,
  }) {
    return NavigationDestination(
      icon: Icon(icon, color: inactiveColor),
      selectedIcon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.accent,
          shape: BoxShape.circle,
        ),
        child: Icon(activeIcon, color: Colors.white, size: 20),
      ),
      label: label,
    );
  }
}
