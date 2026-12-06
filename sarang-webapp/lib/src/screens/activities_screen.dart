import 'dart:convert';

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

  bool get _canManageTemplates {
    final role = AppScope.of(context).user?.role ?? '';
    return role == 'ratu' || role == 'admin';
  }

  static String _rupiah(num value) {
    final s = value.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp ${buf.toString()}';
  }

  Future<void> _openTemplates() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final templates = await AppScope.of(context).api.sarangProjectTemplates();
      if (!mounted) return;
      if (templates.isEmpty) {
        messenger.showSnackBar(const SnackBar(content: Text('Belum ada template project.')));
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Template project'),
          content: SizedBox(
            width: 680,
            height: 520,
            child: ListView.separated(
              itemCount: templates.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final t = templates[i];
                final tasks = (t['tasks'] as List? ?? const []).whereType<Map>().toList();
                final milestones = (t['milestones'] as List? ?? const []).whereType<Map>().toList();
                return ExpansionTile(
                  leading: const Icon(Icons.assignment_outlined),
                  title: Text('${t['name'] ?? ''}'),
                  subtitle: Text('${tasks.length} task · ${milestones.length} milestone · RAB ${_rupiah((t['rab_total'] as num?) ?? 0)}'),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (milestones.isNotEmpty) ...[
                      const Text('Milestone', style: TextStyle(fontWeight: FontWeight.bold)),
                      for (final m in milestones)
                        ListTile(dense: true, leading: const Icon(Icons.flag_outlined, size: 18), title: Text('${m['name'] ?? ''}'), subtitle: Text('${m['deadline'] ?? ''}')),
                    ],
                    if (tasks.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text('Task', style: TextStyle(fontWeight: FontWeight.bold)),
                      for (final task in tasks)
                        ListTile(dense: true, leading: const Icon(Icons.check_circle_outline, size: 18), title: Text('${task['name'] ?? ''}'), subtitle: Text('${task['allocated_hours'] ?? 0} jam')),
                    ],
                    if ((t['rab_lines'] as List? ?? const []).isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text('RAB', style: TextStyle(fontWeight: FontWeight.bold)),
                      for (final line in (t['rab_lines'] as List).whereType<Map>())
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.payments_outlined, size: 18),
                          title: Text('${line['name'] ?? ''}'),
                          trailing: Text(_rupiah((line['planned_amount'] as num?) ?? 0)),
                        ),
                    ],
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _editTemplate(t),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Ubah'),
                          ),
                          FilledButton.icon(
                        onPressed: () async {
                          final created = await _createFromTemplate(t, ctx);
                          if (created && ctx.mounted) Navigator.of(ctx).pop();
                        },
                        icon: const Icon(Icons.add_task, size: 18),
                        label: const Text('Buat project'),
                      ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup'))],
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal memuat template: $e')));
    }
  }

  Future<bool> _createFromTemplate(Map<String, dynamic> template, BuildContext ctx) async {
    final messenger = ScaffoldMessenger.of(context);
    final api = AppScope.of(context).api;
    if (!ctx.mounted) return false;
    final nameCtrl = TextEditingController(text: '${template['name'] ?? ''}'.replaceFirst('Canapena — ', ''));
    final name = await showDialog<String>(
      context: ctx,
      builder: (dctx) => AlertDialog(
        title: const Text('Buat project dari template'),
        content: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama project')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dctx, nameCtrl.text.trim()), child: const Text('Buat')),
        ],
      ),
    );
    nameCtrl.dispose();
    if (name == null || name.isEmpty) return false;
    try {
      final project = await api.createProjectFromTemplate('${template['id']}', name: name);
      // Daftarkan proyek ke website koloni agar bisa tampil sebagai crowdfunding.
      try {
        final websites = await api.websites();
        if (websites.isNotEmpty) {
          final website = websites.first;
          await api.saveProjectActivity(data: {
            'title': project['name'] ?? name,
            'description': '${template['description'] ?? ''}',
            'project_type': 'crowdfunding',
            'colony_code': '${website.data['colony_code'] ?? ''}',
            'website_id': website.id,
            'template_id': '${template['id']}',
            'odoo_project_id': '${project['id']}',
            'budget_total': (template['rab_total'] as num?) ?? 0,
            'funding_target': (template['rab_total'] as num?) ?? 0,
            'funding_raised': 0,
            'rab_json': jsonEncode(template['rab_lines'] ?? const []),
            'status': 'draft',
            'is_published': false,
          });
        }
      } catch (_) {
        // Project Odoo tetap dibuat walau pendaftaran website gagal.
      }
      messenger.showSnackBar(SnackBar(content: Text('Project dibuat: ${project['name'] ?? name}')));
      return true;
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal membuat project: $e')));
      return false;
    }
  }

  Future<void> _editTemplate(Map<String, dynamic> template) async {
    final messenger = ScaffoldMessenger.of(context);
    final api = AppScope.of(context).api;
    final nameCtrl = TextEditingController(text: '${template['name'] ?? ''}');
    final descCtrl = TextEditingController(text: '${template['description'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('Ubah template project'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama template')),
            TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Deskripsi')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) {
      nameCtrl.dispose();
      descCtrl.dispose();
      return;
    }
    try {
      await api.updateProjectTemplate('${template['id']}', name: nameCtrl.text.trim(), description: descCtrl.text.trim());
      messenger.showSnackBar(const SnackBar(content: Text('Template diperbarui.')));
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal memperbarui template: $e')));
    } finally {
      nameCtrl.dispose();
      descCtrl.dispose();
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
              if (_canManageTemplates)
                OutlinedButton.icon(
                  onPressed: _loading ? null : _openTemplates,
                  icon: const Icon(Icons.library_books_outlined, size: 18),
                  label: const Text('Template'),
                ),
              const SizedBox(width: 8),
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
