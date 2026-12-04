import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';

/// Menu **Live Console**.
///
/// Tampilan: konsol perintah dengan tiga tombol aksi (pesan, gift, produk) dan
/// feed perintah terbaru. Fungsi: setiap aksi masuk antrean cermin D1 koleksi
/// `live_console` agar dibaca pengendali teater saat sesi live; status perintah
/// bisa ditandai selesai atau dibatalkan, dan bisa dihapus.
class LiveConsoleMenuScreen extends StatefulWidget {
  const LiveConsoleMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<LiveConsoleMenuScreen> createState() => _LiveConsoleMenuScreenState();
}

class _LiveConsoleMenuScreenState extends State<LiveConsoleMenuScreen> {
  final TextEditingController _command = TextEditingController();
  final TextEditingController _coins = TextEditingController(text: '10');
  List<LocalRecord> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _command.dispose();
    _coins.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('live_console');
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on ApiProblem catch (problem) {
      if (!mounted) return;
      setState(() {
        _error = problem.message;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat konsol live: $error';
        _loading = false;
      });
    }
  }

  Future<void> _send(String kind) async {
    final text = _command.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tulis ${kind == 'gift' ? 'nama gift' : kind == 'produk' ? 'nama produk' : 'pesan'} dulu.')),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final coins = double.tryParse(_coins.text.trim()) ?? 0;
    try {
      await AppScope.of(context).saveRecord('live_console', data: {
        'name': kind == 'gift' ? 'Gift' : kind == 'produk' ? 'Produk' : 'Pesan',
        'description': text,
        'amount': kind == 'gift' ? coins : 0,
        'status': 'baru',
        'updated': DateTime.now().toIso8601String(),
      });
      _command.clear();
      await _load();
      messenger.showSnackBar(SnackBar(content: Text('${kind == 'gift' ? 'Gift' : kind == 'produk' ? 'Produk' : 'Pesan'} masuk antrean konsol.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengirim perintah: $error')));
    }
  }

  Future<void> _setStatus(LocalRecord record, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('live_console', id: record.id, data: {
        ...record.data,
        'status': status,
        'updated': DateTime.now().toIso8601String(),
      });
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengubah status: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus perintah: $error')));
    }
  }

  int get _pendingCount => _items.where((record) => recordText(record.data, 'status') == 'baru').length;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.menu.label, style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          '${widget.menu.subtitle} · $_pendingCount menunggu',
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Muat ulang',
                    onPressed: _loading ? null : _load,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _command,
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send('pesan'),
                decoration: const InputDecoration(
                  labelText: 'Perintah untuk teater',
                  hintText: 'Contoh: tampilkan parfum melati di panggung',
                  prefixIcon: Icon(Icons.terminal),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  SizedBox(
                    width: 108,
                    child: TextField(
                      controller: _coins,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Koin gift', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _loading ? null : () => _send('pesan'),
                          icon: const Icon(Icons.chat_bubble_outline, size: 18),
                          label: const Text('Pesan'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _loading ? null : () => _send('produk'),
                          icon: const Icon(Icons.inventory_2_outlined, size: 18),
                          label: const Text('Produk'),
                        ),
                        FilledButton.icon(
                          onPressed: _loading ? null : () => _send('gift'),
                          icon: const Icon(Icons.card_giftcard, size: 18),
                          label: const Text('Gift'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _body() {
    if (_loading) return const LoadingView();
    final error = _error;
    if (error != null) return ErrorView(message: error, onRetry: _load);
    if (_items.isEmpty) {
      return EmptyView(
        message: 'Antrean konsol kosong.\nKirim pesan, produk, atau gift untuk memulai sesi live.',
        icon: Icons.terminal,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final record = _items[index];
          final scheme = Theme.of(context).colorScheme;
          final status = recordText(record.data, 'status');
          final kind = recordText(record.data, 'name');
          final icon = switch (kind.toLowerCase()) {
            'gift' => Icons.card_giftcard,
            'produk' => Icons.inventory_2_outlined,
            _ => Icons.chat_bubble_outline,
          };
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: scheme.tertiaryContainer,
                foregroundColor: scheme.onTertiaryContainer,
                child: Icon(icon, size: 20),
              ),
              title: Text(recordText(record.data, 'description').isEmpty ? kind : recordText(record.data, 'description')),
              subtitle: Text(
                [
                  kind,
                  if (recordNumber(record.data, 'amount') != null && recordNumber(record.data, 'amount')! > 0)
                    '${recordNumber(record.data, 'amount')!.toStringAsFixed(0)} koin',
                  statusLabel(status),
                  formatRelative(record.updatedAt),
                ].join(' · '),
              ),
              isThreeLine: false,
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'selesai') _setStatus(record, 'selesai');
                  if (value == 'batal') _setStatus(record, 'batal');
                  if (value == 'baru') _setStatus(record, 'baru');
                  if (value == 'hapus') _delete(record);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'selesai', child: Text('Tandai selesai')),
                  PopupMenuItem(value: 'batal', child: Text('Batalkan')),
                  PopupMenuItem(value: 'baru', child: Text('Antrekan ulang')),
                  PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
