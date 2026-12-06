import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/menu_icon.dart';
import '../widgets/record_form_dialog.dart';
import '../widgets/status_views.dart';

/// Menu **Membership**.
///
/// Tampilan: daftar semut terdaftar (nama, koloni, kontak, status) dengan
/// pencarian dan hitungan anggota aktif. Fungsi: daftarkan semut baru,
/// terima/aktifkan, nonaktifkan, ubah, dan hapus; data masuk koleksi
/// `membership` dan tersinkron ke Odoo.
class MembershipMenuScreen extends StatefulWidget {
  const MembershipMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<MembershipMenuScreen> createState() => _MembershipMenuScreenState();
}

class _MembershipMenuScreenState extends State<MembershipMenuScreen> {
  static const List<MenuFormField> _fields = [
    MenuFormField(
      key: 'name',
      label: 'Nama semut',
      required: true,
      icon: Icons.group_add_outlined,
      hint: 'mis. Semut Aisyah',
    ),
    MenuFormField(key: 'colony', label: 'Koloni', icon: Icons.hive_outlined, hint: 'mis. Koloni Namlah Arjasa'),
    MenuFormField(key: 'contact', label: 'Kontak / WhatsApp', icon: Icons.phone_outlined),
    MenuFormField(key: 'description', label: 'Catatan', multiline: true),
  ];

  static const List<MenuFormStatus> _formStatuses = [
    MenuFormStatus('aktif', 'Aktif'),
    MenuFormStatus('menunggu', 'Menunggu'),
    MenuFormStatus('nonaktif', 'Nonaktif'),
  ];

  final TextEditingController _search = TextEditingController();
  List<LocalRecord> _items = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'Semua';
  List<Map<String, dynamic>> _sarangPending = const [];

