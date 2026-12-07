import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/status_views.dart';

/// Layar Survey produk UMKM untuk peran surveyor.
///
/// Survei disimpan di cermin D1 (koleksi `survey`) lalu dikirim ke Odoo saat
/// server hidup. Status `terkirim` menandai survei yang menunggu keputusan
/// kurator di menu Validasi Produk.
class SurveyScreen extends StatefulWidget {
  const SurveyScreen({super.key});

  @override
  State<SurveyScreen> createState() => _SurveyScreenState();
}

enum _SurveyAction { send, edit, delete }

class _SurveyScreenState extends State<SurveyScreen> {
  static const _filters = <String, String>{
    'semua': 'Semua',
    'draf': 'Draf',
    'terkirim': 'Menunggu validasi',
    'valid': 'Valid',
    'ditolak': 'Ditolak',
  };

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
    final status = recordText(record.data, 'status');
    return status.isEmpty ? 'draf' : status;
  }

  bool get _canDecide {
    final role = AppScope.of(context).user?.role ?? 'semut';
    return role == 'admin' || role == 'ratu';
  }

  int _countFor(String filter) {
    if (filter == 'semua') return _items.length;
    return _items.where((record) => _statusOf(record) == filter).length;
  }

  Future<void> _load() async {
    final state = AppScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await state.loadRecords('survey');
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
        _error = 'Gagal memuat survey: $error';
        _loading = false;
      });
    }
  }

  Future<void> _create() async {
    final data = await showSurveyForm(context, title: 'Survey baru', canDecide: _canDecide);
    if (data == null || !mounted) return;
    await _save(data: data);
  }

  Future<void> _edit(LocalRecord record) async {
    final data = await showSurveyForm(
      context,
      record: record,
      title: 'Ubah survey',
      canDecide: _canDecide,
    );
    if (data == null || !mounted) return;
    await _save(id: record.id, data: {...record.data, ...data});
  }

  Future<bool> _save({String? id, required Map<String, dynamic> data}) async {
    try {
      await AppScope.of(context).saveRecord('survey', id: id, data: data);
      await _load();
      return true;
    } catch (error) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan survey: $error')),
      );
      return false;
    }
  }

  Future<void> _send(LocalRecord record) async {
    final saved = await _save(
      id: record.id,
      data: {...record.data, 'status': 'terkirim', 'updated': DateTime.now().toIso8601String()},
    );
    if (!mounted || !saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Survei dikirim dan menunggu validasi kurator.')),
    );
  }

  Future<void> _delete(LocalRecord record) async {
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus survey: $error')),
      );
    }
  }

  Future<void> _open(LocalRecord record) async {
    final action = await showModalBottomSheet<_SurveyAction>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SurveyDetailSheet(record: record),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _SurveyAction.send:
        await _send(record);
      case _SurveyAction.edit:
        await _edit(record);
      case _SurveyAction.delete:
        await _delete(record);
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
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Icon(menuIcon('assignment')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Survey produk UMKM', style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      _loading
                          ? 'memuat…'
                          : '${_items.length} survei · ${_countFor('terkirim')} menunggu validasi',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _loading ? null : _create,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Survey baru'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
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
        Expanded(child: _body(visible)),
      ],
    );
  }

  Widget _body(List<LocalRecord> visible) {
    if (_loading) return const LoadingView();
    final error = _error;
    if (error != null) return ErrorView(message: error, onRetry: _load);
    if (_items.isEmpty) {
      return const EmptyView(
        message: 'Belum ada survey.\nCatat produk UMKM di lapangan; data tetap tersimpan walau Odoo mati.',
        icon: Icons.assignment_outlined,
      );
    }
    if (visible.isEmpty) {
      return EmptyView(
        message: 'Tidak ada survei berstatus ${_filters[_filter]?.toLowerCase() ?? _filter}.',
        icon: Icons.filter_alt_off_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final record = visible[index];
          return _SurveyCard(record: record, onTap: () => _open(record));
        },
      ),
    );
  }
}

class _SurveyCard extends StatelessWidget {
  const _SurveyCard({required this.record, required this.onTap});

  final LocalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = _SurveyScreenState._statusOf(record);
    final umkm = recordText(record.data, 'umkm');
    final category = recordText(record.data, 'category');
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                        if (umkm.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              umkm,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                            ),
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
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _SurveyStatusChip(status: status),
                  if (category.isNotEmpty)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(category, style: const TextStyle(fontSize: 11)),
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
      ),
    );
  }
}

class _SurveyStatusChip extends StatelessWidget {
  const _SurveyStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      'valid' => scheme.primary,
      'ditolak' => scheme.error,
      'terkirim' => scheme.tertiary,
      _ => scheme.onSurfaceVariant,
    };
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(Icons.circle, size: 9, color: color),
      label: Text(surveyStatusLabel(status), style: const TextStyle(fontSize: 11)),
    );
  }
}

class _SurveyDetailSheet extends StatelessWidget {
  const _SurveyDetailSheet({required this.record});

