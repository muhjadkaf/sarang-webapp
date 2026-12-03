import 'package:flutter/material.dart';

import '../app.dart';
import '../format.dart';
import 'activities_screen.dart';
import 'beranda_screen.dart';
import 'cashier_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = <Widget>[
    BerandaScreen(),
    MapScreen(),
    ActivitiesScreen(),
    CashierScreen(),
    SettingsScreen(),
  ];

  static const _destinations = <({IconData icon, IconData selected, String label})>[
    (icon: Icons.home_outlined, selected: Icons.home, label: 'Beranda'),
    (icon: Icons.map_outlined, selected: Icons.map, label: 'Peta'),
    (icon: Icons.view_kanban_outlined, selected: Icons.view_kanban, label: 'Aktivitas'),
    (icon: Icons.point_of_sale_outlined, selected: Icons.point_of_sale, label: 'Kasir'),
    (icon: Icons.person_outline, selected: Icons.person, label: 'Akun'),
  ];

  Future<void> _sync() async {
    final state = AppScope.of(context);
    final report = await state.syncNow();
    if (!mounted || report == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(report.message)));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final snapshot = state.snapshot;
    final user = state.user;
    final pending = snapshot?.pending ?? 0;
    final connected = snapshot?.settings.connected ?? false;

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
                const Text('Sarang Semut'),
                Text(
                  [
                    if (user != null) user.displayName,
                    if (user != null) roleLabel(user.role),
                    if (snapshot != null)
                      snapshot.settings.connected ? 'Odoo hidup' : 'Mode luring',
                  ].join(' · '),
                  style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            actions: [
              if (pending > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Center(
                    child: Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        Icons.cloud_upload_outlined,
                        size: 15,
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                      label: Text('$pending'),
                    ),
                  ),
                ),
              IconButton(
                tooltip: connected ? 'Sinkronkan ke Odoo' : 'Coba hubungi Odoo',
                onPressed: state.syncing ? null : _sync,
                icon: state.syncing
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(connected ? Icons.sync : Icons.sync_problem),
              ),
              const SizedBox(width: 4),
            ],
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
