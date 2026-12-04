import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/record_form_dialog.dart';
import '../widgets/status_views.dart';

/// Menu **Misi Namlah**.
///
/// Tampilan: daftar penugasan dengan hadiah, sasaran penugasan, dan status
/// (dibuka/proses/selesai). Fungsi: buat/ubah/hapus penugasan di cermin D1
/// koleksi `misi`; status dipakai untuk papan misi koloni.
class MisiMenuScreen extends StatefulWidget {
  const MisiMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<MisiMenuScreen> createState() => _MisiMenuScreenState();
}

class _MisiMenuScreenState extends State<MisiMenuScreen> {
  List<LocalRecord> _items = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'semua';

  @override
  void initState() {
    super.initState();
    _load();
  }

  static String _statusOf(LocalRecord record) {
    final status = recordText(record.data, 'status').toLowerCase();
    return status.isEmpty ? 'dibuka' : status;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('misi');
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
        _error = 'Gagal memuat misi: $error';
        _loading = false;
      });
    }
  }

  Future<void> _save({String? id, required Map<String, dynamic> data}) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('misi', id: id, data: data);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan misi: $error')));
    }
  }

  Future<void> _create() async {
    final data = await _form(context, title: 'Misi baru');
    if (data == null || !mounted) return;
    await _save(data: data);
  }

  Future<void> _edit(LocalRecord record) async {
    final data = await _form(context, record: record, title: 'Ubah misi');
    if (data == null || !mounted) return;
    await _save(id: record.id, data: {...record.data, ...data});
  }

  Future<void> _setStatus(LocalRecord record, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('misi', id: record.id, data: {
        ...record.data,
        'status': status,
        'updated': DateTime.now().toIso8601String(),
      });
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengubah status misi: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus misi: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visible = _filter == 'semua'
        ? _items
        : _items.where((record) => _statusOf(record) == _filter).toList();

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
                    child: const Icon(Icons.flag_outlined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.menu.label, style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          _loading ? 'memuat…' : '${_items.length} penugasan · hadiah koloni',
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _loading ? null : _create,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Misi'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in const {
                      'semua': 'Semua',
                      'dibuka': 'Dibuka',
                      'proses': 'Proses',
                      'selesai': 'Selesai',
                    }.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(entry.value),
                          selected: _filter == entry.key,
                          onSelected: (_) => setState(() => _filter = entry.key),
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
            ? 'Belum ada misi.\nBuat penugasan pertama untuk koloni.'
            : 'Tidak ada misi dengan status itu.',
        icon: _items.isEmpty ? Icons.flag_outlined : Icons.search_off,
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
          final status = _statusOf(record);
          final scheme = Theme.of(context).colorScheme;
          final place = recordText(record.data, 'place');
          return Card(
            child: ListTile(
              onTap: () => _edit(record),
              leading: CircleAvatar(
                backgroundColor: scheme.secondaryContainer,
                foregroundColor: scheme.onSecondaryContainer,
                child: const Icon(Icons.assignment_outlined, size: 20),
              ),
              title: Text(record.title),
              subtitle: Text(
                [
                  if (place.isNotEmpty) place,
                  recordAmountLabel(record.data),
                  statusLabel(status),
                  formatRelative(record.updatedAt),
                ].join(' · '),
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'proses') _setStatus(record, 'proses');
                  if (value == 'selesai') _setStatus(record, 'selesai');
                  if (value == 'dibuka') _setStatus(record, 'dibuka');
                  if (value == 'hapus') _delete(record);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'dibuka', child: Text('Buka kembali')),
                  PopupMenuItem(value: 'proses', child: Text('Tandai proses')),
                  PopupMenuItem(value: 'selesai', child: Text('Tandai selesai')),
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

Future<Map<String, dynamic>?> _form(
  BuildContext context, {
  LocalRecord? record,
  required String title,
}) {
  return showMenuForm(
    context,
    title: title,
    initial: record?.data ?? const {},
    fields: const [
      MenuFormField(key: 'name', label: 'Nama misi', required: true),
      MenuFormField(key: 'description', label: 'Deskripsi tugas', multiline: true),
      MenuFormField(key: 'amount', label: 'Hadiah (koin)', numeric: true, icon: Icons.toll_outlined),
      MenuFormField(key: 'place', label: 'Sasaran / lokasi', icon: Icons.place_outlined),
    ],
    statuses: const [
      MenuFormStatus('dibuka', 'Dibuka'),
      MenuFormStatus('proses', 'Proses'),
      MenuFormStatus('selesai', 'Selesai'),
    ],
  );
}
