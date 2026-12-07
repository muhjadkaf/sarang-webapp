import 'package:flutter/material.dart';

import '../api/models.dart';
import 'aktivitas_hub_screen.dart';
import 'qr_tracing_hub_screen.dart';
import 'teater_hub_screen.dart';
import 'pustaka_hub_screen.dart';
import 'koloni_hub_screen.dart';
import 'misi_hub_screen.dart';
import 'mobilitas_hub_screen.dart';
import 'niaga_hub_screen.dart';
import 'website_screen.dart';
import 'sarang_api_screen.dart';


import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/status_views.dart';
import 'authenticator_menu_screen.dart';



import 'collection_screen.dart';

import 'komunitas_hub_screen.dart';
import 'komunitas_menu_screen.dart';





import 'settings_screen.dart';
import 'survey_screen.dart';




import 'wa_log_menu_screen.dart';

/// Beranda: semua menu Namlah, status sinkron Odoo, dan angka ringkas cermin.
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final TextEditingController _search = TextEditingController();
  String _category = 'Semua';

  static const _categories = ['Semua', 'Niaga', 'Koloni', 'Komunitas', 'Kurasi', 'Akun'];

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
  }

  void _onSearchChanged() => setState(() {});

  @override
  void dispose() {
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final snapshot = state.snapshot;
    if (snapshot == null) return const LoadingView();

    final query = _search.text.trim().toLowerCase();
    final menus = snapshot.menus.where((menu) {
      if (_category != 'Semua' && menu.category != _category) return false;
      if (query.isEmpty) return true;
      return menu.label.toLowerCase().contains(query) || menu.subtitle.toLowerCase().contains(query);
    }).toList();

    final present = _categories
        .where((category) => category == 'Semua' || snapshot.menus.any((menu) => menu.category == category))
        .toList();

    return RefreshIndicator(
      onRefresh: () => state.refresh(quiet: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _SyncBanner(snapshot: snapshot, syncing: state.syncing),
          const SizedBox(height: 12),
          _KpiWrap(snapshot: snapshot),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            decoration: InputDecoration(
              hintText: 'Cari menu…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: _search.clear,
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final category in present)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (menus.isEmpty)
            const EmptyView(
              message: 'Tidak ada menu yang cocok dengan pencarian.',
              icon: Icons.search_off,
            )
          else
            ..._sections(context, menus, snapshot),
        ],
      ),
    );
  }

  List<Widget> _sections(BuildContext context, List<MenuEntry> menus, AppSnapshot snapshot) {
    const order = ['Niaga', 'Koloni', 'Komunitas', 'Kurasi', 'Akun'];
    final categories = order.where((category) => menus.any((menu) => menu.category == category)).toList();
    final widgets = <Widget>[];
    for (final category in categories) {
      final inCategory = menus.where((menu) => menu.category == category).toList();
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            category,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
          ),
        ),
      );
      widgets.add(_MenuGrid(
        menus: inCategory,
        countFor: snapshot.countFor,
        onOpen: (menu) => _pushMenu(context, menu),
      ));
      widgets.add(const SizedBox(height: 14));
    }
    return widgets;
  }

  void _pushMenu(BuildContext context, MenuEntry menu) {
    final Widget page = switch (menu.key) {
      'peta' => const MobilitasHubScreen(initialTab: 0),
      'aktivitas' => const AktivitasHubScreen(initialTab: 0),
      'kasir' => const NiagaHubScreen(initialTab: 6),
      'survey' => const SurveyScreen(),
      'akun' => const SettingsScreen(),
      'katalog' || 'jastip' => const NiagaHubScreen(initialTab: 0),
      'qr_tracing' => const QrTracingHubScreen(initialTab: 0),
      'pindai_qr' || 'qr' => const QrTracingHubScreen(initialTab: 1),
      'tracing' => const QrTracingHubScreen(initialTab: 2),
      'teater' => const TeaterHubScreen(initialTab: 0),
      'live_console' => const TeaterHubScreen(initialTab: 0),
      'live_theater' => const TeaterHubScreen(initialTab: 2),
      'theater_editor' => const TeaterHubScreen(initialTab: 1),
      'validasi' => const NiagaHubScreen(initialTab: 3),
      'misi' => const MisiHubScreen(initialTab: 0),
      'komunitas' => const KomunitasHubScreen(initialTab: 0),
      'pustaka_library' => const PustakaHubScreen(initialTab: 2),
      'pustaka_member' => const PustakaHubScreen(initialTab: 3),
      'pustaka_reservation' => const PustakaHubScreen(initialTab: 4),
      'pustaka_fine' => const PustakaHubScreen(initialTab: 5),
      'kurasi' => const NiagaHubScreen(initialTab: 2),
      'toko' => const NiagaHubScreen(initialTab: 1),
      'paket' => const NiagaHubScreen(initialTab: 7),
      'transportasi' => const MobilitasHubScreen(initialTab: 1),
      'ojek' => const MobilitasHubScreen(initialTab: 2),
      'peta_trip' => const MobilitasHubScreen(initialTab: 3),
      'ewallet' => const NiagaHubScreen(initialTab: 8),
      'barang_bekas' => const NiagaHubScreen(initialTab: 8),
      'tiket_kereta' => const MobilitasHubScreen(initialTab: 4),
      'wa_log' => WALogMenuScreen(menu: menu),
      'authenticator' => AuthenticatorMenuScreen(menu: menu),
      'jejaring' => const KoloniHubScreen(initialTab: 1),
      'koloni' => const KoloniHubScreen(initialTab: 4),
      'membership' => const KoloniHubScreen(initialTab: 2),
      'pustaka' => const PustakaHubScreen(initialTab: 0),
      'pustaka_buku' => const PustakaHubScreen(initialTab: 1),
      'website' => const WebsiteScreen(),
      'sarang_api' => const SarangApiScreen(),
      'sarang_resources' => const NiagaHubScreen(initialTab: 4),
      'sarang_missions' => const MisiHubScreen(initialTab: 1),
      'sarang_products' => const NiagaHubScreen(initialTab: 5),
      'sarang_events' => const AktivitasHubScreen(initialTab: 1),
      'sarang_qr' => const QrTracingHubScreen(initialTab: 3),
      'sarang_colony' => const KoloniHubScreen(initialTab: 0),
      'sarang_theaters' => const TeaterHubScreen(initialTab: 3),
      'cctv' => const KoloniHubScreen(initialTab: 3),
      'niaga' => const NiagaHubScreen(),
      'mobilitas' => const MobilitasHubScreen(),
      _ => CollectionScreen(menu: menu),
    };
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(menu.label)),
          body: page,
        ),
      ),
    );
  }
}

