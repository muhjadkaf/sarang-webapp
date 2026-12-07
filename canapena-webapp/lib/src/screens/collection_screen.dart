import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/status_views.dart';

/// Layar daftar generik untuk satu menu; data disimpan di cermin D1 lalu
/// disinkronkan ke Odoo saat server hidup.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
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
      final items = await state.loadRecords(widget.menu.key);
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
        _error = 'Gagal memuat data: $error';
        _loading = false;
      });
    }
  }

  Future<void> _create() async {
    final data = await showRecordForm(context, title: 'Tambah ${widget.menu.label}');
    if (data == null || !mounted) return;
    await _save(data: data);
  }

  Future<void> _save({String? id, required Map<String, dynamic> data}) async {
    try {
      await AppScope.of(context).saveRecord(widget.menu.key, id: id, data: data);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $error')));
    }
  }

  Future<void> _edit(LocalRecord record) async {
    final data = await showRecordForm(context, record: record, title: 'Ubah ${widget.menu.label}');
    if (data == null || !mounted) return;
    await _save(id: record.id, data: {...record.data, ...data});
  }

  Future<void> _delete(LocalRecord record) async {
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus: $error')));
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
                      '${widget.menu.subtitle} · ${_loading ? 'memuat…' : '${_items.length} catatan'}',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _loading ? null : _create,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah'),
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
        message: 'Belum ada catatan ${widget.menu.label}.\nData tersimpan di situs walau Odoo mati.',
        icon: menuIcon(widget.menu.icon),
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
          return _RecordCard(record: record, onTap: () => _open(record));
        },
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record, required this.onTap});

  final LocalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final description = recordText(record.data, 'description');
    final status = recordText(record.data, 'status');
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
                radius: 18,
                backgroundColor: scheme.secondaryContainer,
                foregroundColor: scheme.onSecondaryContainer,
                child: Text(
                  record.title.isEmpty ? '?' : record.title.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.title, style: Theme.of(context).textTheme.titleSmall),
                    if (description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          description,
                          maxLines: 2,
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
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(statusLabel(status), style: const TextStyle(fontSize: 11)),
                        ),
                        Text(
                          recordAmountLabel(record.data),
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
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

/// Lembar detail catatan dengan aksi ubah dan hapus.
Future<void> showRecordDetail(
  BuildContext context,
  LocalRecord record, {
  required Future<void> Function() onEdit,
  required Future<void> Function() onDelete,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;
      final rows = <({String label, String value})>[
        (label: 'Judul', value: record.title),
        if (recordText(record.data, 'description').isNotEmpty)
          (label: 'Catatan', value: recordText(record.data, 'description')),
        (label: 'Status', value: statusLabel(recordText(record.data, 'status'))),
        (label: 'Jumlah', value: recordAmountLabel(record.data)),
        if (recordText(record.data, 'place').isNotEmpty)
          (label: 'Tempat', value: recordText(record.data, 'place')),
        (label: 'Diperbarui', value: formatDate(record.updatedAt)),
        (label: 'Sinkron Odoo', value: record.odooId == null ? 'Belum terkirim' : 'ID ${record.odooId}'),
        (label: 'ID lokal', value: record.id),
      ];
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(record.title, style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: 16),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 118,
                        child: Text(row.label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                      ),
                      Expanded(child: SelectableText(row.value, style: const TextStyle(fontSize: 13))),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.of(sheetContext).pop();
                        await onEdit();
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Ubah'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: sheetContext,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Hapus catatan?'),
                            content: const Text('Catatan akan dihapus di situs dan di Odoo saat tersambung.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(dialogContext).pop(false),
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(dialogContext).pop(true),
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true) return;
                        Navigator.of(sheetContext).pop();
                        await onDelete();
                      },
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Hapus'),
                    ),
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

/// Dialog form catatan umum: judul, catatan, status, jumlah, tempat.
Future<Map<String, dynamic>?> showRecordForm(
  BuildContext context, {
  LocalRecord? record,
  String title = 'Catatan',
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => RecordFormDialog(record: record, title: title),
  );
}

class RecordFormDialog extends StatefulWidget {
  const RecordFormDialog({super.key, this.record, this.title = 'Catatan'});

  final LocalRecord? record;
  final String title;

  @override
  State<RecordFormDialog> createState() => _RecordFormDialogState();
}

class _RecordFormDialogState extends State<RecordFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _amount;
  late final TextEditingController _place;
  late String _status;
  String? _error;

  @override
  void initState() {
    super.initState();
    final data = widget.record?.data ?? const <String, dynamic>{};
    _name = TextEditingController(text: recordText(data, 'name'));
    _description = TextEditingController(text: recordText(data, 'description'));
    final amount = recordNumber(data, 'amount');
    _amount = TextEditingController(text: amount == null ? '' : amount.toStringAsFixed(0));
    _place = TextEditingController(text: recordText(data, 'place'));
    final status = recordText(data, 'status');
    _status = status.isEmpty ? 'baru' : status;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _amount.dispose();
    _place.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Judul wajib diisi.');
      return;
    }
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    Navigator.of(context).pop(<String, dynamic>{
      'name': name,
      'description': _description.text.trim(),
      'status': _status,
      'amount': amount ?? 0,
      'place': _place.text.trim(),
      'updated': DateTime.now().toIso8601String(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Judul'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Catatan'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'baru', child: Text('Baru')),
                  DropdownMenuItem(value: 'proses', child: Text('Proses')),
                  DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
                  DropdownMenuItem(value: 'batal', child: Text('Batal')),
                ],
                onChanged: (value) => setState(() => _status = value ?? 'baru'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Jumlah (Rp)', prefixIcon: Icon(Icons.payments_outlined)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _place,
                decoration: const InputDecoration(labelText: 'Tempat / alamat', prefixIcon: Icon(Icons.place_outlined)),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}
