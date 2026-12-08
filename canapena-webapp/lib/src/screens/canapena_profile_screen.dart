import 'dart:html' as html;

import 'package:flutter/material.dart';

import '../api/local_api.dart';
import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import 'canapena_community_screen.dart';
import 'login_screen.dart';

/// Layar Profil Yayasan Canapena — data member komunitas live dari worker.
class CanapenaProfileScreen extends StatefulWidget {
  const CanapenaProfileScreen({super.key});

  @override
  State<CanapenaProfileScreen> createState() => _CanapenaProfileScreenState();
}

class _CanapenaProfileScreenState extends State<CanapenaProfileScreen> {
  LocalApi? _apiRef;
  LocalApi get _api => _apiRef ??= AppScope.of(context).api;
  bool _started = false;

  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _member;
  LocalRecord? _location;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apiRef = AppScope.of(context).api;
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    final state = AppScope.of(context);
    final name = state.user?.displayName ?? '';
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final members = await state.api.sarangMemberships(colonyCode: 'canapena', status: 'approved');
      final locations = await state.loadRecords('komunitas_lokasi');
      Map<String, dynamic>? found;
      for (final m in members) {
        final mname = '${m['name'] ?? m['semut_id'] ?? ''}';
        if (name.isNotEmpty && mname == name) {
          found = m;
          break;
        }
      }
      found ??= members.isNotEmpty ? members.first : null;
      LocalRecord? loc;
      if (found != null) {
        final mname = '${found['name'] ?? found['semut_id'] ?? ''}';
        for (final r in locations) {
          if (recordText(r.data, 'name') == mname) {
            loc = r;
            break;
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _member = found;
        _location = loc;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _open(String url) => html.window.open(url, '_blank');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = AppScope.of(context);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Profil Yayasan',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Yayasan Sosial Caruban Nagari Pawenang Asih (YASCANAPENA) Kota Cirebon.',
              style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: const [
                  _ProfileRow(label: 'Nama Resmi', value: 'Yayasan Canapena (YASCANAPENA)'),
                  _ProfileRow(label: 'Jenis Lembaga', value: 'Sosial'),
                  _ProfileRow(label: 'Pendiri', value: 'Yayasan Caruban Nagari Pawenang Asih'),
                  _ProfileRow(label: 'Nomor AHU', value: 'NO. AHU-0008920.AH.01.04.TAHUN 2025'),
                  _ProfileRow(label: 'Program Utama', value: 'Gerakan Maghrib Mengaji'),
                  _ProfileRow(label: 'Rekening Resmi', value: 'BJB 0151.8092.94100 (YASCANAPENA)'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Pengurus Yayasan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _PersonCard(initials: 'WF', name: 'Windy Faradilla S.E', role: 'Pembina'),
              _PersonCard(initials: 'DA', name: 'Dewi Az-zahra', role: 'Ketua'),
              _PersonCard(initials: 'MP', name: 'Muhamad Putra', role: 'Sekretaris'),
              _PersonCard(initials: 'AK', name: 'Ana Khoirunnisa', role: 'Bendahara'),
            ],
          ),
          const SizedBox(height: 16),
          Text('Komunitas & Akun Saya',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
          else if (_error != null)
            Text(_error!, style: TextStyle(color: scheme.error))
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!state.signedIn) ...[
                      Text('Belum masuk. Masuk dengan akun koloni untuk melihat data komunitas Anda.',
                          style: TextStyle(color: scheme.onSurfaceVariant)),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        ),
                        icon: const Icon(Icons.login, size: 18),
                        label: const Text('Masuk'),
                      ),
                    ] else ...[
                      _ProfileRow(label: 'Nama', value: state.user?.displayName ?? '-'),
                      _ProfileRow(label: 'Peran', value: state.user?.roleLabel ?? '-'),
                      if (_member != null) ...[
                        _ProfileRow(label: 'Status Anggota', value: '${_member!['status'] ?? '-'}'),
                        _ProfileRow(label: 'Kode Peran', value: '${_member!['role_code'] ?? '-'}'),
                      ],
                      if (_location != null) ...[
                        _ProfileRow(
                            label: 'Lokasi',
                            value:
                                '${recordNumber(_location!.data, 'lat')?.toStringAsFixed(5) ?? '-'}, ${recordNumber(_location!.data, 'lng')?.toStringAsFixed(5) ?? '-'}'),
                      ],
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const CanapenaCommunityScreen()),
                        ),
                        icon: const Icon(Icons.groups_outlined, size: 18),
                        label: const Text('Buka Komunitas'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text('Hubungi Kami',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          _ContactRow(icon: Icons.email_outlined, title: 'Email Resmi', subtitle: 'canapena47@gmail.com', onTap: () => _open('mailto:canapena47@gmail.com')),
          _ContactRow(icon: Icons.chat_outlined, title: 'WhatsApp', subtitle: 'Dewi 0878.8637.7779 · Putra 0897.7777.881', onTap: () => _open('https://wa.me/6287886377779')),
          _ContactRow(icon: Icons.map_outlined, title: 'Alamat', subtitle: 'Jl. Ahmad Yani Kp. Pegambiran RT 04 RW 10, Lemahwungkuk, Kota Cirebon', onTap: () => _open('https://maps.app.goo.gl/5hAhdlSJ8R3YmDDg6')),
          const SizedBox(height: 12),
          Text('© 2026 Yayasan Canapena · #Canapena #JumatBerkah #PeduliDanTerpercaya',
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({required this.initials, required this.name, required this.role});
  final String initials;
  final String name;
  final String role;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            CircleAvatar(backgroundColor: scheme.primaryContainer, foregroundColor: scheme.onPrimaryContainer, child: Text(initials, style: const TextStyle(fontWeight: FontWeight.w700))),
            const SizedBox(height: 6),
            Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12), textAlign: TextAlign.center),
            Text(role, style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(icon, color: scheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}