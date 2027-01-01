import 'package:flutter/material.dart';

import '../../../core/theme/app_surface.dart';
import '../domain/app_destination.dart';

/// Compact destination list for the desktop side menu (above Perfil content).
class AppSidebarPrimaryNav extends StatelessWidget {
  const AppSidebarPrimaryNav({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final AppDestination selected;
  final ValueChanged<AppDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Container(
        decoration: AppSurface.cardDecoration(context),
        child: Column(
          children: [
            _NavTile(
              icon: Icons.home_outlined,
              selectedIcon: Icons.home,
              label: 'Inicio',
              selected: selected == AppDestination.home,
              onTap: () => onSelected(AppDestination.home),
            ),
            Divider(height: 1, color: AppSurface.divider(context)),
            _NavTile(
              icon: Icons.calendar_view_week_outlined,
              selectedIcon: Icons.calendar_view_week,
              label: 'Horario',
              selected: selected == AppDestination.horario,
              onTap: () => onSelected(AppDestination.horario),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final color = selected ? accent : AppSurface.title(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(selected ? selectedIcon : icon, size: 22, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
              ),
            ),
            if (selected)
              Icon(Icons.check, size: 18, color: accent),
          ],
        ),
      ),
    );
  }
}

/// Mobile bottom destinations.
List<NavigationDestination> appMobileDestinations() {
  return const [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Inicio',
    ),
    NavigationDestination(
      icon: Icon(Icons.calendar_view_week_outlined),
      selectedIcon: Icon(Icons.calendar_view_week),
      label: 'Horario',
    ),
  ];
}

AppDestination appDestinationFromIndex(int index) {
  if (index == 1) return AppDestination.horario;
  return AppDestination.home;
}

int appDestinationIndex(AppDestination destination) {
  return switch (destination) {
    AppDestination.home => 0,
    AppDestination.horario => 1,
  };
}
