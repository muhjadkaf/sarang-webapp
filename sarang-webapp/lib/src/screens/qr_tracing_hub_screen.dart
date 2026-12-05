import 'package:flutter/material.dart';

import '../api/models.dart';
import 'qr_menu_screen.dart';
import 'sarang_qr_screen.dart';
import 'tracing_menu_screen.dart';

/// Hub **QR & Tracing**: pindai, kelola QR, tracing, QR Odoo.
class QrTracingHubScreen extends StatefulWidget {
  const QrTracingHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<QrTracingHubScreen> createState() => _QrTracingHubScreenState();
}

class _QrTracingHubScreenState extends State<QrTracingHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _pindaiMenu = MenuEntry(
    key: 'pindai_qr',
    label: 'Pindai QR',
    subtitle: 'Pindai & cek QR Namlah',
    category: 'Koloni',
    icon: 'qr_code_scanner',
    dedicated: '',
    roles: [],
  );
  static const _qrMenu = MenuEntry(
    key: 'qr',
    label: 'QR Namlah',
    subtitle: 'Stiker & export QR',
    category: 'Koloni',
    icon: 'qr_code_2',
    dedicated: '',
    roles: ['admin'],
  );
  static const _tracingMenu = MenuEntry(
    key: 'tracing',
    label: 'Tracing Namlah',
    subtitle: 'Serial produk & kepemilikan',
    category: 'Koloni',
    icon: 'qr_code_scanner',
    dedicated: '',
    roles: [],
  );

  static const _tabLabels = <String>['Pindai', 'Kelola', 'Tracing', 'QR Odoo'];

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
              QrMenuScreen(menu: _pindaiMenu),
              QrMenuScreen(menu: _qrMenu),
              TracingMenuScreen(menu: _tracingMenu),
              const SarangQrScreen(),
            ],
          ),
        ),
      ],
    );
  }
}
