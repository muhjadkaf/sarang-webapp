import 'package:flutter/material.dart';

import 'activities_screen.dart';
import 'sarang_events_screen.dart';

/// Hub **Aktivitas**: kanban tugas + event audit Odoo.
class AktivitasHubScreen extends StatefulWidget {
  const AktivitasHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<AktivitasHubScreen> createState() => _AktivitasHubScreenState();
}

class _AktivitasHubScreenState extends State<AktivitasHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _tabLabels = <String>['Kanban', 'Event Audit (Odoo)'];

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
            children: const [
              ActivitiesScreen(),
              SarangEventsScreen(),
            ],
          ),
        ),
      ],
    );
  }
}
