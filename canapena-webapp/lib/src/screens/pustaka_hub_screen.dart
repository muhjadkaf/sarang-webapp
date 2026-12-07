import 'package:flutter/material.dart';

import '../api/models.dart';
import 'collection_screen.dart';
import 'pustaka_book_screen.dart';
import 'pustaka_menu_screen.dart';

/// Hub **Pustaka**: katalog ebook, buku, cabang, anggota, reservasi, denda.
class PustakaHubScreen extends StatefulWidget {
  const PustakaHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<PustakaHubScreen> createState() => _PustakaHubScreenState();
}

class _PustakaHubScreenState extends State<PustakaHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _pustakaMenu = MenuEntry(
    key: 'pustaka',
    label: 'Pustaka',
    subtitle: 'Katalog ebook & progres baca',
    category: 'Komunitas',
    icon: 'menu_book',
    dedicated: '',
    roles: [],
  );
  static const _libraryMenu = MenuEntry(
    key: 'pustaka_library',
    label: 'Cabang Pustaka',
    subtitle: 'Data cabang perpustakaan',
    category: 'Komunitas',
    icon: 'store',
    dedicated: '',
    roles: ['pustakawan', 'admin'],
  );
  static const _memberMenu = MenuEntry(
    key: 'pustaka_member',
    label: 'Anggota Pustaka',
    subtitle: 'Data anggota perpustakaan',
    category: 'Komunitas',
    icon: 'people',
    dedicated: '',
    roles: ['pustakawan', 'admin'],
  );
  static const _reservationMenu = MenuEntry(
    key: 'pustaka_reservation',
    label: 'Reservasi Pustaka',
    subtitle: 'Reservasi buku',
    category: 'Komunitas',
    icon: 'bookmark',
    dedicated: '',
    roles: ['pustakawan', 'admin', 'anggota', 'semut'],
  );
  static const _fineMenu = MenuEntry(
    key: 'pustaka_fine',
    label: 'Denda Pustaka',
    subtitle: 'Denda peminjaman',
    category: 'Komunitas',
    icon: 'payments',
    dedicated: '',
    roles: ['pustakawan', 'admin'],
  );

  static const _tabLabels = <String>[
    'Katalog',
    'Buku',
    'Cabang',
    'Anggota',
    'Reservasi',
    'Denda',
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
              PustakaMenuScreen(menu: _pustakaMenu),
              const PustakaBookScreen(),
              CollectionScreen(menu: _libraryMenu),
              CollectionScreen(menu: _memberMenu),
              CollectionScreen(menu: _reservationMenu),
              CollectionScreen(menu: _fineMenu),
            ],
          ),
        ),
      ],
    );
  }
}