class _MenuGrid extends StatelessWidget {
  const _MenuGrid({required this.menus, required this.countFor, required this.onOpen});

  final List<MenuEntry> menus;
  final int Function(String key) countFor;
  final void Function(MenuEntry menu) onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1100 ? 4 : (width >= 780 ? 3 : (width >= 480 ? 2 : 1));
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 92,
          ),
          itemCount: menus.length,
          itemBuilder: (context, index) {
            final menu = menus[index];
            return _MenuTile(
              menu: menu,
              count: countFor(menu.key),
              onTap: () => onOpen(menu),
            );
          },
        );
      },
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.menu, required this.count, required this.onTap});

  final MenuEntry menu;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Icon(menuIcon(menu.icon), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      menu.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      menu.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      menuCountLabel(count),
                      style: TextStyle(fontSize: 10, color: count > 0 ? scheme.primary : scheme.outline),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.snapshot, required this.syncing});

  final AppSnapshot snapshot;
  final bool syncing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final connected = snapshot.settings.connected;
    final status = snapshot.sync.status;
    final color = connected ? scheme.primary : scheme.error;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(connected ? Icons.cloud_done_outlined : Icons.cloud_off_outlined, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    connected ? 'Odoo tersambung' : syncStatusLabel(status),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    snapshot.sync.message.isEmpty
                        ? 'Data tersimpan di situs (D1) dan dikirim ke Odoo saat server hidup.'
                        : snapshot.sync.message,
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sinkron terakhir: ${formatRelative(snapshot.sync.lastAt)} · antrean ${snapshot.pending}',
                    style: TextStyle(fontSize: 11, color: scheme.outline),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Sinkronkan sekarang',
              onPressed: syncing ? null : () => AppScope.of(context).syncNow(),
              icon: syncing
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiWrap extends StatelessWidget {
  const _KpiWrap({required this.snapshot});

  final AppSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = constraints.maxWidth >= 760 ? (constraints.maxWidth - 24) / 4 : (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: tileWidth,
              child: _KpiTile(
                label: 'Data lokal',
                value: '${snapshot.totalRecords}',
                icon: Icons.storage_outlined,
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: _KpiTile(
                label: 'Antrean sinkron',
                value: '${snapshot.pending}',
                icon: Icons.sync_problem_outlined,
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: _KpiTile(
                label: 'Menu aktif',
                value: '${snapshot.menus.length}',
                icon: Icons.apps_outlined,
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: _KpiTile(
                label: 'Status Odoo',
                value: snapshot.settings.connected ? 'Hidup' : 'Luring',
                icon: snapshot.settings.connected ? Icons.link : Icons.link_off,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: scheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  Text(label, style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