  static String _employeeName(Map<String, dynamic> m) {
    final e = m['employee_id'];
    if (e is List && e.length > 1) return '${e[1]}';
    if (e is Map) return '${e['display_name'] ?? e['name'] ?? e['id'] ?? ''}';
    return '${e ?? ''}';
  }
  bool _loadingSarang = false;

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
    _load();
    final role = AppScope.of(context).user?.role ?? '';
    if (role == 'ratu' || role == 'admin') _loadSarang();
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
    return status.isEmpty ? 'aktif' : status;
  }

  static String statusText(String status) => switch (status) {
        'aktif' => 'Aktif',
        'menunggu' => 'Menunggu',
        'nonaktif' => 'Nonaktif',
        _ => statusLabel(status),
      };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppScope.of(context).loadRecords('membership');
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
        _error = 'Gagal memuat membership: $error';
        _loading = false;
      });
    }
  }

  Future<void> _loadSarang() async {
    setState(() => _loadingSarang = true);
    try {
      await AppScope.of(context).api.sync();
      final records = await AppScope.of(context).api.records('sarang_membership');
      if (!mounted) return;
      final items = records.map((r) {
        final m = Map<String, dynamic>.from(r.data);
        m['id'] = m['id'] ?? r.odooId ?? r.id;
        m['odoo_id'] = m['odoo_id'] ?? r.odooId;
        return m;
      }).where((m) => '${m['status'] ?? ''}' == 'pending').toList();
      setState(() {
        _sarangPending = items;
        _loadingSarang = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingSarang = false);
    }
  }

  Future<String?> _chooseRole() async {
    String selected = 'member';
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pilih peran baru'),
        content: StatefulBuilder(
          builder: (ctx, setState) => DropdownButton<String>(
            value: selected,
            items: const [
              DropdownMenuItem(value: 'member', child: Text('Semut (member)')),
              DropdownMenuItem(value: 'kasir', child: Text('Kasir')),
              DropdownMenuItem(value: 'surveyor', child: Text('Surveyor')),
              DropdownMenuItem(value: 'kurir', child: Text('Kurir')),
              DropdownMenuItem(value: 'steward', child: Text('Steward (Ratu)')),
            ],
            onChanged: (v) => setState(() => selected = v ?? selected),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, selected), child: const Text('Setujui')),
        ],
      ),
    );
  }

  Future<void> _decideSarang(Map<String, dynamic> m, String action) async {
    final messenger = ScaffoldMessenger.of(context);
    final id = '${m['id']}';
    try {
      if (action == 'approve') {
        final role = await _chooseRole();
        if (role == null) return;
        await AppScope.of(context).api.approveSarangMembership(id, roleCode: role);
      } else if (action == 'reject') {
        await AppScope.of(context).api.rejectSarangMembership(id);
      } else if (action == 'block') {
        await AppScope.of(context).api.blockSarangMembership(id);
      }
      await AppScope.of(context).api.sync();
      await _loadSarang();
      messenger.showSnackBar(const SnackBar(content: Text('Permintaan diperbarui.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<void> _openForm({LocalRecord? record}) async {
    final data = await showMenuForm(
      context,
      title: record == null ? 'Semut baru' : 'Ubah semut',
      fields: _fields,
      statuses: _formStatuses,
      initial: record?.data ?? const {},
    );
    if (data == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('membership', id: record?.id, data: {...record?.data ?? const {}, ...data});
      await _load();
      messenger.showSnackBar(const SnackBar(content: Text('Semut tersimpan.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan semut: $error')));
    }
  }

  Future<void> _setStatus(LocalRecord record, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).saveRecord('membership', id: record.id, data: {
        ...record.data,
        'status': status,
        'updated': DateTime.now().toIso8601String(),
      });
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengubah status semut: $error')));
    }
  }

  Future<void> _delete(LocalRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus semut: $error')));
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
          (label: 'Koloni', value: recordText(record.data, 'colony')),
          (label: 'Kontak', value: recordText(record.data, 'contact')),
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
                    if (status == 'aktif')
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'menunggu');
                        },
                        icon: const Icon(Icons.hourglass_empty, size: 18),
                        label: const Text('Menunggu'),
                      ),
                    if (status != 'nonaktif')
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _setStatus(record, 'nonaktif');
                        },
                        icon: const Icon(Icons.person_off_outlined, size: 18),
                        label: const Text('Nonaktifkan'),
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

  List<String> get _filters => const ['Semua', 'Aktif', 'Menunggu', 'Nonaktif'];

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
        recordText(record.data, 'colony'),
        recordText(record.data, 'contact'),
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
                          _loading ? 'memuat…' : '${_items.length} semut · $active aktif',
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
                    label: const Text('Semut'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Cari semut, koloni, atau kontak…',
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
        if (_loadingSarang || _sarangPending.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Permintaan akses (Odoo)', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                if (_loadingSarang) const LinearProgressIndicator(),
                for (final m in _sarangPending)
                  Card(
                    child: ListTile(
                      title: Text(_employeeName(m)),
                      subtitle: Text('Status: ${m['status']} · Peran: ${m['role_code']}'),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          TextButton(onPressed: () => _decideSarang(m, 'approve'), child: const Text('Setujui')),
                          TextButton(onPressed: () => _decideSarang(m, 'reject'), child: const Text('Tolak')),
                          TextButton(onPressed: () => _decideSarang(m, 'block'), child: const Text('Blokir')),
                        ],
                      ),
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
    if (visible.isEmpty) {
      return EmptyView(
        message: _items.isEmpty
            ? 'Belum ada semut terdaftar.\\nDaftarkan semut pertama — data tersimpan di situs dan terkirim ke Odoo saat hidup.'
            : 'Tidak ada semut yang cocok dengan filter/pencarian.',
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
        itemBuilder: (context, index) => _MemberCard(record: visible[index], onTap: () => _open(visible[index])),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.record, required this.onTap});

  final LocalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = _MembershipMenuScreenState.statusOf(record);
    final colony = recordText(record.data, 'colony');
    final contact = recordText(record.data, 'contact');
    final color = switch (status) {
      'aktif' => scheme.tertiary,
      'menunggu' => scheme.secondary,
      _ => scheme.outline,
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
                child: const Icon(Icons.group_add_outlined, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.title, style: Theme.of(context).textTheme.titleSmall),
                    if (colony.isNotEmpty || contact.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          [
                            if (colony.isNotEmpty) colony,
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
                            _MembershipMenuScreenState.statusText(status),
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
