import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';

/// Layar panduan & bantuan: cara pakai, peran, dan daftar menu dengan deskripsi.
class PanduanScreen extends StatelessWidget {
  const PanduanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final snapshot = state.snapshot;
    final scheme = Theme.of(context).colorScheme;

    if (snapshot == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final menusByCategory = <String, List<MenuEntry>>{};
    for (final menu in snapshot.menus) {
      menusByCategory.putIfAbsent(menu.category, () => <MenuEntry>[]).add(menu);
    }
    const order = ['Niaga', 'Koloni', 'Komunitas', 'Kurasi', 'Akun'];

    return Scaffold(
      appBar: AppBar(title: const Text('Panduan & Bantuan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Selamat datang di Sarang Semut',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                    'Aplikasi ini menyimpan data di situs (D1) dan menyinkronkannya ke Odoo '
                    'saat server hidup. Anda masuk dengan akun yang sama dengan Odoo.',
                    style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SectionTitle('Cara pakai'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  _Step(number: '1', text: 'Pilih kategori (Niaga, Koloni, Komunitas, Kurasi, Akun) atau cari menu dengan kotak pencarian di Beranda.'),
                  _Step(number: '2', text: 'Ketuk kartu menu untuk membuka layar khususnya. Kartu menampilkan jumlah catatan yang sudah ada.'),
                  _Step(number: '3', text: 'Gunakan tombol + (atau form) untuk menambah data; data tersimpan lokal lalu masuk antrean sinkron.'),
                  _Step(number: '4', text: 'Tekan ikon sinkron di kanan atas untuk mendorong data ke Odoo dan menarik perubahan terbaru.'),
                  _Step(number: '5', text: 'Atur URL Odoo, basis data, dan tema di menu Akun (Pengaturan).'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SectionTitle('Peran & akses'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Peran Anda saat ini: ${roleLabel(snapshot.user.role)}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(
                    'Setiap menu dibatasi peran. Menu yang tidak sesuai peran Anda tidak dapat dibuka '
                    '(ditandai peran yang diizinkan). Admin memiliki akses penuh.',
                    style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  for (final role in const ['Admin', 'Ratu', 'Kasir', 'Surveyor', 'Kurir', 'Semut'])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text('• $role', style: const TextStyle(fontSize: 12)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SectionTitle('Daftar menu'),
          for (final category in order)
            if (menusByCategory[category] != null && menusByCategory[category]!.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(category, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ),
              Card(
                child: Column(
                  children: [
                    for (final menu in menusByCategory[category]!)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: scheme.primaryContainer,
                          foregroundColor: scheme.onPrimaryContainer,
                          child: Icon(menuIcon(menu.icon), size: 18),
                        ),
                        title: Text(menu.label),
                        subtitle: Text(
                          menu.subtitle.isEmpty ? '—' : menu.subtitle,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: menu.restricted
                            ? Text(
                                menu.roles.map(roleLabel).join(', '),
                                style: TextStyle(fontSize: 10, color: scheme.outline),
                              )
                            : null,
                      ),
                  ],
                ),
              ),
            ],
          const SizedBox(height: 12),
          _SectionTitle('Sinkronisasi & data'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Status Odoo: ${snapshot.settings.connected ? 'Hidup' : 'Luring'}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(
                    'Data tersimpan di situs (D1) terlebih dahulu, lalu didorong ke Odoo saat '
                    'server hidup. Antrean sinkron terakhir: ${snapshot.pending} catatan.',
                    style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sinkron terakhir: ${formatRelative(snapshot.sync.lastAt)}',
                    style: TextStyle(fontSize: 12, color: scheme.outline),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});
  final String number;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(radius: 10, child: Text(number, style: const TextStyle(fontSize: 10))),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
