import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app.dart';
import 'live_console_screen.dart';
import 'events_screen.dart';
import 'missions_screen.dart';
import 'products_screen.dart';
import 'qr_screen.dart';
import 'resources_screen.dart';
import 'settings_screen.dart';
import 'theaters_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  Future<void> _open(String path) async {
    final base = AppScope.of(context).client.baseUrl;
    final uri = base.isEmpty ? Uri.base.resolve(path) : Uri.parse(base).resolve(path);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static const _pages = <Widget>[
    MissionsScreen(),
    ResourcesScreen(),
    ProductsScreen(),
    EventsScreen(),
    TheatersScreen(),
    QrScreen(),
    SettingsScreen(),
  ];

  static const _destinations = <({IconData icon, IconData selected, String label})>[
    (icon: Icons.assignment_outlined, selected: Icons.assignment, label: 'Misi'),
    (icon: Icons.inventory_2_outlined, selected: Icons.inventory_2, label: 'Sumber daya'),
    (icon: Icons.shopping_bag_outlined, selected: Icons.shopping_bag, label: 'Produk'),
    (icon: Icons.bolt_outlined, selected: Icons.bolt, label: 'Event'),
    (icon: Icons.theater_comedy_outlined, selected: Icons.theater_comedy, label: 'Teater'),
    (icon: Icons.qr_code_outlined, selected: Icons.qr_code, label: 'QR'),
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
            actions: [
              PopupMenuButton<String>(
                tooltip: 'Mini Apps',
                icon: const Icon(Icons.apps_outlined),
                onSelected: (value) {
                  if (value == '/live-console-app') {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LiveConsoleScreen()),
                    );
                    return;
                  }
                  _open(value);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: '/live-console-app', child: Text('Live Console (aplikasi)')),
                  PopupMenuItem(value: '/theater/console.html', child: Text('Live Console (web)')),
                  PopupMenuItem(value: '/scent/', child: Text('Scent')),
                  PopupMenuItem(value: '/scentmod/', child: Text('ScentMod')),
                  PopupMenuItem(value: '/alkaff/', child: Text('Alkaff')),
                ],
              ),
              PopupMenuButton<String>(
                tooltip: 'Teater Live 3D',
                icon: const Icon(Icons.theater_comedy_outlined),
                onSelected: (value) => _open(value),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: '/theater/',
                    child: ListTile(
                      leading: Icon(Icons.theater_comedy_outlined),
                      title: Text('Teater Live 3D'),
                      subtitle: Text('Animasi parfum 3D + editor teater'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: '/theater/?controls=1',
                    child: ListTile(
                      leading: Icon(Icons.tune),
                      title: Text('Editor Teater'),
                      subtitle: Text('Edit adegan, objek, dan layout'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: '/theater/console.html',
                    child: ListTile(
                      leading: Icon(Icons.dashboard_outlined),
                      title: Text('Live Console'),
                      subtitle: Text('Monitor dan kendali saat live'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'Ganti tema',
                icon: Icon(
                  Theme.of(context).brightness == Brightness.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
                onPressed: () => AppScope.of(context).toggleTheme(),
              ),
            ],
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
