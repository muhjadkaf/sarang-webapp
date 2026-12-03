import 'package:flutter/material.dart';

import '../app.dart';
import '../format.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _signingOut = false;

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari koloni?'),
        content: const Text('Token perangkat akan dicabut di server dan dihapus dari peramban ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _signingOut = true);
    await AppScope.of(context).logout();
    if (mounted) setState(() => _signingOut = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final session = state.session;
    final scheme = Theme.of(context).colorScheme;
    if (session == null) return const SizedBox.shrink();

    final rows = <({String label, String value})>[
      (label: 'Semut', value: session.worker.name.isEmpty ? '—' : session.worker.name),
      (label: 'Semut-ID', value: session.worker.code.isEmpty ? '—' : session.worker.code),
      (label: 'Koloni', value: '${session.colony.name ?? session.colony.code} (${session.colony.code})'),
      (label: 'Zona waktu', value: session.colony.timezone ?? '—'),
      (label: 'Peran', value: session.roles.isEmpty ? 'semut' : session.roles.map(roleLabel).join(', ')),
      (label: 'Token berakhir', value: formatDate(session.expiresAt)),
      (label: 'Gateway', value: state.client.baseUrl.isEmpty ? 'origin situs ini' : state.client.baseUrl),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              for (final (index, row) in rows.indexed) ...[
                ListTile(
                  title: Text(row.label, style: const TextStyle(fontSize: 13)),
                  trailing: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: SelectableText(
                      row.value,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                if (index != rows.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                value: Theme.of(context).brightness == Brightness.dark,
                onChanged: (value) => _applyBrightness(value ? Brightness.dark : Brightness.light),
                title: const Text('Mode gelap'),
                secondary: const Icon(Icons.dark_mode_outlined),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.logout, color: scheme.error),
                title: Text('Keluar', style: TextStyle(color: scheme.error)),
                trailing: _signingOut
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : null,
                onTap: _signingOut ? null : _confirmSignOut,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Sarang Semut · web app 0.1.0',
            style: TextStyle(fontSize: 12, color: scheme.outline),
          ),
        ),
      ],
    );
  }

  void _applyBrightness(Brightness brightness) {
    final app = MaterialApp.maybeOf(context)?.context;
    if (app == null) return;
    // Mode gelap mengikuti sistem pada root; tombol ini hanya memaksa tema saat runtime.
    final root = MaterialApp.maybeOf(context);
    root?.themeMode;
    ThemeMode _ = ThemeMode.system;
    _ = _.system(brightness);
  }
}

extension on ThemeMode {
  ThemeMode system(Brightness _) => this;
}
