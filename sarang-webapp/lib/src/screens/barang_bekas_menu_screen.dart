import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/record_form_dialog.dart';
import '../widgets/status_views.dart';

/// Menu **Barang Bekas**.
///
/// Tampilan: daftar barang bekas koloni (nama, kategori, lokasi, harga,
/// status) dengan pencarian dan hitungan barang tersedia. Fungsi: tawarkan
/// barang bekas (jual/gratis), tandai dipesan/terjual, ubah, dan hapus;
/// data masuk koleksi `barang_bekas` dan tersinkron ke Odoo.
class BarangBekasMenuScreen extends StatefulWidget {
  const BarangBekasMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<BarangBekasMenuScreen> createState() => _BarangBekasMenuScreenState();
}

class _BarangBekasMenuScreenState extends State<BarangBekasMenuScreen> {
  static const List<MenuFormField> _fields = [
    MenuFormField(
      key: 'name',
      label: 'Nama barang',
      required: true,
      icon: Icons.recycling_outlined,
      hint: 'mis. Kursi kayu bekas',
    ),
    MenuFormField(key: 'category', label: 'Kategori', icon: Icons.sell_outlined, hint: 'mis. Furnitur, Elektronik'),
    MenuFormField(key: 'place', label: 'Lokasi', icon: Icons.place_outlined, hint: 'mis. Arjasa'),
    MenuFormField(key: 'amount', label: 'Harga (Rp) · kosongkan bila gratis', numeric: true, icon: Icons.payments_outlined),
    MenuFormField(key: 'description', label: 'Kondisi / keterangan', multiline: true),
  ];

  static const List<MenuFormStatus> _formStatuses = [
    MenuFormStatus('tersedia', 'Tersedia'),
    MenuFormStatus('dipesan', 'Dipesan'),
    MenuFormStatus('terjual', 'Terjual'),
  ];

  final TextEditingController _search = TextEditingController();
  List<LocalRecord> _items = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'Semua';

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
    _load();
  }

  void _onSearchChanged() => setState(() {});

  @override
  void dispose() {
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    super.dispose();
  }

  static String statusOf(LocalRecord record) {
    final status = recordText(record.data, 'status').toLowerCase();
    return status.isEmpty ? 'tersedia' : status;
  }

  static String statusText(String status) => switch (status) {
        'tersedia' => 'Tersedia',
        'dipesan' => 'Dipesan',
        'terjual' => 'Terjual',
        _ => statusLabel(status),
      };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('barang_bekas');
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
        _error = 'Gagal memuat barang bekas: $error';
        _loading = false;
      });
    }
  }

  Future<void> _openForm({LocalRecord? record}) async {
    final data = await showMenuForm(
      context,
      title: record == null ? 'Barang bekas baru' : 'Ubah barang bekas',
      fields: _fields,
      statuses: _formStatuses,
      initial: record?.data ?? const {},
    );
    if (data == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('barang_bekas', id: record?.id, data: {...record?.data ?? const {}, ...data});
      await _load();
      messenger.showSnackBar(const SnackBar(content: Text('Barang bekas tersimpan.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan barang: $error')));
    }
  }

  Future<void> _setStatus(LocalRecord record, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('barang_bekas', id: record.id, data: {
        ...record.data,
        'status': status,
        'updated': DateTime.now().toIso8601String(),
      });
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengubah status barang: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus barang: $error')));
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
          (label: 'Kategori', value: recordText(record.data, 'category')),
          (label: 'Lokasi', value: recordText(record.data, 'place')),
          (label: 'Harga', value: recordAmountLabel(record.data)),
          (label: 'Status', value: statusText(status)),
          (label: 'Kondisi', value: recordText(record.data, 'description')),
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
                        icon: const Icon(Icons.storefront_outlined, size: 18),
                        label: const Text('Tawarkan lagi'),
                      ),
                    if (status == 'tersedia')
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'dipesan');
                        },
                        icon: const Icon(Icons.bookmark_outline, size: 18),
                        label: const Text('Dipesan'),
                      ),
                    if (status != 'terjual')
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'terjual');
                        },
                        icon: const Icon(Icons.handshake_outlined, size: 18),
                        label: const Text('Terjual'),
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

  List<String> get _filters => const ['Semua', 'Tersedia', 'Dipesan', 'Terjual'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filterValue = _filter.toLowerCase();
    final query = _search.text.trim().toLowerCase();
    final visible = _items.where((record) {
      if (filterValue != 'semua' && statusOf(record) != filterValue) return false;
      if (query.isEmpty) return true;
      final haystack = [
        record.title,
        recordText(record.data, 'category'),
        recordText(record.data, 'place'),
        recordText(record.data, 'description'),
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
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
                          _loading ? 'memuat…' : '${_items.length} barang · $available tersedia',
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
                    label: const Text('Barang'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Cari barang, kategori, atau lokasi…',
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
            ? 'Belum ada barang bekas.\\nTawarkan barang bekas pertama — data tersimpan di situs dan terkirim ke Odoo saat hidup.'
            : 'Tidak ada barang yang cocok dengan filter/pencarian.',
        icon: _items.isEmpty ? menuIcon(widget.menu.icon) : Icons.search_off,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _UsedItemCard(record: visible[index], onTap: () => _open(visible[index])),
      ),
    );
  }
}

class _UsedItemCard extends StatelessWidget {
  const _UsedItemCard({required this.record, required this.onTap});

  final LocalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = _BarangBekasMenuScreenState.statusOf(record);
    final category = recordText(record.data, 'category');
    final place = recordText(record.data, 'place');
    final color = switch (status) {
      'tersedia' => scheme.tertiary,
      'dipesan' => scheme.secondary,
      _ => scheme.outline,
    };
    final price = recordNumber(record.data, 'amount');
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
                child: const Icon(Icons.recycling_outlined, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.title, style: Theme.of(context).textTheme.titleSmall),
                    if (category.isNotEmpty || place.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          [
                            if (category.isNotEmpty) category,
                            if (place.isNotEmpty) place,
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
                          price == null || price <= 0 ? 'Gratis' : recordAmountLabel(record.data),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: scheme.primary),
                        ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            _BarangBekasMenuScreenState.statusText(status),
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
