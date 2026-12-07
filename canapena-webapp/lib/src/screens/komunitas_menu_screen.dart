import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/record_form_dialog.dart';
import '../widgets/status_views.dart';

/// Menu **Komunitas**.
///
/// Tampilan: kabar koloni sebagai feed (penulis, isi, waktu) dengan kolom
/// tulis cepat. Fungsi: kirim kabar baru ke cermin D1 koleksi `komunitas`,
/// ubah, dan hapus; kabar ikut tersinkron ke Odoo.
class KomunitasMenuScreen extends StatefulWidget {
  const KomunitasMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<KomunitasMenuScreen> createState() => _KomunitasMenuScreenState();
}

class _KomunitasMenuScreenState extends State<KomunitasMenuScreen> {
  final TextEditingController _post = TextEditingController();
  List<LocalRecord> _items = const [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _post.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('komunitas');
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
        _error = 'Gagal memuat komunitas: $error';
        _loading = false;
      });
    }
  }

  Future<void> _send() async {
    final text = _post.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (text.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Tulis kabar dulu.')));
      return;
    }
    final author = AppScope.of(context).user?.displayName ?? '';
    setState(() => _sending = true);
    try {
      await AppScope.of(context).saveRecord('komunitas', data: {
        'name': text.length > 60 ? '${text.substring(0, 60)}…' : text,
        'description': text,
        'author': author,
        'status': 'baru',
        'updated': DateTime.now().toIso8601String(),
      });
      _post.clear();
      await _load();
      messenger.showSnackBar(const SnackBar(content: Text('Kabar terkirim ke koloni.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengirim kabar: $error')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _edit(LocalRecord record) async {
    final data = await showMenuForm(
      context,
      title: 'Ubah kabar',
      initial: {
        'name': recordText(record.data, 'name'),
        'description': recordText(record.data, 'description'),
      },
      fields: const [
        MenuFormField(key: 'name', label: 'Judul kabar', required: true),
        MenuFormField(key: 'description', label: 'Isi kabar', multiline: true),
      ],
    );
    if (data == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('komunitas', id: record.id, data: {...record.data, ...data});
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengubah kabar: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus kabar: $error')));
    }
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
                    child: const Icon(Icons.groups_outlined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.menu.label, style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          _loading ? 'memuat…' : '${_items.length} kabar koloni',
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
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _post,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Tulis kabar untuk koloni…',
                        prefixIcon: Icon(Icons.edit_note),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send, size: 18),
                    label: const Text('Kirim'),
                  ),
                ],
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
        message: 'Belum ada kabar.\nTulis kabar pertama untuk koloni.',
        icon: Icons.forum_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        itemBuilder: (context, index) {
          final record = _items[index];
          final scheme = Theme.of(context).colorScheme;
          final author = recordText(record.data, 'author');
          final message = recordText(record.data, 'description');
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: scheme.tertiaryContainer,
                      foregroundColor: scheme.onTertiaryContainer,
                      child: Text(
                        author.isEmpty ? '?' : author.substring(0, 1).toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(record.title, style: Theme.of(context).textTheme.titleSmall),
                          if (message.isNotEmpty && message != record.title)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(message, style: const TextStyle(fontSize: 13)),
                            ),
                          const SizedBox(height: 8),
                          Text(
                            [
                              if (author.isNotEmpty) author,
                              formatRelative(record.updatedAt),
                              if (record.dirty) 'belum tersinkron',
                            ].join(' · '),
                            style: TextStyle(fontSize: 11, color: scheme.outline),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'ubah') _edit(record);
                        if (value == 'hapus') _delete(record);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                        PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
