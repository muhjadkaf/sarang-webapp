import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';

/// Menu **Theater Editor** (admin).
///
/// Tampilan: daftar rancangan teater dengan jumlah adegan dan status; pratinjau
/// naskah adegan di lembar detail. Fungsi: buat/ubah/hapus rancangan teater di
/// cermin D1 koleksi `theater_editor` agar dibaca pengendali panggung.
class TheaterEditorMenuScreen extends StatefulWidget {
  const TheaterEditorMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<TheaterEditorMenuScreen> createState() => _TheaterEditorMenuScreenState();
}

class _TheaterEditorMenuScreenState extends State<TheaterEditorMenuScreen> {
  List<LocalRecord> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('theater_editor');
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
        _error = 'Gagal memuat editor teater: $error';
        _loading = false;
      });
    }
  }

  static int _sceneCount(LocalRecord record) {
    final scenes = recordText(record.data, 'description');
    if (scenes.isEmpty) return 0;
    return scenes.split('\n').where((line) => line.trim().isNotEmpty).length;
  }

  Future<void> _save({String? id, required Map<String, dynamic> data}) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('theater_editor', id: id, data: data);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan teater: $error')));
    }
  }

  Future<void> _create() async {
    final data = await _showForm(context, title: 'Rancangan teater baru');
    if (data == null || !mounted) return;
    await _save(data: data);
  }

  Future<void> _edit(LocalRecord record) async {
    final data = await _showForm(context, record: record, title: 'Ubah rancangan teater');
    if (data == null || !mounted) return;
    await _save(id: record.id, data: {...record.data, ...data});
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus teater: $error')));
    }
  }

  void _open(LocalRecord record) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final scenes = recordText(record.data, 'description');
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(record.title, style: Theme.of(sheetContext).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  '${_sceneCount(record)} adegan · ${statusLabel(recordText(record.data, 'status'))}',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                if (scenes.isEmpty)
                  Text('Belum ada adegan.', style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant))
                else
                  for (final line in scenes.split('\n').where((line) => line.trim().isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.theater_comedy_outlined, size: 16, color: scheme.primary),
                          const SizedBox(width: 8),
                          Expanded(child: SelectableText(line.trim(), style: const TextStyle(fontSize: 13))),
                        ],
                      ),
                    ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _edit(record);
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Ubah'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _delete(record);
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.menu.label, style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      '${_loading ? 'memuat…' : '${_items.length} rancangan'} · panggung & adegan',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _loading ? null : _create,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Teater'),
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
        message: 'Belum ada rancangan teater.\nTulis adegan pertama untuk panggung live.',
        icon: Icons.theater_comedy,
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
          return Card(
            child: ListTile(
              onTap: () => _open(record),
              leading: CircleAvatar(
                backgroundColor: scheme.secondaryContainer,
                foregroundColor: scheme.onSecondaryContainer,
                child: const Icon(Icons.theater_comedy_outlined, size: 20),
              ),
              title: Text(record.title),
              subtitle: Text(
                '${_sceneCount(record)} adegan · ${statusLabel(recordText(record.data, 'status'))} · ${formatRelative(record.updatedAt)}',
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
    builder: (_) => _TheaterFormDialog(record: record, title: title),
  );
}

class _TheaterFormDialog extends StatefulWidget {
  const _TheaterFormDialog({this.record, required this.title});

  final LocalRecord? record;
  final String title;

  @override
  State<_TheaterFormDialog> createState() => _TheaterFormDialogState();
}

class _TheaterFormDialogState extends State<_TheaterFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _scenes;
  late String _status;
  String? _error;

  @override
  void initState() {
    super.initState();
    final data = widget.record?.data ?? const <String, dynamic>{};
    _name = TextEditingController(text: recordText(data, 'name'));
    _scenes = TextEditingController(text: recordText(data, 'description'));
    final status = recordText(data, 'status').toLowerCase();
    _status = status.isEmpty ? 'draf' : status;
  }

  @override
  void dispose() {
    _name.dispose();
    _scenes.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama teater wajib diisi.');
      return;
    }
    Navigator.of(context).pop(<String, dynamic>{
      'name': name,
      'description': _scenes.text.trim(),
      'status': _status,
      'updated': DateTime.now().toIso8601String(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama teater')),
              const SizedBox(height: 10),
              TextField(
                controller: _scenes,
                minLines: 4,
                maxLines: 10,
                decoration: const InputDecoration(
                  labelText: 'Adegan (satu baris per adegan)',
                  hintText: 'Buka panggung\nTampilkan parfum melati\nGift masuk',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'draf', child: Text('Draf')),
                  DropdownMenuItem(value: 'proses', child: Text('Proses')),
                  DropdownMenuItem(value: 'selesai', child: Text('Siap tampil')),
                ],
                onChanged: (value) => setState(() => _status = value ?? 'draf'),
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
