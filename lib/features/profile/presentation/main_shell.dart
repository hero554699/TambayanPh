import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../map/presentation/map_screen.dart';
import '../../spots/presentation/spots_list_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  static const _screens = [MapScreen(), SpotsListScreen(), ProfileScreen()];

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final night = hour >= 18 || hour < 5;
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        backgroundColor: night
            ? AppColors.nightMapBackground
            : AppColors.mapBackground,
        indicatorColor: night
            ? AppColors.nightMapSurface
            : AppColors.mapPrimaryTint,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? (night ? Colors.white : AppColors.mapPrimary)
                : night
                ? Colors.white70
                : AppColors.mapSubtext,
          ),
        ),
        destinations: [
          NavigationDestination(
            icon: Icon(
              Icons.map_outlined,
              color: night ? Colors.white70 : AppColors.mapSubtext,
            ),
            selectedIcon: const Icon(Icons.map, color: AppColors.mapPrimary),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.explore_outlined,
              color: night ? Colors.white70 : AppColors.mapSubtext,
            ),
            selectedIcon: const Icon(
              Icons.explore,
              color: AppColors.mapPrimary,
            ),
            label: 'Spots',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.person_outline,
              color: night ? Colors.white70 : AppColors.mapSubtext,
            ),
            selectedIcon: const Icon(Icons.person, color: AppColors.mapPrimary),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
