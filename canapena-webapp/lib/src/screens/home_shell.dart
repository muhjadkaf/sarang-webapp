import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app.dart';
import '../format.dart';
import 'beranda_screen.dart';
import 'panduan_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';
import 'audit_screen.dart';
import 'sync_conflicts_screen.dart';
import 'canapena_programs_screen.dart';
import 'canapena_donation_screen.dart';
import 'canapena_profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  bool _onboardingChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowWelcome());
  }

  Future<void> _maybeShowWelcome() async {
    if (_onboardingChecked || !mounted) return;
    _onboardingChecked = true;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('sarang.onboarding.seen') == true) return;
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Selamat datang di Sarang Semut'),
        content: const Text(
          'Ini adalah panduan singkat. Ketuk ikon bantuan (tanda tanya) di kanan atas '
          'kapan saja untuk melihat daftar menu, peran akses, dan cara sinkronisasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Nanti'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PanduanScreen()),
              );
            },
            child: const Text('Lihat panduan'),
          ),
        ],
      ),
    );
    await prefs.setBool('sarang.onboarding.seen', true);
  }

  static const _pages = <Widget>[
    BerandaScreen(),
    CanapenaProgramsScreen(),
    CanapenaDonationScreen(),
    MapScreen(),
    CanapenaProfileScreen(),
  ];

  static const _destinations = <({IconData icon, IconData selected, String label})>[
    (icon: Icons.home_outlined, selected: Icons.home, label: 'Beranda'),
    (icon: Icons.article_outlined, selected: Icons.article, label: 'Program'),
    (icon: Icons.volunteer_activism_outlined, selected: Icons.volunteer_activism, label: 'Sedekah'),
    (icon: Icons.map_outlined, selected: Icons.map, label: 'Peta'),
    (icon: Icons.person_outline, selected: Icons.person, label: 'Profil'),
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
                const Text('Canapena'),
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
              IconButton(
                tooltip: 'Konflik sinkronisasi',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const SyncConflictsScreen()),
                ),
                icon: const Icon(Icons.warning_amber_outlined),
              ),
              IconButton(
                tooltip: 'Riwayat audit',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AuditScreen()),
                ),
                icon: const Icon(Icons.history),
              ),
              IconButton(
                tooltip: 'Panduan & bantuan',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PanduanScreen()),
                ),
                icon: const Icon(Icons.help_outline),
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
