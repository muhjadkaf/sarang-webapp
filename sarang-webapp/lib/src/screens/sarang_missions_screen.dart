import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';

/// Mini-app **Misi (Odoo)** via gateway `/v1/missions` (baca + tulis).
class SarangMissionsScreen extends StatefulWidget {
  const SarangMissionsScreen({super.key});

  @override
  State<SarangMissionsScreen> createState() => _SarangMissionsScreenState();
}

class _SarangMissionsScreenState extends State<SarangMissionsScreen> {
  final LocalApi _api = LocalApi();

  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];
  int? _myEmployeeId;
  bool _onlyMine = false;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; });
    try {
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/records/misi'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final list = body is Map ? (body['items'] ?? []) : (body is List ? body : []);
      setState(() {
        _items = (list as List).whereType<Map>().map((e) {
          final m = Map<String, dynamic>.from(e);
          final data = m['data'];
          if (data is Map) {
            final merged = Map<String, dynamic>.from(data);
            merged['id'] = merged['id'] ?? m['id'];
            merged['odoo_id'] = merged['odoo_id'] ?? m['odoo_id'];
            return merged;
          }
          return m;
        }).toList();
      });
      // Tentukan employee id pengguna saat ini dari cache membership.
      try {
        final memResp = await http.get(Uri.parse('${_api.baseUrl}/api/records/membership'));
        if (memResp.statusCode < 400) {
          final memBody = jsonDecode(memResp.body);
          final memList = memBody is Map ? (memBody['items'] ?? []) : (memBody is List ? memBody : []);
          for (final e in (memList as List).whereType<Map>()) {
            final m = Map<String, dynamic>.from(e);
            final data = m['data'] is Map ? Map<String, dynamic>.from(m['data']) : m;
            final eid = data['employee_id'];
            if (eid is int) { _myEmployeeId = eid; break; }
            if (eid is num) { _myEmployeeId = eid.toInt(); break; }
          }
        }
      } catch (_) {}
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  Future<void> _create() async {
    final titleCtrl = TextEditingController();
    final templateCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Misi baru (Odoo)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul (wajib)')),
              TextField(controller: templateCtrl, decoration: const InputDecoration(labelText: 'Kode template')),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Deskripsi'), maxLines: 3),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final title = titleCtrl.text.trim();
    if (title.isEmpty) return;
    setState(() { _busy = true; });
    try {
      final response = await http.post(
        Uri.parse('${_api.baseUrl}/api/sarang/missions'),
        headers: {'content-type': 'application/json', 'Idempotency-Key': 'sarang-${DateTime.now().microsecondsSinceEpoch}'},
        body: jsonEncode({
          'title': title,
          if (templateCtrl.text.trim().isNotEmpty) 'template': templateCtrl.text.trim(),
          if (descCtrl.text.trim().isNotEmpty) 'description': descCtrl.text.trim(),
        }),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _api.sync();
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }

  Future<void> _confirm(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id == null) return;
    final evidenceCtrl = TextEditingController();
    String result = 'confirmed';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: const Text('Konfirmasi misi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: result,
              items: const [
                DropdownMenuItem(value: 'confirmed', child: Text('Disetujui')),
                DropdownMenuItem(value: 'disputed', child: Text('Disengketakan')),
              ],
              onChanged: (v) => setSt(() => result = v ?? 'confirmed'),
            ),
            const SizedBox(height: 8),
            TextField(controller: evidenceCtrl, decoration: const InputDecoration(labelText: 'Bukti (opsional)'), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kirim')),
        ],
      )),
    );
    if (ok != true || !mounted) return;
    setState(() { _busy = true; });
    try {
      final ev = evidenceCtrl.text.trim();
      if (ev.isNotEmpty) {
        final r1 = await http.post(
          Uri.parse('${_api.baseUrl}/api/sarang/missions/$id/confirmations/evidence'),
          headers: {'content-type': 'application/json', 'Idempotency-Key': 'sarang-${DateTime.now().microsecondsSinceEpoch}'},
          body: jsonEncode({'evidence': ev}),
        );
        if (r1.statusCode >= 400) {
          final b = jsonDecode(r1.body);
          throw Exception(b is Map ? (b['detail'] ?? b['title'] ?? r1.body) : r1.body);
        }
      }
      final r2 = await http.post(
        Uri.parse('${_api.baseUrl}/api/sarang/missions/$id/confirmations'),
        headers: {'content-type': 'application/json', 'Idempotency-Key': 'sarang-${DateTime.now().microsecondsSinceEpoch}'},
        body: jsonEncode({'result': result, 'evidence': ev}),
      );
      final b2 = jsonDecode(r2.body);
      if (r2.statusCode >= 400) throw Exception(b2 is Map ? (b2['detail'] ?? b2['title'] ?? r2.body) : r2.body);
      await _api.sync();
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal konfirmasi: $e')));
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }

  Future<void> _transition(Map<String, dynamic> item, String action) async {
    final id = item['id'];
    if (id == null) return;
    setState(() { _busy = true; });
    try {
      final response = await http.post(
        Uri.parse('${_api.baseUrl}/api/sarang/missions/$id/transitions'),
        headers: {'content-type': 'application/json', 'Idempotency-Key': 'sarang-${DateTime.now().microsecondsSinceEpoch}'},
        body: jsonEncode({'action': action}),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _api.sync();
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal transisi: $e')));
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id == null) return;
    final titleCtrl = TextEditingController(text: item['title']?.toString() ?? '');
    final descCtrl = TextEditingController(text: item['description']?.toString() ?? '');
    final dueCtrl = TextEditingController(text: item['due']?.toString() ?? '');
    bool proofRequired = item['proof_required'] == true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: const Text('Ubah misi'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul')),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Deskripsi'), maxLines: 3),
              TextField(controller: dueCtrl, decoration: const InputDecoration(labelText: 'Tenggat (ISO)')),
              SwitchListTile(
                title: const Text('Wajib bukti'),
                value: proofRequired,
                onChanged: (v) => setSt(() => proofRequired = v),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      )),
    );
    if (ok != true || !mounted) return;
    setState(() { _busy = true; });
    try {
      final payload = <String, dynamic>{
        if (titleCtrl.text.trim().isNotEmpty) 'title': titleCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'due': dueCtrl.text.trim().isEmpty ? null : dueCtrl.text.trim(),
        'proof_required': proofRequired,
      };
      final response = await http.put(
        Uri.parse('${_api.baseUrl}/api/sarang/missions/$id'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode(payload),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _api.sync();
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengubah: $e')));
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan/arsipkan misi'),
        content: Text('Batalkan misi ${item['title'] ?? id}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Batalkan')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() { _busy = true; });
    try {
      final response = await http.delete(Uri.parse('${_api.baseUrl}/api/sarang/missions/$id'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _api.sync();
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal membatalkan: $e')));
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }

  List<Map<String, dynamic>> _filteredItems() {
    if (!_onlyMine || _myEmployeeId == null) return _items;
    return _items.where((m) => m['assigned_to_id'] == _myEmployeeId).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _busy ? null : _create,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.flag_outlined),
                const SizedBox(width: 8),
                Expanded(child: Text('Misi (Odoo)', style: Theme.of(context).textTheme.titleMedium)),
                IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text('Hanya misi saya'),
                const SizedBox(width: 8),
                Switch(
                  value: _onlyMine,
                  onChanged: (v) => setState(() => _onlyMine = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: _busy && _items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!, textAlign: TextAlign.center)))
                    : _filteredItems().isEmpty
                        ? const Center(child: Text('Belum ada misi.'))
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _filteredItems().length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = _filteredItems()[index];
                              return Card(
                                child: ListTile(
                                  title: Text('${item['title'] ?? item['id'] ?? '-'}'),
                                  subtitle: Text('${item['template_name'] ?? item['template'] ?? ''} · ${item['assigned_to_name'] ?? ''} · ${item['state'] ?? ''}'),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (v) {
                                      if (v == 'edit') {
                                        _edit(item);
                                      } else if (v == 'confirm') {
                                        _confirm(item);
                                      } else if (v == 'delete') {
                                        _delete(item);
                                      } else {
                                        _transition(item, v);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'edit', child: Text('Ubah')),
                                      PopupMenuItem(value: 'accept', child: Text('Terima')),
                                      PopupMenuItem(value: 'start', child: Text('Mulai')),
                                      PopupMenuItem(value: 'report_done', child: Text('Lapor selesai')),
                                      PopupMenuItem(value: 'confirm', child: Text('Konfirmasi (bukti)')),
                                      PopupMenuItem(value: 'reopen', child: Text('Buka ulang')),
                                      PopupMenuItem(value: 'cancel', child: Text('Batalkan')),
                                      PopupMenuItem(value: 'delete', child: Text('Hapus/arsipkan')),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
