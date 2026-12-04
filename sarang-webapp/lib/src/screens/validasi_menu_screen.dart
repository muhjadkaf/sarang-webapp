import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';

/// Menu **Validasi Produk** (kurator: ratu/admin).
///
/// Tampilan: antrean submission dengan jumlah per status dan kartu yang
/// memuat produk, UMKM, harga, serta status keputusan. Fungsi: menilai
/// antrean — `proses`, `selesai` (= survei `valid`), `batal` (`ditolak`),
/// atau menghapus — dan Worker meneruskan keputusan itu ke catatan survei.
class ValidasiMenuScreen extends StatefulWidget {
  const ValidasiMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<ValidasiMenuScreen> createState() => _ValidasiMenuScreenState();
}

class _ValidasiMenuScreenState extends State<ValidasiMenuScreen> {
  static const _filters = <String, String>{
    'semua': 'Semua',
    'baru': 'Baru',
    'proses': 'Proses',
    'selesai': 'Selesai',
    'batal': 'Batal',
  };

  final TextEditingController _search = TextEditingController();
  List<LocalRecord> _items = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'semua';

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

  static String _statusOf(LocalRecord record) {
    final status = recordText(record.data, 'status').toLowerCase();
    return status.isEmpty ? 'baru' : status;
  }

  int _countFor(String filter) {
    if (filter == 'semua') return _items.length;
    return _items.where((record) => _statusOf(record) == filter).length;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('validasi');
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
        _error = 'Gagal memuat antrean validasi: $error';
        _loading = false;
      });
    }
  }

  Future<void> _decide(LocalRecord record, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('validasi', id: record.id, data: {
        ...record.data,
        'status': status,
        'updated': DateTime.now().toIso8601String(),
      });
      await _load();
      final label = switch (status) {
        'selesai' => 'Submisi diterima dan survei menjadi valid.',
        'batal' => 'Submisi ditolak dan survei menjadi ditolak.',
        _ => 'Submisi ditandai diproses.',
      };
      messenger.showSnackBar(SnackBar(content: Text(label)));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal memperbarui antrean: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus antrean: $error')));
    }
  }

  void _open(LocalRecord record) {
    final status = _statusOf(record);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final rows = <({String label, String value})>[
          (label: 'Produk', value: record.title),
          (label: 'UMKM / catatan', value: recordText(record.data, 'description')),
          (label: 'Harga', value: recordAmountLabel(record.data)),
          (label: 'Status', value: statusLabel(status)),
          (label: 'Survei', value: recordText(record.data, 'survey_id')),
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
                            width: 118,
                            child: Text(row.label, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                          ),
                          Expanded(child: SelectableText(row.value, style: const TextStyle(fontSize: 13))),
                        ],
                      ),
                    ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: status == 'proses' ? null : () {
                          Navigator.of(sheetContext).pop();
                          _decide(record, 'proses');
                        },
                        child: const Text('Proses'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: status == 'selesai' ? null : () {
                          Navigator.of(sheetContext).pop();
                          _decide(record, 'selesai');
                        },
                        child: const Text('Selesai'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                        onPressed: status == 'batal' ? null : () {
                          Navigator.of(sheetContext).pop();
                          _decide(record, 'batal');
                        },
                        child: const Text('Batal'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _delete(record);
                    },
                    icon: Icon(Icons.delete_outline, size: 18, color: scheme.error),
                    label: Text('Hapus antrean', style: TextStyle(color: scheme.error)),
                  ),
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
    final query = _search.text.trim().toLowerCase();
    final visible = _items.where((record) {
      if (_filter != 'semua' && _statusOf(record) != _filter) return false;
      if (query.isEmpty) return true;
      return [record.title, recordText(record.data, 'description'), recordText(record.data, 'survey_id')]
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
                  CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    child: const Icon(Icons.fact_check_outlined),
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
                              : '${_countFor('baru')} baru · ${_countFor('proses')} diproses · ${_countFor('selesai')} valid',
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
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Cari produk atau UMKM…',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: _search.clear,
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in _filters.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('${entry.value} (${_countFor(entry.key)})'),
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
            ? 'Antrean validasi kosong.\nSurvei berstatus terkirim akan muncul di sini.'
            : 'Tidak ada submisi yang cocok dengan filter.',
        icon: _items.isEmpty ? Icons.fact_check_outlined : Icons.search_off,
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
          final color = switch (status) {
            'selesai' => scheme.primary,
            'batal' => scheme.error,
            'proses' => scheme.tertiary,
            _ => scheme.secondary,
          };
          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _open(record),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(record.title, style: Theme.of(context).textTheme.titleSmall)),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(color: color),
                          label: Text(
                            statusLabel(status),
                            style: TextStyle(fontSize: 11, color: color),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      recordText(record.data, 'description'),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          recordAmountLabel(record.data),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: scheme.primary),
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
            ),
          );
        },
      ),
    );
  }
}
