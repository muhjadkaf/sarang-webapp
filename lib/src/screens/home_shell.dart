import 'package:flutter/material.dart';

import '../app.dart';
import 'events_screen.dart';
import 'missions_screen.dart';
import 'resources_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = <Widget>[
    MissionsScreen(),
    ResourcesScreen(),
    EventsScreen(),
    SettingsScreen(),
  ];

  static const _destinations = <({IconData icon, IconData selected, String label})>[
    (icon: Icons.assignment_outlined, selected: Icons.assignment, label: 'Misi'),
    (icon: Icons.inventory_2_outlined, selected: Icons.inventory_2, label: 'Sumber daya'),
    (icon: Icons.bolt_outlined, selected: Icons.bolt, label: 'Event'),
    (icon: Icons.person_outline, selected: Icons.person, label: 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    final colony = session?.colony;
    final title = colony?.name?.isNotEmpty == true ? colony!.name! : 'Sarang Semut';

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final body = IndexedStack(index: _index, children: _pages);
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                if (colony != null)
                  Text(
                    'Koloni ${colony.code}',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          body: wide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: (value) => setState(() => _index = value),
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (final destination in _destinations)
                          NavigationRailDestination(
                            icon: Icon(destination.icon),
                            selectedIcon: Icon(destination.selected),
                            label: Text(destination.label),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: body),
                  ],
                )
              : body,
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: (value) => setState(() => _index = value),
                  destinations: [
                    for (final destination in _destinations)
                      NavigationDestination(
                        icon: Icon(destination.icon),
                        selectedIcon: Icon(destination.selected),
                        label: destination.label,
                      ),
                  ],
                ),
        );
      },
    );
  }
}
