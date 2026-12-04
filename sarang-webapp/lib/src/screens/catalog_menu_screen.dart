import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/status_views.dart';

/// Katalog produk & jasa (menu **Katalog Koloni** dan **Katalog Jastip**).
///
/// Tampilan: kartu produk dengan harga, kategori, dan ketersediaan; pencarian
/// dan filter kategori. Fungsi: tambah/ubah/hapus produk di cermin D1 koleksi
/// menu ini; data terkirim ke Odoo saat server hidup.
class CatalogMenuScreen extends StatefulWidget {
  const CatalogMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<CatalogMenuScreen> createState() => _CatalogMenuScreenState();
}

class _CatalogMenuScreenState extends State<CatalogMenuScreen> {
  final TextEditingController _search = TextEditingController();
  List<LocalRecord> _items = const [];
  bool _loading = true;
  String? _error;
  String _category = 'Semua';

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

  static String _statusOf(LocalRecord record) {
    final status = recordText(record.data, 'status').toLowerCase();
    return status.isEmpty ? 'tersedia' : status;
  }

  List<String> get _categories {
    final found = <String>{};
    for (final record in _items) {
      final category = recordText(record.data, 'category');
      if (category.isNotEmpty) found.add(category);
    }
    final sorted = found.toList()..sort();
    return ['Semua', ...sorted];
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords(widget.menu.key);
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
        _error = 'Gagal memuat ${widget.menu.label}: $error';
        _loading = false;
      });
    }
  }

  Future<void> _save({String? id, required Map<String, dynamic> data}) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord(widget.menu.key, id: id, data: data);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan produk: $error')));
    }
  }

  Future<void> _create() async {
    final data = await showProductForm(context, title: 'Produk baru');
    if (data == null || !mounted) return;
    await _save(data: data);
  }

  Future<void> _edit(LocalRecord record) async {
    final data = await showProductForm(context, record: record, title: 'Ubah produk');
    if (data == null || !mounted) return;
    await _save(id: record.id, data: {...record.data, ...data});
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus produk: $error')));
    }
  }

  void _open(LocalRecord record) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final rows = <({String label, String value})>[
          (label: 'Harga', value: recordAmountLabel(record.data)),
          (label: 'Kategori', value: recordText(record.data, 'category')),
          (label: 'Ketersediaan', value: recordStatusLabel(_statusOf(record))),
          (label: 'Asal / stok', value: recordText(record.data, 'place')),
          (label: 'Keterangan', value: recordText(record.data, 'description')),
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
                            width: 120,
                            child: Text(row.label, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                          ),
                          Expanded(child: Text(row.value, style: const TextStyle(fontSize: 13))),
                        ],
                      ),
                    ),
                const SizedBox(height: 6),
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
    final query = _search.text.trim().toLowerCase();
    final visible = _items.where((record) {
      final category = recordText(record.data, 'category');
      if (_category != 'Semua' && category != _category) return false;
      if (query.isEmpty) return true;
      final haystack = [
        record.title,
        recordText(record.data, 'description'),
        category,
        recordText(record.data, 'place'),
      ].join(' ').toLowerCase();
      return haystack.contains(query);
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
                    child: Icon(menuIcon(widget.menu.icon)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.menu.label, style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          '${widget.menu.subtitle} · ${_loading ? 'memuat…' : '${_items.length} produk'}',
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _loading ? null : _create,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Produk'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Cari produk…',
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
              if (_categories.length > 1) ...[
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final category in _categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: _category == category,
                            onSelected: (_) => setState(() => _category = category),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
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
            ? 'Belum ada produk ${widget.menu.label}.\nTambahkan produk pertama — data tersimpan di situs dan terkirim ke Odoo saat hidup.'
            : 'Tidak ada produk yang cocok dengan pencarian.',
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
        itemBuilder: (context, index) => _ProductCard(record: visible[index], onTap: () => _open(visible[index])),
      ),
    );
  }
}

String recordStatusLabel(String status) => switch (status) {
      'tersedia' => 'Tersedia',
      'habis' => 'Habis',
      'draf' => 'Draf',
      'aktif' => 'Aktif',
      _ => statusLabel(status),
    };

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.record, required this.onTap});

  final LocalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final available = recordStatusLabel(_CatalogMenuScreenState._statusOf(record));
    final description = recordText(record.data, 'description');
    final category = recordText(record.data, 'category');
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
                backgroundColor: scheme.secondaryContainer,
                foregroundColor: scheme.onSecondaryContainer,
                child: const Icon(Icons.inventory_2_outlined, size: 20),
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
                        Text(
                          recordAmountLabel(record.data),
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: scheme.primary),
                        ),
                        if (category.isNotEmpty)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(category, style: const TextStyle(fontSize: 11)),
                          ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(available, style: const TextStyle(fontSize: 11)),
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

/// Form produk: nama, keterangan, harga, kategori, asal/stok, ketersediaan.
Future<Map<String, dynamic>?> showProductForm(
  BuildContext context, {
  LocalRecord? record,
  String title = 'Produk',
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => _ProductFormDialog(record: record, title: title),
  );
}

class _ProductFormDialog extends StatefulWidget {
  const _ProductFormDialog({this.record, required this.title});

  final LocalRecord? record;
  final String title;

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _amount;
  late final TextEditingController _category;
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
    _category = TextEditingController(text: recordText(data, 'category'));
    _place = TextEditingController(text: recordText(data, 'place'));
    final status = recordText(data, 'status').toLowerCase();
    _status = status.isEmpty ? 'tersedia' : status;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _amount.dispose();
    _category.dispose();
    _place.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama produk wajib diisi.');
      return;
    }
    final amount = double.tryParse(_amount.text.trim().replaceAll('.', '').replaceAll(',', '.'));
    Navigator.of(context).pop(<String, dynamic>{
      'name': name,
      'description': _description.text.trim(),
      'amount': amount ?? 0,
      'category': _category.text.trim(),
      'place': _place.text.trim(),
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
                controller: _description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Keterangan'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga (Rp)', prefixIcon: Icon(Icons.payments_outlined)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _category,
                decoration: const InputDecoration(labelText: 'Kategori', prefixIcon: Icon(Icons.sell_outlined)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _place,
                decoration: const InputDecoration(labelText: 'Asal / stok', prefixIcon: Icon(Icons.place_outlined)),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Ketersediaan'),
                items: const [
                  DropdownMenuItem(value: 'tersedia', child: Text('Tersedia')),
                  DropdownMenuItem(value: 'habis', child: Text('Habis')),
                  DropdownMenuItem(value: 'draf', child: Text('Draf')),
                ],
                onChanged: (value) => setState(() => _status = value ?? 'tersedia'),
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
