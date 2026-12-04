import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/status_views.dart';

/// Menu **QR Namlah** dan **Pindai QR**.
///
/// - `qr`: daftar kode QR koloni; buat kode baru, salin ke clipboard, dan
///   aktif/nonaktifkan. Kode disimpan di cermin D1 koleksi `qr`.
/// - `pindai_qr`: periksa kode yang dimasukkan terhadap kode `qr` dan serial
///   `tracing` (kamera tidak dipakai; kode ditempel/diketik dari stiker).
class QrMenuScreen extends StatefulWidget {
  const QrMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<QrMenuScreen> createState() => _QrMenuScreenState();
}

class _QrMenuScreenState extends State<QrMenuScreen> {
  final TextEditingController _code = TextEditingController();
  List<LocalRecord> _codes = const [];
  List<LocalRecord> _tracing = const [];
  bool _loading = true;
  String? _error;
  String? _checked;
  bool _checking = false;

  bool get _scanMode => widget.menu.key == 'pindai_qr';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = AppScope.of(context);
      final codes = await state.loadRecords('qr');
      final tracing = _scanMode ? await state.loadRecords('tracing') : const <LocalRecord>[];
      if (!mounted) return;
      setState(() {
        _codes = codes;
        _tracing = tracing;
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
        _error = 'Gagal memuat kode QR: $error';
        _loading = false;
      });
    }
  }

  static String _newCode() {
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase();
    final tail = (DateTime.now().microsecond % 1296).toRadixString(36).toUpperCase().padLeft(2, '0');
    return 'SRG-$stamp$tail';
  }

  Future<void> _create() async {
    final name = await _askName();
    if (name == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('qr', data: {
        'name': name,
        'code': _newCode(),
        'status': 'aktif',
        'description': 'Stiker QR ${widget.menu.label}',
        'updated': DateTime.now().toIso8601String(),
      });
      await _load();
      messenger.showSnackBar(const SnackBar(content: Text('Kode QR baru dibuat.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal membuat kode QR: $error')));
    }
  }

  Future<String?> _askName() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kode QR baru'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama / pemilik kode'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              Navigator.of(dialogContext).pop(name);
            },
            child: const Text('Buat'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _copy(LocalRecord record) async {
    final code = recordText(record.data, 'code');
    final messenger = ScaffoldMessenger.of(context);
    if (code.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: code));
    messenger.showSnackBar(SnackBar(content: Text('Kode disalin: $code')));
  }

  Future<void> _toggle(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    final active = recordText(record.data, 'status').toLowerCase() == 'aktif';
    try {
      await AppScope.of(context).saveRecord('qr', id: record.id, data: {
        ...record.data,
        'status': active ? 'nonaktif' : 'aktif',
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
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus kode: $error')));
    }
  }

  Future<void> _check() async {
    final query = _code.text.trim().toLowerCase();
    if (query.isEmpty) return;
    setState(() {
      _checking = true;
      _checked = query;
    });
    if (_tracing.isEmpty) await _load();
    if (!mounted) return;
    setState(() => _checking = false);
  }

  List<LocalRecord> get _matches {
    final query = _checked;
    if (query == null) return const [];
    final found = <LocalRecord>[];
    for (final record in [..._codes, ..._tracing]) {
      if (recordText(record.data, 'code').toLowerCase() == query) found.add(record);
    }
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    child: Icon(menuIcon(widget.menu.icon)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.menu.label, style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          _scanMode
                              ? 'Periksa kode stiker terhadap cermin QR & tracing'
                              : '${widget.menu.subtitle} · ${_codes.length} kode',
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (!_scanMode)
                    FilledButton.icon(
                      onPressed: _loading ? null : _create,
                      icon: const Icon(Icons.qr_code_2, size: 18),
                      label: const Text('Kode'),
                    ),
                ],
              ),
              if (_scanMode) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _code,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _check(),
                        decoration: const InputDecoration(
                          labelText: 'Kode QR / serial',
                          prefixIcon: Icon(Icons.qr_code_scanner),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: _checking ? null : _check,
                      child: _checking
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Periksa'),
                    ),
                  ],
                ),
              ],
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
    if (_scanMode) return _scanBody();
    if (_codes.isEmpty) {
      return EmptyView(
        message: 'Belum ada kode QR.\nBuat kode untuk stiker produk koloni.',
        icon: menuIcon(widget.menu.icon),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _codes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final record = _codes[index];
          final code = recordText(record.data, 'code');
          final active = recordText(record.data, 'status').toLowerCase() == 'aktif';
          return Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.qr_code_2, size: 20)),
              title: Text(record.title),
              subtitle: Text(code.isEmpty ? recordText(record.data, 'description') : code),
              trailing: Wrap(
                spacing: 2,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(active ? 'Aktif' : 'Nonaktif', style: const TextStyle(fontSize: 11)),
                  ),
                  IconButton(
                    tooltip: 'Salin kode',
                    onPressed: () => _copy(record),
                    icon: const Icon(Icons.copy_outlined, size: 18),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'toggle') _toggle(record);
                      if (value == 'hapus') _delete(record);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'toggle', child: Text(active ? 'Nonaktifkan' : 'Aktifkan')),
                      const PopupMenuItem(value: 'hapus', child: Text('Hapus kode')),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _scanBody() {
    final query = _checked;
    if (query == null) {
      return const EmptyView(
        message: 'Tempel atau ketik kode QR / serial produk dari stiker, lalu tekan Periksa.\n'
            'Pemeriksaan memakai cermin kode QR dan tracing di situs.',
        icon: Icons.qr_code_scanner,
      );
    }
    final matches = _matches;
    if (matches.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: ListTile(
              leading: Icon(Icons.error_outline, color: Theme.of(context).colorScheme.onErrorContainer),
              title: const Text('Kode tidak ditemukan'),
              subtitle: SelectableText(query),
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: matches.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final record = matches[index];
        final scheme = Theme.of(context).colorScheme;
        return Card(
          child: ListTile(
            leading: Icon(Icons.verified_outlined, color: scheme.primary),
            title: Text(record.title),
            subtitle: Text(
              [
                record.collection == 'tracing' ? 'Serial tracing' : 'Kode QR',
                recordText(record.data, 'owner'),
                statusLabel(recordText(record.data, 'status')),
              ].where((part) => part.isNotEmpty).join(' · '),
            ),
            trailing: IconButton(
              tooltip: 'Salin kode',
              onPressed: () => _copy(record),
              icon: const Icon(Icons.copy_outlined, size: 18),
            ),
          ),
        );
      },
    );
  }
}
