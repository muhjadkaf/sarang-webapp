import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';

/// Menu **Tracing Namlah**.
///
/// Tampilan: pencarian serial dan daftar unit dengan pemilik serta status
/// perjalanan unit. Fungsi: catat unit (serial), ubah pemilik/status, dan
/// hapus catatan di cermin D1 koleksi `tracing`.
class TracingMenuScreen extends StatefulWidget {
  const TracingMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<TracingMenuScreen> createState() => _TracingMenuScreenState();
}

class _TracingMenuScreenState extends State<TracingMenuScreen> {
  final TextEditingController _search = TextEditingController();
  List<LocalRecord> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('tracing');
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
        _error = 'Gagal memuat tracing: $error';
        _loading = false;
      });
    }
  }

  Future<void> _save({String? id, required Map<String, dynamic> data}) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('tracing', id: id, data: data);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan tracing: $error')));
    }
  }

  Future<void> _create() async {
    final data = await _showForm(context, title: 'Unit baru');
    if (data == null || !mounted) return;
    await _save(data: data);
  }

  Future<void> _edit(LocalRecord record) async {
    final data = await _showForm(context, record: record, title: 'Ubah unit');
    if (data == null || !mounted) return;
    await _save(id: record.id, data: {...record.data, ...data});
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus unit: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final query = _search.text.trim().toLowerCase();
    final visible = _items.where((record) {
      if (query.isEmpty) return true;
      return [record.title, recordText(record.data, 'code'), recordText(record.data, 'owner'), recordText(record.data, 'description')]
          .join(' ')
          .toLowerCase()
          .contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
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
                          '${_loading ? 'memuat…' : '${_items.length} unit tercatat'} · serial & kepemilikan',
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _loading ? null : _create,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Unit'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Cari serial, produk, atau pemilik…',
                  prefixIcon: const Icon(Icons.qr_code_scanner),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: _search.clear,
                          icon: const Icon(Icons.close),
                        ),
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
            ? 'Belum ada unit tracing.\nCatat serial produk untuk melacak kepemilikan.'
            : 'Tidak ada unit yang cocok dengan pencarian.',
        icon: _items.isEmpty ? Icons.qr_code_scanner : Icons.search_off,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final record = visible[index];
          final scheme = Theme.of(context).colorScheme;
          final code = recordText(record.data, 'code');
          final owner = recordText(record.data, 'owner');
          return Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.timeline, size: 20)),
              title: Text(record.title),
              subtitle: Text(
                [
                  if (code.isNotEmpty) code,
                  if (owner.isNotEmpty) 'Pemilik: $owner',
                  statusLabel(recordText(record.data, 'status')),
                  formatRelative(record.updatedAt),
                ].join(' · '),
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'ubah') _edit(record);
                  if (value == 'hapus') _delete(record);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                  PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                ],
              ),
              onTap: () => _edit(record),
            ),
          );
        },
      ),
    );
  }
}

Future<Map<String, dynamic>?> _showForm(
  BuildContext context, {
  LocalRecord? record,
  required String title,
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => _TracingFormDialog(record: record, title: title),
  );
}

class _TracingFormDialog extends StatefulWidget {
  const _TracingFormDialog({this.record, required this.title});

  final LocalRecord? record;
  final String title;

  @override
  State<_TracingFormDialog> createState() => _TracingFormDialogState();
}

class _TracingFormDialogState extends State<_TracingFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _code;
  late final TextEditingController _owner;
  late final TextEditingController _description;
  late String _status;
  String? _error;

  @override
  void initState() {
    super.initState();
    final data = widget.record?.data ?? const <String, dynamic>{};
    _name = TextEditingController(text: recordText(data, 'name'));
    _code = TextEditingController(text: recordText(data, 'code'));
    _owner = TextEditingController(text: recordText(data, 'owner'));
    _description = TextEditingController(text: recordText(data, 'description'));
    final status = recordText(data, 'status').toLowerCase();
    _status = status.isEmpty ? 'aktif' : status;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _owner.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama produk wajib diisi.');
      return;
    }
    Navigator.of(context).pop(<String, dynamic>{
      'name': name,
      'code': _code.text.trim().toUpperCase(),
      'owner': _owner.text.trim(),
      'description': _description.text.trim(),
      'status': _status,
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
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama produk')),
              const SizedBox(height: 10),
              TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Serial / kode unit', prefixIcon: Icon(Icons.qr_code_2)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _owner,
                decoration: const InputDecoration(labelText: 'Pemilik / koloni', prefixIcon: Icon(Icons.person_outline)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Catatan perjalanan'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'aktif', child: Text('Aktif')),
                  DropdownMenuItem(value: 'proses', child: Text('Proses')),
                  DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
                ],
                onChanged: (value) => setState(() => _status = value ?? 'aktif'),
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
