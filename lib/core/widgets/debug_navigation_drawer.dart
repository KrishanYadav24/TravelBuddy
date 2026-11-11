import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Navigation drawer shared by the travel planning screens.
class DebugNavigationDrawer extends StatelessWidget {
  const DebugNavigationDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final currentRoute = GoRouterState.of(context).uri.path;

    final routes = [
      {'name': 'Explore', 'path': '/explore', 'icon': Icons.explore},
      {
        'name': 'Browse by state',
        'path': '/browse-by-state',
        'icon': Icons.place,
      },
      {
        'name': 'Activity filters',
        'path': '/activity-selector',
        'icon': Icons.hiking,
      },
      {'name': 'Map', 'path': '/map', 'icon': Icons.map},
      {
        'name': 'Saved destinations',
        'path': '/wishlist',
        'icon': Icons.bookmark,
      },
      {'name': 'Trips', 'path': '/itinerary', 'icon': Icons.event_note},
      {'name': 'Offline map demo', 'path': '/offline', 'icon': Icons.wifi_off},
      {'name': 'Community', 'path': '/community', 'icon': Icons.groups},
      {'name': 'Profile', 'path': '/profile', 'icon': Icons.person},
      {
        'name': 'Emergency SOS',
        'path': '/emergency',
        'icon': Icons.warning_amber,
      },
    ];

    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20.0),
              color: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TravelBuddy',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: routes.map((r) {
                  final path = r['path'] as String;
                  final isSelected = currentRoute == path;

                  return ListTile(
                    leading: Icon(
                      r['icon'] as IconData,
                      color: isSelected
                          ? AppColors.accent
                          : AppColors.textSecondary,
                    ),
                    title: Text(
                      r['name'] as String,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                    selected: isSelected,
                    selectedTileColor: AppColors.primaryLight.withValues(
                      alpha: 0.12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.buttonRadius,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context); // close drawer
                      if (!isSelected) {
                        context.go(path);
                      }
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
