import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';
import '../theme.dart';

/// Akun: profil, status sinkron, pengaturan Odoo, dan keluar.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _url = TextEditingController();
  final TextEditingController _db = TextEditingController();
  final TextEditingController _user = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _autoSync = true;
  bool _obscure = true;
  bool _seeded = false;
  AppTheme? _selectedTheme;
  List<LocalRecord> _accounts = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    final snapshot = AppScope.of(context).snapshot;
    if (snapshot == null) return;
    _seeded = true;
    _url.text = snapshot.settings.odooUrl;
    _db.text = snapshot.settings.odooDb;
    _user.text = snapshot.settings.odooUser;
    _autoSync = snapshot.settings.autoSync;
    _selectedTheme = snapshot.settings.theme;
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await AppScope.of(context).loadRecords('akun');
      if (!mounted) return;
      setState(() => _accounts = accounts);
    } catch (_) {}
  }

  @override
  void dispose() {
    _url.dispose();
    _db.dispose();
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final state = AppScope.of(context);
    try {
      final result = await state.saveSettings(
        odooUrl: _url.text.trim(),
        odooDb: _db.text.trim(),
        odooUser: _user.text.trim(),
        password: _password.text,
        autoSync: _autoSync,
        theme: _selectedTheme,
      );
      if (!mounted) return;
      _password.clear();
      _seeded = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.ok ? 'Odoo tersambung dan data disinkronkan.' : result.message)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan pengaturan: $error')));
    }
  }

  Future<void> _syncNow() async {
    final report = await AppScope.of(context).syncNow();
    if (!mounted || report == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(report.message)));
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Sarang Semut?'),
        content: const Text('Token sesi dihapus. Data cermin tetap tersimpan di situs.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Keluar')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await AppScope.of(context).logout();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final snapshot = state.snapshot;
    if (snapshot == null) return const LoadingView();
    final scheme = Theme.of(context).colorScheme;
    final isAdmin = snapshot.user.role == 'admin';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: Text(
                    snapshot.user.displayName.isEmpty
                        ? '?'
                        : snapshot.user.displayName.substring(0, 1).toUpperCase(),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(snapshot.user.displayName, style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        snapshot.user.login,
                        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              roleLabel(snapshot.user.role),
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(
                              snapshot.settings.connected ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                              size: 14,
                            ),
                            label: Text(
                              syncStatusLabel(snapshot.sync.status),
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_accounts.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Akun & peran (${_accounts.length})', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  for (final account in _accounts)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.badge_outlined, size: 20),
                      title: Text(account.title),
                      subtitle: Text([
                        recordText(account.data, 'description'),
                        statusLabel(recordText(account.data, 'status')),
                        if (recordText(account.data, 'place').isNotEmpty)
                          recordText(account.data, 'place'),
                      ].join(' · ')),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(snapshot.settings.connected ? Icons.sync : Icons.sync_problem, color: scheme.primary),
                title: const Text('Sinkron Odoo'),
                subtitle: Text(
                  '${snapshot.sync.message.isEmpty ? 'Belum pernah sinkron.' : snapshot.sync.message}\n'
                  'Terakhir: ${formatDate(snapshot.sync.lastAt)}',
                ),
                isThreeLine: true,
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Antrean ${snapshot.pending} · total data ${snapshot.totalRecords}',
                        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: state.syncing ? null : _syncNow,
                      icon: state.syncing
                          ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.sync, size: 18),
                      label: const Text('Sinkronkan sekarang'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Server Odoo', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  isAdmin
                      ? 'Isi URL server Odoo Anda (mis. terowongan ke komputer). Data cermin dikirim ke Odoo saat server hidup.'
                      : 'Hanya admin yang bisa mengubah pengaturan Odoo.',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _url,
                  enabled: isAdmin && !state.saving,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'URL Odoo',
                    hintText: 'https://odoo.contoh.id',
                    prefixIcon: Icon(Icons.dns_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _db,
                  enabled: isAdmin && !state.saving,
                  decoration: const InputDecoration(
                    labelText: 'Nama database',
                    hintText: 'wajib untuk Odoo 20 (daftar database biasanya ditutup)',
                    helperText: 'Diisi bila login Odoo meminta nama database.',
                    prefixIcon: Icon(Icons.storage_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _user,
                  enabled: isAdmin && !state.saving,
                  decoration: const InputDecoration(
                    labelText: 'Pengguna Odoo',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _password,
                  enabled: isAdmin && !state.saving,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Kata sandi Odoo',
                    helperText: snapshot.settings.hasPassword
                        ? 'Kosongkan untuk memakai kata sandi tersimpan.'
                        : 'Wajib diisi sekali untuk sinkron pertama.',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _autoSync,
                  onChanged: isAdmin && !state.saving ? (value) => setState(() => _autoSync = value) : null,
                  title: const Text('Sinkron otomatis'),
                  subtitle: const Text('Coba kirim antrean dan tarik perubahan tiap 45 detik.'),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: isAdmin && !state.saving ? _save : null,
                  icon: state.saving
                      ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined, size: 18),
                  label: const Text('Uji & simpan'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Cara kerja cermin'),
                subtitle: Text(
                  'Data ditulis lebih dulu ke database situs (D1) sehingga aplikasi tetap hidup saat server Odoo mati.\nSaat Odoo hidup, antrean dikirim lewat JSON-RPC dan perubahan Odoo ditarik kembali.',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.cloud_outlined),
                title: const Text('URL server cermin'),
                subtitle: const Text('Origin situs ini (otomatis via Worker).'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Tema Antarmuka', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppTheme.values.map((theme) => ChoiceChip(
                    label: Text(theme.label),
                    selected: _selectedTheme == theme,
                    onSelected: (_) {
                      setState(() => _selectedTheme = theme);
                      AppScope.of(context).theme = theme;
                    },
                    avatar: Icon(theme.icon),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  )).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.tonalIcon(
          onPressed: _confirmLogout,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}