import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';
import '../widgets/record_form_dialog.dart';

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
  return showMenuForm(
    context,
    title: title,
    initial: record?.data ?? const {},
    fields: const [
      MenuFormField(key: 'name', label: 'Nama produk', required: true),
      MenuFormField(key: 'code', label: 'Serial / kode unit', icon: Icons.qr_code_2, uppercase: true),
      MenuFormField(key: 'owner', label: 'Pemilik / koloni', icon: Icons.person_outline),
      MenuFormField(key: 'description', label: 'Catatan perjalanan', multiline: true),
    ],
    statuses: const [
      MenuFormStatus('aktif', 'Aktif'),
      MenuFormStatus('proses', 'Proses'),
      MenuFormStatus('selesai', 'Selesai'),
    ],
  );
}
