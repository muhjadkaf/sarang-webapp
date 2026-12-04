import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/record_form_dialog.dart';
import '../widgets/status_views.dart';

/// Menu **Paket**.
///
/// Tampilan: daftar antaran kurir koloni (nama paket, kurir, tujuan, ongkir)
/// dengan filter status dan hitungan per status. Fungsi: catat paket baru,
/// majukan status (baru → dikirim → selesai/gagal), ubah, dan hapus; data
/// masuk koleksi `paket` dan tersinkron ke Odoo.
class PaketMenuScreen extends StatefulWidget {
  const PaketMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<PaketMenuScreen> createState() => _PaketMenuScreenState();
}

class _PaketMenuScreenState extends State<PaketMenuScreen> {
  static const List<MenuFormField> _fields = [
    MenuFormField(key: 'name', label: 'Nama paket / isi', required: true, icon: Icons.inventory_2_outlined),
    MenuFormField(key: 'courier', label: 'Kurir', icon: Icons.two_wheeler_outlined),
    MenuFormField(key: 'place', label: 'Tujuan', icon: Icons.place_outlined),
    MenuFormField(key: 'amount', label: 'Ongkir (Rp)', numeric: true, icon: Icons.payments_outlined),
    MenuFormField(key: 'description', label: 'Catatan', multiline: true),
  ];

  static const List<MenuFormStatus> _formStatuses = [
    MenuFormStatus('baru', 'Baru'),
    MenuFormStatus('dikirim', 'Dikirim'),
    MenuFormStatus('selesai', 'Selesai'),
    MenuFormStatus('gagal', 'Gagal'),
  ];

  List<LocalRecord> _items = const [];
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
    return status.isEmpty ? 'baru' : status;
  }

  static String statusText(String status) => switch (status) {
        'baru' => 'Baru',
        'dikirim' => 'Dikirim',
        'selesai' => 'Selesai',
        'gagal' => 'Gagal',
        _ => statusLabel(status),
      };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('paket');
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
        _error = 'Gagal memuat paket: $error';
        _loading = false;
      });
    }
  }

  Future<void> _openForm({LocalRecord? record}) async {
    final data = await showMenuForm(
      context,
      title: record == null ? 'Paket baru' : 'Ubah paket',
      fields: _fields,
      statuses: _formStatuses,
      initial: record?.data ?? const {},
    );
    if (data == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('paket', id: record?.id, data: {...record?.data ?? const {}, ...data});
      await _load();
      messenger.showSnackBar(const SnackBar(content: Text('Paket tersimpan.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan paket: $error')));
    }
  }

  Future<void> _setStatus(LocalRecord record, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('paket', id: record.id, data: {
        ...record.data,
        'status': status,
        'updated': DateTime.now().toIso8601String(),
      });
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengubah status paket: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus paket: $error')));
    }
  }

  void _open(LocalRecord record) {
    final status = statusOf(record);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final rows = <({String label, String value})>[
          (label: 'Kurir', value: recordText(record.data, 'courier')),
          (label: 'Tujuan', value: recordText(record.data, 'place')),
          (label: 'Ongkir', value: recordAmountLabel(record.data)),
          (label: 'Status', value: statusText(status)),
          (label: 'Catatan', value: recordText(record.data, 'description')),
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
                    if (status == 'baru')
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'dikirim');
                        },
                        icon: const Icon(Icons.local_shipping_outlined, size: 18),
                        label: const Text('Kirim'),
                      ),
                    if (status == 'dikirim')
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'selesai');
                        },
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Selesai'),
                      ),
                    if (status == 'baru' || status == 'dikirim')
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'gagal');
                        },
                        icon: const Icon(Icons.report_gmailerrorred, size: 18),
                        label: const Text('Gagal'),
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filterValue = _filter.toLowerCase();
    final visible = _items
        .where((record) => filterValue == 'semua' || statusOf(record) == filterValue)
        .toList();
    final counts = {
      for (final status in const ['baru', 'dikirim', 'selesai', 'gagal'])
        status: _items.where((record) => statusOf(record) == status).length,
    };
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
                              : '${counts['baru']} baru · ${counts['dikirim']} dikirim · ${counts['selesai']} selesai',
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
                    label: const Text('Paket'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final filter in const ['Semua', 'Baru', 'Dikirim', 'Selesai', 'Gagal'])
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
        message: _items.isEmpty
            ? 'Belum ada paket.\nCatat antaran pertama — data tersimpan di situs dan terkirim ke Odoo saat hidup.'
            : 'Tidak ada paket dengan status ${_filter.toLowerCase()}.',
        icon: _items.isEmpty ? menuIcon(widget.menu.icon) : Icons.filter_alt_off_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _PackageCard(record: visible[index], onTap: () => _open(visible[index])),
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({required this.record, required this.onTap});

  final LocalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = _PaketMenuScreenState.statusOf(record);
    final courier = recordText(record.data, 'courier');
    final place = recordText(record.data, 'place');
    final color = switch (status) {
      'selesai' => scheme.tertiary,
      'gagal' => scheme.error,
      'dikirim' => scheme.secondary,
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
                radius: 20,
                backgroundColor: color.withValues(alpha: 0.14),
                foregroundColor: color,
                child: const Icon(Icons.local_shipping_outlined, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.title, style: Theme.of(context).textTheme.titleSmall),
                    if (courier.isNotEmpty || place.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          [
                            if (courier.isNotEmpty) courier,
                            if (place.isNotEmpty) '→ $place',
                          ].join(' '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          recordAmountLabel(record.data),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: scheme.primary),
                        ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            _PaketMenuScreenState.statusText(status),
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
