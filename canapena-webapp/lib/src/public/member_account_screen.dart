import 'package:flutter/material.dart';

import '../app.dart';
import '../screens/canapena_profile_screen.dart';
import '../screens/home_shell.dart';
import '../screens/login_screen.dart';
import 'kitabisa_style.dart';

/// Tab Akun: pengunjung melihat ajakan masuk, anggota melihat profil &
/// pintasan, ratu/admin mendapat pintasan kelola konten.
class MemberAccountScreen extends StatelessWidget {
  const MemberAccountScreen({
    super.key,
    required this.onSelectTab,
    required this.onOpenManage,
  });

  final void Function(int index) onSelectTab;
  final VoidCallback onOpenManage;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: user == null
                  ? _GuestPanel(onOpenTab: onSelectTab)
                  : _MemberPanel(
                      name: user.displayName,
                      login: user.login,
                      role: user.role,
                      roleLabel: user.roleLabel,
                      onSelectTab: onSelectTab,
                      onOpenManage: onOpenManage,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GuestPanel extends StatelessWidget {
  const _GuestPanel({required this.onOpenTab});

  final void Function(int index) onOpenTab;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [kBlue, kBlueDark],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.lock_person_outlined, color: Colors.white, size: 26),
              ),
              const SizedBox(height: 16),
              const Text(
                'Masuk ke akun Canapena',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Anggota dapat melihat data komunitas, riwayat donasi, dan program yang diikuti. '
                'Pengunjung tetap bisa berdonasi tanpa membuat akun.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.86),
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: kBlue,
                ),
                child: const Text('Masuk sekarang'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Belum punya akun?',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Akun anggota dikelola oleh pengurus yayasan. Hubungi pengurus di WhatsApp '
                  '0878.8637.7779 untuk didaftarkan sebagai anggota koloni Canapena.',
                  style: TextStyle(fontSize: 12.5, color: kMuted, height: 1.6),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => onOpenTab(1),
                      icon: const Icon(Icons.campaign_outlined, size: 18),
                      label: const Text('Lihat program'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const CanapenaProfileScreen()),
                      ),
                      icon: const Icon(Icons.info_outline, size: 18),
                      label: const Text('Tentang yayasan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MemberPanel extends StatelessWidget {
  const _MemberPanel({
    required this.name,
    required this.login,
    required this.role,
    required this.roleLabel,
    required this.onSelectTab,
    required this.onOpenManage,
  });

  final String name;
  final String login;
  final String role;
  final String roleLabel;
  final void Function(int index) onSelectTab;
  final VoidCallback onOpenManage;

  bool get _isEditor => role == 'ratu' || role == 'admin';

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [kBlue, kBlueDark],
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                foregroundColor: Colors.white,
                child: Text(
                  _initials,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? login : name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@$login',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Anggota · $roleLabel',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _QuickCard(
              icon: Icons.campaign_outlined,
              title: 'Program',
              subtitle: 'Lihat & dukung program',
              onTap: () => onSelectTab(1),
            ),
            _QuickCard(
              icon: Icons.volunteer_activism_outlined,
              title: 'Sedekah',
              subtitle: 'Rekening & QRIS resmi',
              onTap: () => onSelectTab(2),
            ),
            _QuickCard(
              icon: Icons.dashboard_outlined,
              title: 'Ruang Kerja',
              subtitle: 'Menu operasional lengkap',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const HomeShell()),
              ),
            ),
            if (_isEditor)
              _QuickCard(
                icon: Icons.edit_note,
                title: 'Kelola Konten',
                subtitle: 'Program, artikel & galeri',
                highlighted: true,
                onTap: onOpenManage,
              ),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'Informasi akun',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                _InfoRow(label: 'Nama', value: name.isEmpty ? '-' : name),
                _InfoRow(label: 'Nama pengguna', value: login),
                _InfoRow(label: 'Peran', value: roleLabel),
                _InfoRow(label: 'Status', value: 'Aktif'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.groups_outlined, color: kBlue),
            title: const Text('Tentang Yayasan Canapena', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Profil, pengurus, dan kontak resmi'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CanapenaProfileScreen()),
            ),
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () async {
            await AppScope.of(context).logout();
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Anda telah keluar.')),
            );
          },
          icon: const Icon(Icons.logout, size: 18),
          label: const Text('Keluar dari akun'),
        ),
      ],
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 250,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: highlighted ? kAmber.withValues(alpha: 0.16) : kBlue.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: highlighted ? const Color(0xFF9A6700) : kBlue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: kInk),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(fontSize: 11, color: kMuted),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 18, color: kMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: const TextStyle(fontSize: 12.5, color: kMuted)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kInk),
            ),
          ),
        ],
      ),
    );
  }
}
