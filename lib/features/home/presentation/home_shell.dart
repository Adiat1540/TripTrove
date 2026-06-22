import 'package:flutter/material.dart';

import '../../admin/presentation/admin_screen.dart';
import '../../auth/domain/app_user.dart';
import '../../booking/presentation/booking_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../search/presentation/search_screen.dart';
import '../../weather/presentation/weather_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.user});

  final AppUser user;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final ValueNotifier<int> _tabIndexNotifier;

  @override
  void initState() {
    super.initState();
    _tabIndexNotifier = ValueNotifier(_index);
  }

  @override
  void dispose() {
    _tabIndexNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <_TabSpec>[
      _TabSpec(
        label: widget.user.role == AppUserRole.rider ? 'Map' : 'Search',
        icon: widget.user.role == AppUserRole.rider ? Icons.map : Icons.search,
        screen: const SearchScreen(),
      ),
      if (widget.user.role != AppUserRole.rider)
        const _TabSpec(
          label: 'Booking',
          icon: Icons.event,
          screen: BookingScreen(),
        ),
    ];
    final weatherIndex = tabs.length;
    tabs.add(
      _TabSpec(
        label: 'Weather',
        icon: Icons.cloud,
        screen: WeatherScreen(
          tabIndexListenable: _tabIndexNotifier,
          tabIndex: weatherIndex,
        ),
      ),
    );
    tabs.add(
      _TabSpec(
        label: 'My profile',
        icon: Icons.person,
        screen: ProfileScreen(user: widget.user),
      ),
    );
    if (widget.user.role == AppUserRole.admin) {
      tabs.add(
        const _TabSpec(
          label: 'Admin',
          icon: Icons.admin_panel_settings,
          screen: AdminScreen(),
        ),
      );
    }

    void onSelect(int i) {
      setState(() => _index = i);
      _tabIndexNotifier.value = i;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 900;
        if (!useRail) {
          return Scaffold(
            body: IndexedStack(
              index: _index,
              children: [for (final tab in tabs) tab.screen],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: onSelect,
              destinations: [
                for (final tab in tabs)
                  NavigationDestination(icon: Icon(tab.icon), label: tab.label),
              ],
            ),
          );
        }

        final extended = constraints.maxWidth >= 1100;
        return Scaffold(
          body: Row(
            children: [
              SafeArea(
                child: NavigationRail(
                  extended: extended,
                  selectedIndex: _index,
                  onDestinationSelected: onSelect,
                  labelType: extended
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  destinations: [
                    for (final tab in tabs)
                      NavigationRailDestination(
                        icon: Icon(tab.icon),
                        label: Text(tab.label),
                      ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: [for (final tab in tabs) tab.screen],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TabSpec {
  const _TabSpec({
    required this.label,
    required this.icon,
    required this.screen,
  });

  final String label;
  final IconData icon;
  final Widget screen;
}
