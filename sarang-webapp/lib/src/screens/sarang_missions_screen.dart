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

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; });
    try {
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/sarang/missions?limit=200'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final list = body is Map ? (body['items'] ?? []) : (body is List ? body : []);
      setState(() {
        _items = (list as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      });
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
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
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
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal transisi: $e')));
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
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
          Expanded(
            child: _busy && _items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!, textAlign: TextAlign.center)))
                    : _items.isEmpty
                        ? const Center(child: Text('Belum ada misi.'))
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _items.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = _items[index];
                              return Card(
                                child: ListTile(
                                  title: Text('${item['title'] ?? item['id'] ?? '-'}'),
                                  subtitle: Text('${item['template'] ?? ''} · ${item['state'] ?? ''}'),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (v) => _transition(item, v),
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'accept', child: Text('Terima')),
                                      PopupMenuItem(value: 'start', child: Text('Mulai')),
                                      PopupMenuItem(value: 'report_done', child: Text('Lapor selesai')),
                                      PopupMenuItem(value: 'reopen', child: Text('Buka ulang')),
                                      PopupMenuItem(value: 'cancel', child: Text('Batalkan')),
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
