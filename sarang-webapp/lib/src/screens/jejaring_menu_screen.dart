import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/record_form_dialog.dart';
import '../widgets/status_views.dart';

/// Menu **Jejaring Koloni**.
///
/// Tampilan: daftar aliansi antar koloni (koloni mitra, wilayah, PIC, status)
/// dengan pencarian dan hitungan mitra aktif. Fungsi: catat mitra baru,
/// aktifkan/batalkan aliansi, ubah, dan hapus; data masuk koleksi `jejaring`
/// dan tersinkron ke Odoo.
class JejaringMenuScreen extends StatefulWidget {
  const JejaringMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<JejaringMenuScreen> createState() => _JejaringMenuScreenState();
}

class _JejaringMenuScreenState extends State<JejaringMenuScreen> {
  static const List<MenuFormField> _fields = [
    MenuFormField(
      key: 'name',
      label: 'Nama koloni mitra',
      required: true,
      icon: Icons.hub_outlined,
      hint: 'mis. Koloni Jastip Arjasa',
    ),
    MenuFormField(key: 'place', label: 'Wilayah', icon: Icons.place_outlined, hint: 'mis. Jember Kota'),
    MenuFormField(key: 'contact', label: 'PIC / kontak', icon: Icons.person_outline),
    MenuFormField(key: 'description', label: 'Catatan aliansi', multiline: true),
  ];

  static const List<MenuFormStatus> _formStatuses = [
    MenuFormStatus('draf', 'Draf'),
    MenuFormStatus('aktif', 'Aktif'),
    MenuFormStatus('batal', 'Batal'),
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
    return status.isEmpty ? 'draf' : status;
  }

  static String statusText(String status) => switch (status) {
        'draf' => 'Draf',
        'aktif' => 'Aktif',
        'batal' => 'Batal',
        _ => statusLabel(status),
      };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('jejaring');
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
        _error = 'Gagal memuat jejaring: $error';
        _loading = false;
      });
    }
  }

  Future<void> _openForm({LocalRecord? record}) async {
    final data = await showMenuForm(
      context,
      title: record == null ? 'Mitra koloni baru' : 'Ubah mitra koloni',
      fields: _fields,
      statuses: _formStatuses,
      initial: record?.data ?? const {},
    );
    if (data == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('jejaring', id: record?.id, data: {...record?.data ?? const {}, ...data});
      await _load();
      messenger.showSnackBar(const SnackBar(content: Text('Mitra koloni tersimpan.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan mitra: $error')));
    }
  }

  Future<void> _setStatus(LocalRecord record, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('jejaring', id: record.id, data: {
        ...record.data,
        'status': status,
        'updated': DateTime.now().toIso8601String(),
      });
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengubah status mitra: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus mitra: $error')));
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
          (label: 'Wilayah', value: recordText(record.data, 'place')),
          (label: 'PIC', value: recordText(record.data, 'contact')),
          (label: 'Status', value: statusText(status)),
          (label: 'Catatan', value: recordText(record.data, 'description')),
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
                    if (status != 'aktif')
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'aktif');
                        },
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Aktifkan'),
                      ),
                    if (status != 'batal')
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'batal');
                        },
                        icon: const Icon(Icons.link_off, size: 18),
                        label: const Text('Batalkan'),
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

  List<String> get _filters => const ['Semua', 'Draf', 'Aktif', 'Batal'];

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
        recordText(record.data, 'place'),
        recordText(record.data, 'contact'),
        recordText(record.data, 'description'),
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
    final active = _items.where((record) => statusOf(record) == 'aktif').length;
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
                          _loading ? 'memuat…' : '${_items.length} mitra · $active aktif',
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
                    label: const Text('Mitra'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Cari koloni, wilayah, atau PIC…',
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
            ? 'Belum ada mitra koloni.\\nCatat aliansi pertama — data tersimpan di situs dan terkirim ke Odoo saat hidup.'
            : 'Tidak ada mitra yang cocok dengan filter/pencarian.',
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
        itemBuilder: (context, index) => _PartnerCard(record: visible[index], onTap: () => _open(visible[index])),
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({required this.record, required this.onTap});

  final LocalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = _JejaringMenuScreenState.statusOf(record);
    final place = recordText(record.data, 'place');
    final contact = recordText(record.data, 'contact');
    final color = switch (status) {
      'aktif' => scheme.tertiary,
      'batal' => scheme.error,
      _ => scheme.primary,
    };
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
                child: const Icon(Icons.hub_outlined, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.title, style: Theme.of(context).textTheme.titleSmall),
                    if (place.isNotEmpty || contact.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          [
                            if (place.isNotEmpty) place,
                            if (contact.isNotEmpty) contact,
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
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            _JejaringMenuScreenState.statusText(status),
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