  final LocalRecord record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = _SurveyScreenState._statusOf(record);
    final rows = <({String label, String value})>[
      (label: 'Produk', value: record.title),
      if (recordText(record.data, 'umkm').isNotEmpty)
        (label: 'UMKM', value: recordText(record.data, 'umkm')),
      if (recordText(record.data, 'category').isNotEmpty)
        (label: 'Kategori', value: recordText(record.data, 'category')),
      (label: 'Harga', value: recordAmountLabel(record.data)),
      if (recordText(record.data, 'place').isNotEmpty)
        (label: 'Alamat', value: recordText(record.data, 'place')),
      if (recordText(record.data, 'description').isNotEmpty)
        (label: 'Catatan', value: recordText(record.data, 'description')),
      (label: 'Status', value: surveyStatusLabel(status)),
      (label: 'Diperbarui', value: formatDate(record.updatedAt)),
      (
        label: 'Sinkron Odoo',
        value: record.odooId == null ? 'Belum terkirim' : 'ID ${record.odooId}',
      ),
      (label: 'ID lokal', value: record.id),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(record.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 118,
                      child: Text(
                        row.label,
                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                      ),
                    ),
                    Expanded(
                      child: SelectableText(row.value, style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            if (status == 'draf')
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(_SurveyAction.send),
                    icon: const Icon(Icons.send_outlined, size: 18),
                    label: const Text('Kirim untuk divalidasi'),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(_SurveyAction.edit),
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
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Hapus survei?'),
                          content: const Text(
                            'Survei dihapus di situs dan di Odoo saat tersambung.',
                          ),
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
                      if (confirmed != true || !context.mounted) return;
                      Navigator.of(context).pop(_SurveyAction.delete);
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
  }
}

/// Dialog survei produk UMKM: produk, UMKM, kategori, harga, alamat, catatan.
Future<Map<String, dynamic>?> showSurveyForm(
  BuildContext context, {
  LocalRecord? record,
  String title = 'Survey produk UMKM',
  bool canDecide = false,
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => SurveyFormDialog(record: record, title: title, canDecide: canDecide),
  );
}

class SurveyFormDialog extends StatefulWidget {
  const SurveyFormDialog({
    super.key,
    this.record,
    this.title = 'Survey produk UMKM',
    this.canDecide = false,
  });

  final LocalRecord? record;
  final String title;
  final bool canDecide;

  @override
  State<SurveyFormDialog> createState() => _SurveyFormDialogState();
}

class _SurveyFormDialogState extends State<SurveyFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _umkm;
  late final TextEditingController _category;
  late final TextEditingController _amount;
  late final TextEditingController _place;
  late final TextEditingController _description;
  late String _status;
  late List<String> _statuses;
  String? _error;

  @override
  void initState() {
    super.initState();
    final data = widget.record?.data ?? const <String, dynamic>{};
    _name = TextEditingController(text: recordText(data, 'name'));
    _umkm = TextEditingController(text: recordText(data, 'umkm'));
    _category = TextEditingController(text: recordText(data, 'category'));
    final amount = recordNumber(data, 'amount');
    _amount = TextEditingController(text: amount == null ? '' : amount.toStringAsFixed(0));
    _place = TextEditingController(text: recordText(data, 'place'));
    _description = TextEditingController(text: recordText(data, 'description'));
    final status = recordText(data, 'status');
    _status = status.isEmpty ? 'draf' : status;
    _statuses = widget.canDecide
        ? const ['draf', 'terkirim', 'valid', 'ditolak']
        : const ['draf', 'terkirim'];
    if (!_statuses.contains(_status)) _statuses = [..._statuses, _status];
  }

  @override
  void dispose() {
    _name.dispose();
    _umkm.dispose();
    _category.dispose();
    _amount.dispose();
    _place.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama produk wajib diisi.');
      return;
    }
    final umkm = _umkm.text.trim();
    if (umkm.isEmpty) {
      setState(() => _error = 'Nama UMKM wajib diisi.');
      return;
    }
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    Navigator.of(context).pop(<String, dynamic>{
      'name': name,
      'umkm': umkm,
      'category': _category.text.trim(),
      'amount': amount ?? 0,
      'place': _place.text.trim(),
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
              TextField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Nama produk',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _umkm,
                decoration: const InputDecoration(
                  labelText: 'Nama UMKM',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _category,
                decoration: const InputDecoration(
                  labelText: 'Kategori produk',
                  hintText: 'mis. makanan, minuman, kerajinan',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga (Rp)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _place,
                decoration: const InputDecoration(
                  labelText: 'Alamat UMKM',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Catatan survei',
                  hintText: 'kondisi produk, kemasan, kualitas',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: [
                  for (final status in _statuses)
                    DropdownMenuItem(value: status, child: Text(surveyStatusLabel(status))),
                ],
                onChanged: (value) => setState(() => _status = value ?? 'draf'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12),
                ),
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
