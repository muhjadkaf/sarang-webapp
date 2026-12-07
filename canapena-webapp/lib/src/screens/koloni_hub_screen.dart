import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import 'cctv_menu_screen.dart';
import 'jejaring_menu_screen.dart';
import 'koloni_menu_screen.dart';
import 'membership_menu_screen.dart';
import 'sarang_analytics_screen.dart';
import 'sarang_colony_screen.dart';
import 'sarang_donations_screen.dart';

/// Hub **Koloni**: info koloni Odoo, jejaring, membership, CCTV, kelola koloni.
class KoloniHubScreen extends StatefulWidget {
  const KoloniHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<KoloniHubScreen> createState() => _KoloniHubScreenState();
}

class _KoloniHubScreenState extends State<KoloniHubScreen>
    with SingleTickerProviderStateMixin {
  int _pendingCount = 0;
  late final TabController _tabs;

  static const _koloniMenu = MenuEntry(
    key: 'koloni',
    label: 'Koloni',
    subtitle: 'Kelola semua koloni & anggota',
    category: 'Koloni',
    icon: 'hive',
    dedicated: '',
    roles: ['admin'],
  );
  static const _jejaringMenu = MenuEntry(
    key: 'jejaring',
    label: 'Jejaring Koloni',
    subtitle: 'Aliansi antar koloni',
    category: 'Koloni',
    icon: 'hub',
    dedicated: '',
    roles: ['ratu', 'admin'],
  );
  static const _membershipMenu = MenuEntry(
    key: 'membership',
    label: 'Membership',
    subtitle: 'Semut terdaftar',
    category: 'Koloni',
    icon: 'group_add',
    dedicated: '',
    roles: [],
  );
  static const _cctvMenu = MenuEntry(
    key: 'cctv',
    label: 'CCTV Kios',
    subtitle: 'Pantau kamera kios koloni',
    category: 'Koloni',
    icon: 'videocam',
    dedicated: '',
    roles: ['ratu', 'admin'],
  );

  static const _tabLabels = <String>[
    'Info Koloni',
    'Jejaring',
    'Membership',
    'Donasi',
    'Analitik',
    'CCTV',
    'Kelola',
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: _tabLabels.length,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, _tabLabels.length - 1),
    );
    final role = AppScope.of(context).user?.role ?? '';
    if (role == 'ratu' || role == 'admin') _loadPending();
  }

  Future<void> _loadPending() async {
    try {
      final items = await AppScope.of(context).api.sarangMemberships(status: 'pending');
      if (!mounted) return;
      setState(() => _pendingCount = items.length);
    } catch (_) {
      // ignore
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Material(
          color: scheme.surface,
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabs: [
              for (var i = 0; i < _tabLabels.length; i++)
                Tab(text: i == 2 && _pendingCount > 0 ? 'Membership ($_pendingCount)' : _tabLabels[i]),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              const SarangColonyScreen(),
              JejaringMenuScreen(menu: _jejaringMenu),
              MembershipMenuScreen(menu: _membershipMenu),
              const SarangDonationsScreen(),
              const SarangAnalyticsScreen(),
              CCTVMenuScreen(menu: _cctvMenu),
              KoloniMenuScreen(menu: _koloniMenu),
            ],
          ),
        ),
      ],
    );
  }
}
