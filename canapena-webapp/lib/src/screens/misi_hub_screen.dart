import 'package:flutter/material.dart';

import '../api/models.dart';
import 'misi_menu_screen.dart';
import 'sarang_missions_screen.dart';

/// Hub **Misi**: misi Namlah + misi Odoo.
class MisiHubScreen extends StatefulWidget {
  const MisiHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<MisiHubScreen> createState() => _MisiHubScreenState();
}

class _MisiHubScreenState extends State<MisiHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _misiMenu = MenuEntry(
    key: 'misi',
    label: 'Misi Namlah',
    subtitle: 'Penugasan berbasis role',
    category: 'Koloni',
    icon: 'flag',
    dedicated: '',
    roles: [],
  );

  static const _tabLabels = <String>['Misi Namlah', 'Misi Odoo'];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: _tabLabels.length,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, _tabLabels.length - 1),
    );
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
            tabs: [for (final t in _tabLabels) Tab(text: t)],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              MisiMenuScreen(menu: _misiMenu),
              const SarangMissionsScreen(),
            ],
          ),
        ),
      ],
    );
  }
}
