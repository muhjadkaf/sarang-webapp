import 'package:flutter/material.dart';

import '../api/models.dart';
import 'canapena_community_screen.dart';
import 'komunitas_menu_screen.dart';
import 'pustaka_menu_screen.dart';

/// Hub **Komunitas**: kabar/forum/chat + pustaka.
class KomunitasHubScreen extends StatefulWidget {
  const KomunitasHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<KomunitasHubScreen> createState() => _KomunitasHubScreenState();
}

class _KomunitasHubScreenState extends State<KomunitasHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _komunitasMenu = MenuEntry(
    key: 'komunitas',
    label: 'Komunitas',
    subtitle: 'Kabar, Forum & Chat',
    category: 'Komunitas',
    icon: 'groups',
    dedicated: '',
    roles: [],
  );
  static const _pustakaMenu = MenuEntry(
    key: 'pustaka',
    label: 'Pustaka',
    subtitle: 'Katalog ebook & progres baca',
    category: 'Komunitas',
    icon: 'menu_book',
    dedicated: '',
    roles: [],
  );

  static const _tabLabels = <String>['Kabar/Forum', 'Komunitas Canapena', 'Pustaka'];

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
              KomunitasMenuScreen(menu: _komunitasMenu),
              const CanapenaCommunityScreen(),
              PustakaMenuScreen(menu: _pustakaMenu),
            ],
          ),
        ),
      ],
    );
  }
}
