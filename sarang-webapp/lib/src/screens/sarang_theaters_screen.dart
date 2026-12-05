import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';

/// Mini-app **Teater (Odoo)** via gateway `/v1/theaters` (baca + tulis).
class SarangTheatersScreen extends StatefulWidget {
  const SarangTheatersScreen({super.key});

  @override
  State<SarangTheatersScreen> createState() => _SarangTheatersScreenState();
}

class _SarangTheatersScreenState extends State<SarangTheatersScreen> {
  final LocalApi _api = LocalApi();

  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];
  Map<String, dynamic>? _detail;
  List<Map<String, dynamic>> _scenes = const [];
  String? _selectedSlug;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; _detail = null; _scenes = const []; _selectedSlug = null; });
    try {
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/sarang/theaters'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final list = body is Map ? (body['items'] ?? []) : (body is List ? body : []);
      setState(() { _items = (list as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(); });
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  Future<void> _detailOf(String slug) async {
    setState(() { _busy = true; _error = null; });
    try {
      final d = await http.get(Uri.parse('${_api.baseUrl}/api/sarang/theaters/$slug'));
      final db = jsonDecode(d.body);
      if (d.statusCode >= 400) throw Exception(db is Map ? (db['detail'] ?? db['title'] ?? d.body) : d.body);
      final s = await http.get(Uri.parse('${_api.baseUrl}/api/sarang/theaters/$slug/scenes'));
      final sb = jsonDecode(s.body);
      final scenes = (sb is Map ? (sb['items'] ?? []) : (sb is List ? sb : [])) as List;
      setState(() {
        _detail = db is Map ? Map<String, dynamic>.from(db) : null;
        _scenes = scenes.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _selectedSlug = slug;
      });
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  Future<void> _createTheater() async {
    final nameCtrl = TextEditingController();
    final slugCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Teater baru (Odoo)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama (wajib)')),
            TextField(controller: slugCtrl, decoration: const InputDecoration(labelText: 'Slug (wajib)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() { _busy = true; });
    try {
      final response = await http.post(
        Uri.parse('${_api.baseUrl}/api/sarang/theaters'),
        headers: {'content-type': 'application/json', 'Idempotency-Key': 'sarang-${DateTime.now().microsecondsSinceEpoch}'},
        body: jsonEncode({'name': nameCtrl.text.trim(), 'slug': slugCtrl.text.trim()}),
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

  Future<void> _publishScene() async {
    if (_selectedSlug == null) return;
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adegan baru'),
        content: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama adegan (wajib)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Terbitkan')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() { _busy = true; });
    try {
      final response = await http.post(
        Uri.parse('${_api.baseUrl}/api/sarang/theaters/$_selectedSlug/scenes'),
        headers: {'content-type': 'application/json', 'Idempotency-Key': 'sarang-${DateTime.now().microsecondsSinceEpoch}'},
        body: jsonEncode({'name': nameCtrl.text.trim()}),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _detailOf(_selectedSlug!);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menerbitkan: $e')));
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _busy ? null : _createTheater,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.theater_comedy_outlined),
                const SizedBox(width: 8),
                Expanded(child: Text('Teater (Odoo)', style: Theme.of(context).textTheme.titleMedium)),
                if (_selectedSlug != null)
                  IconButton(onPressed: _busy ? null : _publishScene, icon: const Icon(Icons.movie_creation_outlined), tooltip: 'Terbitkan adegan'),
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
                        ? const Center(child: Text('Belum ada teater.'))
                        : ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              ..._items.map((t) => Card(
                                    child: ListTile(
                                      title: Text('${t['name'] ?? t['slug'] ?? '-'}'),
                                      subtitle: Text('${t['slug'] ?? ''} · ${t['state'] ?? ''}'),
                                      trailing: const Icon(Icons.chevron_right),
                                      onTap: () => _detailOf('${t['slug']}'),
                                    ),
                                  )),
                              if (_detail != null) ...[
                                const SizedBox(height: 12),
                                Text('Detail', style: Theme.of(context).textTheme.titleSmall),
                                Card(child: Padding(padding: const EdgeInsets.all(12), child: SelectableText(const JsonEncoder.withIndent('  ').convert(_detail)))),
                              ],
                              if (_scenes.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text('Adegan', style: Theme.of(context).textTheme.titleSmall),
                                ..._scenes.map((s) => Card(child: ListTile(title: Text('${s['name'] ?? s['id'] ?? '-'}')))),
                              ],
                            ],
                          ),
          ),
        ],
      ),
    );
  }
}
