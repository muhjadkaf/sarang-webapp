import 'package:flutter/material.dart';

import '../api/models.dart';
import 'map_screen.dart';
import 'ojek_menu_screen.dart';
import 'peta_trip_menu_screen.dart';
import 'tiket_kereta_menu_screen.dart';
import 'transportasi_menu_screen.dart';

/// Hub **Mobilitas**: peta koloni, transportasi, ojek, peta trip, tiket kereta.
class MobilitasHubScreen extends StatefulWidget {
  const MobilitasHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<MobilitasHubScreen> createState() => _MobilitasHubScreenState();
}

class _MobilitasHubScreenState extends State<MobilitasHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _transportasiMenu = MenuEntry(
    key: 'transportasi',
    label: 'Transportasi',
    subtitle: 'Angkot & DAMRI Jember',
    category: 'Niaga',
    icon: 'directions_bus',
    dedicated: '',
    roles: [],
  );
  static const _ojekMenu = MenuEntry(
    key: 'ojek',
    label: 'Ojek',
    subtitle: 'Ojek koloni di peta',
    category: 'Niaga',
    icon: 'two_wheeler',
    dedicated: '',
    roles: [],
  );
  static const _petaTripMenu = MenuEntry(
    key: 'peta_trip',
    label: 'Peta Trip',
    subtitle: 'Posisi task & driver realtime',
    category: 'Niaga',
    icon: 'route',
    dedicated: '',
    roles: [],
  );
  static const _tiketMenu = MenuEntry(
    key: 'tiket_kereta',
    label: 'Tiket Kereta',
    subtitle: 'Rute & estimasi harga',
    category: 'Niaga',
    icon: 'confirmation_number',
    dedicated: '',
    roles: [],
  );

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this, initialIndex: widget.initialTab.clamp(0, 4));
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
            tabs: const [
              Tab(text: 'Peta Koloni'),
              Tab(text: 'Transportasi'),
              Tab(text: 'Ojek'),
              Tab(text: 'Peta Trip'),
              Tab(text: 'Tiket Kereta'),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              const MapScreen(),
              TransportasiMenuScreen(menu: _transportasiMenu),
              OjekMenuScreen(menu: _ojekMenu),
              PetaTripMenuScreen(menu: _petaTripMenu),
              TiketKeretaMenuScreen(menu: _tiketMenu),
            ],
          ),
        ),
      ],
    );
  }
}
