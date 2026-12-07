import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/record_form_dialog.dart';
import '../widgets/status_views.dart';

/// Menu **Tiket Kereta**.
///
/// Tampilan: daftar rute kereta & estimasi harga (rute, operator, kelas,
/// jadwal, harga, ketersediaan) dengan filter status. Fungsi: catat rute
/// baru, tandai tersedia/habis/batal, ubah, dan hapus; data masuk koleksi
/// `tiket_kereta` dan tersinkron ke Odoo.
class TiketKeretaMenuScreen extends StatefulWidget {
  const TiketKeretaMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<TiketKeretaMenuScreen> createState() => _TiketKeretaMenuScreenState();
}

class _TiketKeretaMenuScreenState extends State<TiketKeretaMenuScreen> {
  static const List<MenuFormField> _fields = [
    MenuFormField(
      key: 'name',
      label: 'Rute kereta',
      required: true,
      icon: Icons.confirmation_number_outlined,
      hint: 'mis. Jember – Surabaya',
    ),
    MenuFormField(key: 'operator', label: 'Operator / kereta', icon: Icons.train_outlined, hint: 'mis. KAI, Mutiara Timur'),
    MenuFormField(key: 'class', label: 'Kelas', icon: Icons.chair_outlined, hint: 'mis. Eksekutif, Ekonomi'),
    MenuFormField(key: 'schedule', label: 'Jadwal', icon: Icons.schedule_outlined, hint: 'mis. 08.30'),
    MenuFormField(key: 'amount', label: 'Estimasi harga (Rp)', numeric: true, icon: Icons.payments_outlined),
    MenuFormField(key: 'description', label: 'Catatan', multiline: true),
  ];

  static const List<MenuFormStatus> _formStatuses = [
    MenuFormStatus('tersedia', 'Tersedia'),
    MenuFormStatus('habis', 'Habis'),
    MenuFormStatus('batal', 'Batal'),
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
    return status.isEmpty ? 'tersedia' : status;
  }

  static String statusText(String status) => switch (status) {
        'tersedia' => 'Tersedia',
        'habis' => 'Habis',
        'batal' => 'Batal',
        _ => statusLabel(status),
      };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('tiket_kereta');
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
        _error = 'Gagal memuat tiket kereta: $error';
        _loading = false;
      });
    }
  }

  Future<void> _openForm({LocalRecord? record}) async {
    final data = await showMenuForm(
      context,
      title: record == null ? 'Rute kereta baru' : 'Ubah rute kereta',
      fields: _fields,
      statuses: _formStatuses,
      initial: record?.data ?? const {},
    );
    if (data == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('tiket_kereta', id: record?.id, data: {...record?.data ?? const {}, ...data});
      await _load();
      messenger.showSnackBar(const SnackBar(content: Text('Rute kereta tersimpan.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan rute: $error')));
    }
  }

  Future<void> _setStatus(LocalRecord record, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('tiket_kereta', id: record.id, data: {
        ...record.data,
        'status': status,
        'updated': DateTime.now().toIso8601String(),
      });
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengubah status rute: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus rute: $error')));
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
          (label: 'Operator', value: recordText(record.data, 'operator')),
          (label: 'Kelas', value: recordText(record.data, 'class')),
          (label: 'Jadwal', value: recordText(record.data, 'schedule')),
          (label: 'Harga', value: recordAmountLabel(record.data)),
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
                    if (status != 'tersedia')
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'tersedia');
                        },
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Tersedia'),
                      ),
                    if (status != 'habis')
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'habis');
                        },
                        icon: const Icon(Icons.remove_circle_outline, size: 18),
                        label: const Text('Tandai habis'),
                      ),
                    if (status != 'batal')
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'batal');
                        },
                        icon: const Icon(Icons.cancel_outlined, size: 18),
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

  List<String> get _filters => const ['Semua', 'Tersedia', 'Habis', 'Batal'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filterValue = _filter.toLowerCase();
    final visible = _items
        .where((record) => filterValue == 'semua' || statusOf(record) == filterValue)
        .toList();
    final available = _items.where((record) => statusOf(record) == 'tersedia').length;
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
                          _loading ? 'memuat…' : '${_items.length} rute · $available tersedia',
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
                    label: const Text('Rute'),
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
        message: _items.isEmpty
            ? 'Belum ada rute kereta.\\nCatat rute pertama — data tersimpan di situs dan terkirim ke Odoo saat hidup.'
            : 'Tidak ada rute berstatus ${_filter.toLowerCase()}.',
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
        itemBuilder: (context, index) => _TrainCard(record: visible[index], onTap: () => _open(visible[index])),
      ),
    );
  }
}

class _TrainCard extends StatelessWidget {
  const _TrainCard({required this.record, required this.onTap});

  final LocalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = _TiketKeretaMenuScreenState.statusOf(record);
    final operator = recordText(record.data, 'operator');
    final schedule = recordText(record.data, 'schedule');
    final trainingClass = recordText(record.data, 'class');
    final color = switch (status) {
      'tersedia' => scheme.tertiary,
      'habis' => scheme.error,
      _ => scheme.outline,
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
                child: const Icon(Icons.confirmation_number_outlined, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.title, style: Theme.of(context).textTheme.titleSmall),
                    if (operator.isNotEmpty || schedule.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          [
                            if (operator.isNotEmpty) operator,
                            if (schedule.isNotEmpty) schedule,
                          ].join(' · '),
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
                        if (trainingClass.isNotEmpty)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(trainingClass, style: const TextStyle(fontSize: 11)),
                          ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            _TiketKeretaMenuScreenState.statusText(status),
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
