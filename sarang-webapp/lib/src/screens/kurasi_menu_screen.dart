import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/record_form_dialog.dart';
import '../widgets/status_views.dart';

/// Menu **Kurasi Katalog**.
///
/// Tampilan: daftar catatan pindah produk antar katalog (asal → tujuan,
/// status, waktu) dan penghitung produk katalog. Fungsi: pilih produk dari
/// Katalog Koloni lalu catat pemindahannya, selesaikan/batalkan catatan,
/// ubah, dan hapus. Semua masuk koleksi `kurasi` dan tersinkron ke Odoo.
class KurasiMenuScreen extends StatefulWidget {
  const KurasiMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<KurasiMenuScreen> createState() => _KurasiMenuScreenState();
}

class _KurasiMenuScreenState extends State<KurasiMenuScreen> {
  static const List<MenuFormField> _fields = [
    MenuFormField(
      key: 'name',
      label: 'Produk / catatan',
      required: true,
      icon: Icons.inventory_2_outlined,
    ),
    MenuFormField(key: 'from', label: 'Dari katalog', required: true, hint: 'mis. Katalog Koloni'),
    MenuFormField(key: 'to', label: 'Ke katalog', required: true, hint: 'mis. Katalog Jastip'),
    MenuFormField(key: 'description', label: 'Keterangan', multiline: true),
  ];

  static const List<MenuFormStatus> _formStatuses = [
    MenuFormStatus('draf', 'Draf'),
    MenuFormStatus('selesai', 'Selesai'),
    MenuFormStatus('batal', 'Batal'),
  ];

  List<LocalRecord> _moves = const [];
  List<LocalRecord> _products = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'Semua';

  @override
  void initState() {
    super.initState();
    _load();
  }

  static String statusOf(LocalRecord record) {
    final status = recordText(record.data, 'status').toLowerCase();
    return status.isEmpty ? 'draf' : status;
  }

