import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';
import 'collection_screen.dart';

/// Aktivitas: papan kanban tugas (draf, proses, selesai) di koleksi `aktivitas`.
class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  static const _columns = <({String key, String label})>[
    (key: 'draf', label: 'Draf'),
    (key: 'proses', label: 'Proses'),
    (key: 'selesai', label: 'Selesai'),
  ];

  List<LocalRecord> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = AppScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await state.loadRecords('aktivitas');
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
        _error = 'Gagal memuat aktivitas: $error';
        _loading = false;
      });
    }
  }

  List<LocalRecord> _inColumn(String key) => _items
      .where((record) {
        final status = recordText(record.data, 'status');
        return (status.isEmpty ? 'draf' : status) == key;
      })
      .toList();

  Future<void> _create() async {
    final data = await showRecordForm(context, title: 'Tambah tugas');
    if (data == null || !mounted) return;
    try {
      await AppScope.of(context).saveRecord('aktivitas', data: {...data, 'status': 'draf'});
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan tugas: $error')));
    }
  }

  Future<void> _move(LocalRecord record, String status) async {
    try {
      await AppScope.of(context).saveRecord('aktivitas', id: record.id, data: {...record.data, 'status': status});
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memindah tugas: $error')));
    }
  }

  Future<void> _edit(LocalRecord record) async {
    final data = await showRecordForm(context, record: record, title: 'Ubah tugas');
    if (data == null || !mounted) return;
    try {
      await AppScope.of(context).saveRecord('aktivitas', id: record.id, data: {...record.data, ...data});
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan tugas: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus tugas: $error')));
    }
  }

  void _open(LocalRecord record) {
    showRecordDetail(
      context,
      record,
      onEdit: () => _edit(record),
      onDelete: () => _delete(record),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Icon(Icons.view_kanban_outlined, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Aktivitas koloni', style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      '${_items.length} tugas · kanban tersimpan di situs',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _loading ? null : _create,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tugas'),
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
      return const EmptyView(
        message: 'Papan masih kosong.\nTambahkan tugas pertama untuk koloni.',
        icon: Icons.view_kanban_outlined,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: constraints.maxHeight > 0 ? constraints.maxHeight - 32 : 420,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final column in _columns)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _KanbanColumn(
                      label: column.label,
                      records: _inColumn(column.key),
                      onOpen: _open,
                      onMove: (record, status) => _move(record, status),
                      onDelete: _delete,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  const _KanbanColumn({
    required this.label,
    required this.records,
    required this.onOpen,
    required this.onMove,
    required this.onDelete,
  });

  final String label;
  final List<LocalRecord> records;
  final void Function(LocalRecord record) onOpen;
  final void Function(LocalRecord record, String status) onMove;
  final Future<void> Function(LocalRecord record) onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 300,
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('${records.length}', style: const TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: records.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'Kosong',
                          style: TextStyle(fontSize: 12, color: scheme.outline),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(10),
                      itemCount: records.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final record = records[index];
                        return _TaskCard(
                          record: record,
                          onOpen: () => onOpen(record),
                          onMove: (status) => onMove(record, status),
                          onDelete: () => onDelete(record),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.record, required this.onOpen, required this.onMove, required this.onDelete});

  final LocalRecord record;
  final VoidCallback onOpen;
  final void Function(String status) onMove;
  final Future<void> Function() onDelete;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text('“${record.title}” akan dihapus dari situs dan Odoo.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed == true) await onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final description = recordText(record.data, 'description');
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(record.title, style: Theme.of(context).textTheme.titleSmall),
                  ),
                  SizedBox(
                    height: 26,
                    width: 26,
                    child: PopupMenuButton<String>(
                      tooltip: 'Pindah / hapus',
                      padding: EdgeInsets.zero,
                      iconSize: 18,
                      onSelected: (value) {
                        if (value == 'hapus') {
                          _confirmDelete(context);
                        } else {
                          onMove(value);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'draf', child: Text('Pindah ke Draf')),
                        PopupMenuItem(value: 'proses', child: Text('Pindah ke Proses')),
                        PopupMenuItem(value: 'selesai', child: Text('Pindah ke Selesai')),
                        PopupMenuDivider(),
                        PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                      ],
                    ),
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    formatRelative(record.updatedAt),
                    style: TextStyle(fontSize: 11, color: scheme.outline),
                  ),
                  const Spacer(),
                  if (record.dirty)
                    Icon(Icons.cloud_upload_outlined, size: 15, color: scheme.tertiary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
