import 'package:flutter/material.dart';

import '../api/models.dart';
import 'barang_bekas_menu_screen.dart';
import 'cashier_screen.dart';
import 'catalog_menu_screen.dart';
import 'ewallet_menu_screen.dart';
import 'kurasi_menu_screen.dart';
import 'paket_menu_screen.dart';
import 'sarang_products_screen.dart';
import 'sarang_resources_screen.dart';
import 'tiket_kereta_menu_screen.dart';
import 'toko_menu_screen.dart';
import 'validasi_menu_screen.dart';

/// Hub **Niaga**: satu entry point untuk semua fitur niaga.
class NiagaHubScreen extends StatefulWidget {
  const NiagaHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<NiagaHubScreen> createState() => _NiagaHubScreenState();
}

class _NiagaHubScreenState extends State<NiagaHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _katalogMenu = MenuEntry(
    key: 'katalog',
    label: 'Katalog Koloni',
    subtitle: 'Produk & jasa',
    category: 'Niaga',
    icon: 'storefront',
    dedicated: '',
    roles: [],
  );
  static const _tokoMenu = MenuEntry(
    key: 'toko',
    label: 'Toko',
    subtitle: 'UMKM koloni',
    category: 'Niaga',
    icon: 'storefront',
    dedicated: '',
    roles: ['ratu', 'admin'],
  );
  static const _kurasiMenu = MenuEntry(
    key: 'kurasi',
    label: 'Kurasi Katalog',
    subtitle: 'Pindah produk antar katalog',
    category: 'Kurasi',
    icon: 'swap_horiz',
    dedicated: '',
    roles: ['ratu', 'admin'],
  );
  static const _validasiMenu = MenuEntry(
    key: 'validasi',
    label: 'Validasi Produk',
    subtitle: 'Antrean submission',
    category: 'Kurasi',
    icon: 'fact_check',
    dedicated: '',
    roles: ['ratu', 'admin'],
  );
  static const _paketMenu = MenuEntry(
    key: 'paket',
    label: 'Paket',
    subtitle: 'Antaran kurir koloni',
    category: 'Niaga',
    icon: 'local_shipping',
    dedicated: '',
    roles: [],
  );
  static const _ewalletMenu = MenuEntry(
    key: 'ewallet',
    label: 'E-Wallet',
    subtitle: 'Saldo & top-up',
    category: 'Niaga',
    icon: 'account_balance_wallet',
    dedicated: '',
    roles: [],
  );
  static const _barangBekasMenu = MenuEntry(
    key: 'barang_bekas',
    label: 'Barang Bekas',
    subtitle: 'Jual / gratis barang bekas',
    category: 'Niaga',
    icon: 'recycling',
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

  static const _tabLabels = <String>[
    'Katalog',
    'Toko',
    'Kurasi',
    'Validasi',
    'Sumber Daya',
    'Produk Odoo',
    'Kasir',
    'Paket',
    'E-Wallet',
    'Barang Bekas',
    'Tiket Kereta',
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
              CatalogMenuScreen(menu: _katalogMenu),
              TokoMenuScreen(menu: _tokoMenu),
              KurasiMenuScreen(menu: _kurasiMenu),
              ValidasiMenuScreen(menu: _validasiMenu),
              const SarangResourcesScreen(),
              const SarangProductsScreen(),
              const CashierScreen(),
              PaketMenuScreen(menu: _paketMenu),
              EWalletMenuScreen(menu: _ewalletMenu),
              BarangBekasMenuScreen(menu: _barangBekasMenu),
              TiketKeretaMenuScreen(menu: _tiketMenu),
            ],
          ),
        ),
      ],
    );
  }
}
