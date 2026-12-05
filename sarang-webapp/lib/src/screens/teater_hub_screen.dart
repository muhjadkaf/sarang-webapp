import 'package:flutter/material.dart';

import '../api/models.dart';
import 'live_console_screen.dart';
import 'live_theater_screen.dart';
import 'sarang_theaters_screen.dart';
import 'theater_editor_screen.dart';

/// Hub **Teater**: live console, editor, live theater, teater Odoo.
class TeaterHubScreen extends StatefulWidget {
  const TeaterHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<TeaterHubScreen> createState() => _TeaterHubScreenState();
}

class _TeaterHubScreenState extends State<TeaterHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _liveConsoleMenu = MenuEntry(
    key: 'live_console',
    label: 'Live Console',
    subtitle: 'Kontrol theater LOKAL & ALKAFF',
    category: 'Kurasi',
    icon: 'movie_filter',
    dedicated: '',
    roles: [],
  );
  static const _editorMenu = MenuEntry(
    key: 'theater_editor',
    label: 'Theater Editor',
    subtitle: 'Editor Scentmod / Theater (admin)',
    category: 'Kurasi',
    icon: 'view_in_ar',
    dedicated: '',
    roles: ['admin'],
  );
  static const _liveTheaterMenu = MenuEntry(
    key: 'live_theater',
    label: 'Live Theater',
    subtitle: 'Jalankan TikTok LIVE & kontrol panggung',
    category: 'Kurasi',
    icon: 'live_tv',
    dedicated: '',
    roles: ['ratu', 'admin'],
  );

  static const _tabLabels = <String>[
    'Live Console',
    'Editor',
    'Live Theater',
    'Teater Odoo',
  ];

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
            isScrollable: true,
            tabs: [for (final t in _tabLabels) Tab(text: t)],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              LiveConsoleMenuScreen(menu: _liveConsoleMenu),
              TheaterEditorMenuScreen(menu: _editorMenu),
              LiveTheaterMenuScreen(menu: _liveTheaterMenu),
              const SarangTheatersScreen(),
            ],
          ),
        ),
      ],
    );
  }
}