  static String statusText(String status) => switch (status) {
        'draf' => 'Draf',
        'selesai' => 'Selesai',
        'batal' => 'Batal',
        _ => statusLabel(status),
      };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = AppScope.of(context);
      final results = await Future.wait([
        state.loadRecords('kurasi'),
        state.loadRecords('katalog'),
      ]);
      if (!mounted) return;
      setState(() {
        _moves = results[0];
        _products = results[1];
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
        _error = 'Gagal memuat kurasi: $error';
        _loading = false;
      });
    }
  }

  Future<void> _openForm({LocalRecord? record, Map<String, dynamic> initial = const {}}) async {
    final data = await showMenuForm(
      context,
      title: record == null ? 'Catatan kurasi baru' : 'Ubah catatan kurasi',
      fields: _fields,
      statuses: _formStatuses,
      initial: record == null ? initial : record.data,
    );
    if (data == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('kurasi', id: record?.id, data: {...record?.data ?? const {}, ...data});
      await _load();
      messenger.showSnackBar(const SnackBar(content: Text('Catatan kurasi tersimpan.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan catatan: $error')));
    }
  }

  Future<void> _pickProduct() async {
    if (_products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Katalog masih kosong — tambah produk di Katalog Koloni.')),
      );
      return;
    }
    final sheetScheme = Theme.of(context).colorScheme;
    final product = await showModalBottomSheet<LocalRecord>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 460),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Text('Pilih produk untuk dipindah', style: Theme.of(sheetContext).textTheme.titleSmall),
              ),
              for (final record in _products)
                ListTile(
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text(record.title),
                  subtitle: Text(
                    [
                      recordAmountLabel(record.data),
                      recordText(record.data, 'category'),
                    ].where((text) => text.isNotEmpty).join(' · '),
                    style: TextStyle(fontSize: 12, color: sheetScheme.onSurfaceVariant),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(record),
                ),
            ],
          ),
        ),
      ),
    );
    if (product == null || !mounted) return;
    await _openForm(initial: {
      'name': product.title,
      'from': 'Katalog Koloni',
      'description': recordText(product.data, 'description'),
    });
  }

  Future<void> _setStatus(LocalRecord record, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('kurasi', id: record.id, data: {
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
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus catatan: $error')));
    }
  }

  void _open(LocalRecord record) {
    final status = statusOf(record);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final from = recordText(record.data, 'from');
        final to = recordText(record.data, 'to');
        final description = recordText(record.data, 'description');
        final rows = <({String label, String value})>[
          (label: 'Dari', value: from),
          (label: 'Ke', value: to),
          (label: 'Status', value: statusText(status)),
          (label: 'Keterangan', value: description),
          (label: 'Sinkron Odoo', value: record.odooId == null ? 'Belum terkirim' : 'ID ${record.odooId}'),
          (label: 'Diperbarui', value: formatDate(record.updatedAt)),
        ];
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(record.title, style: Theme.of(sheetContext).textTheme.titleLarge),
                const SizedBox(height: 14),
                for (final row in rows)
                  if (row.value.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 110,
                            child: Text(row.label, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                          ),
                          Expanded(child: Text(row.value, style: const TextStyle(fontSize: 13))),
                        ],
                      ),
                    ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (status != 'selesai')
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'selesai');
                        },
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Selesaikan'),
                      ),
                    if (status != 'batal')
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'batal');
                        },
                        icon: const Icon(Icons.block_outlined, size: 18),
                        label: const Text('Batalkan'),
                      ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _openForm(record: record);
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Ubah'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _delete(record);
                      },
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<String> get _filters => const ['Semua', 'Draf', 'Selesai', 'Batal'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filterValue = _filter.toLowerCase();
    final visible = _moves
        .where((record) => filterValue == 'semua' || statusOf(record) == filterValue)
        .toList();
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
                          _loading
                              ? 'memuat…'
                              : '${_moves.length} catatan · ${_products.length} produk katalog',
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
                  FilledButton.icon(
                    onPressed: _loading ? null : () => _openForm(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Catat'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _loading ? null : _pickProduct,
                      icon: const Icon(Icons.swap_horiz, size: 18),
                      label: const Text('Pindah produk'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _loading ? null : _pickProduct,
                      icon: const Icon(Icons.inventory_2_outlined, size: 18),
                      label: const Text('Pilih dari katalog'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final filter in _filters)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: _filter == filter,
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(child: _body(visible)),
      ],
    );
  }

  Widget _body(List<LocalRecord> visible) {
    if (_loading) return const LoadingView();
    final error = _error;
    if (error != null) return ErrorView(message: error, onRetry: _load);
    if (visible.isEmpty) {
      return EmptyView(
        message: _moves.isEmpty
            ? 'Belum ada catatan kurasi.\nPilih produk dari katalog lalu catat pemindahannya — data tersimpan di situs dan terkirim ke Odoo saat hidup.'
            : 'Tidak ada catatan dengan status ${_filter.toLowerCase()}.',
        icon: _moves.isEmpty ? menuIcon(widget.menu.icon) : Icons.filter_alt_off_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _MoveCard(record: visible[index], onTap: () => _open(visible[index])),
      ),
    );
  }
}

class _MoveCard extends StatelessWidget {
  const _MoveCard({required this.record, required this.onTap});

  final LocalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = _KurasiMenuScreenState.statusOf(record);
    final from = recordText(record.data, 'from');
    final to = recordText(record.data, 'to');
    final color = switch (status) {
      'selesai' => scheme.tertiary,
      'batal' => scheme.error,
      _ => scheme.primary,
    };
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.14),
                foregroundColor: color,
                child: const Icon(Icons.swap_horiz, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.title, style: Theme.of(context).textTheme.titleSmall),
                    if (from.isNotEmpty || to.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          '${from.isEmpty ? '?' : from} → ${to.isEmpty ? '?' : to}',
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Chip(
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(color: color.withValues(alpha: 0.4)),
                          label: Text(
                            _KurasiMenuScreenState.statusText(status),
                            style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          formatRelative(record.updatedAt),
                          style: TextStyle(fontSize: 11, color: scheme.outline),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (record.dirty)
                Tooltip(
                  message: 'Belum tersinkron ke Odoo',
                  child: Icon(Icons.cloud_upload_outlined, size: 18, color: scheme.tertiary),
                ),
              Icon(Icons.chevron_right, color: scheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}
