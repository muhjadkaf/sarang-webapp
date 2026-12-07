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
      await _api.sync();
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/records/teater'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final list = body is Map ? (body['items'] ?? []) : (body is List ? body : []);
      setState(() { _items = (list as List).whereType<Map>().map((e) {
        final m = Map<String, dynamic>.from(e);
        final data = m['data'];
        if (data is Map) {
          final merged = Map<String, dynamic>.from(data);
          merged['slug'] = merged['slug'] ?? m['slug'];
          merged['id'] = merged['id'] ?? m['id'];
          return merged;
        }
        return m;
      }).toList(); });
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

  Future<void> _editTheater(Map<String, dynamic> item) async {
    final slug = item['slug']?.toString();
    if (slug == null || slug.isEmpty) return;
    final nameCtrl = TextEditingController(text: item['title']?.toString() ?? item['name']?.toString() ?? '');
    final channelCtrl = TextEditingController(text: item['channel']?.toString() ?? '');
    final usernameCtrl = TextEditingController(text: item['tiktok_username']?.toString() ?? '');
    final storyUrlCtrl = TextEditingController(text: item['story_url']?.toString() ?? '');
    final noteCtrl = TextEditingController(text: '');
    String brand = item['brand']?.toString() ?? 'lokal';
    bool active = item['active'] != false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: const Text('Ubah teater'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama')),
              DropdownButtonFormField<String>(
                initialValue: brand,
                decoration: const InputDecoration(labelText: 'Brand'),
                items: const [
                  DropdownMenuItem(value: 'lokal', child: Text('LOKAL')),
                  DropdownMenuItem(value: 'alkaff', child: Text('ALKAFF')),
                  DropdownMenuItem(value: 'retro', child: Text('Retro')),
                ],
                onChanged: (v) { if (v != null) setSt(() => brand = v); },
              ),
              TextField(controller: channelCtrl, decoration: const InputDecoration(labelText: 'Kanal')),
              TextField(controller: usernameCtrl, decoration: const InputDecoration(labelText: 'Username TikTok')),
              TextField(controller: storyUrlCtrl, decoration: const InputDecoration(labelText: 'URL tayang')),
              TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Catatan'), maxLines: 3),
              SwitchListTile(title: const Text('Aktif'), value: active, onChanged: (v) => setSt(() => active = v)),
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
        'name': nameCtrl.text.trim(),
        'brand': brand,
        'channel': channelCtrl.text.trim(),
        'tiktok_username': usernameCtrl.text.trim(),
        'story_url': storyUrlCtrl.text.trim(),
        'note': noteCtrl.text.trim(),
        'active': active,
      };
      final response = await http.put(
        Uri.parse('${_api.baseUrl}/api/sarang/theaters/$slug'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode(payload),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _load();
      if (_selectedSlug == slug) await _detailOf(slug);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengubah: $e')));
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }

  Future<void> _archiveTheater(Map<String, dynamic> item) async {
    final slug = item['slug']?.toString();
    if (slug == null || slug.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Arsipkan teater'),
        content: Text('Arsipkan teater ${item['title'] ?? slug}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Arsipkan')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() { _busy = true; });
    try {
      final response = await http.delete(Uri.parse('${_api.baseUrl}/api/sarang/theaters/$slug'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _load();
      if (_selectedSlug == slug) setState(() { _selectedSlug = null; _detail = null; _scenes = const []; });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengarsipkan: $e')));
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }

  Future<void> _continueSession(Map<String, dynamic> theater) async {
    final slug = theater['slug']?.toString();
    if (slug == null || slug.isEmpty) return;
    setState(() { _busy = true; _error = null; });
    try {
      final response = await http.post(
        Uri.parse('${_api.baseUrl}/api/sarang/theaters/$slug/session/continue'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({}),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _load();
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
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
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(onPressed: _busy ? null : () => _continueSession(t), icon: const Icon(Icons.play_arrow_outlined), tooltip: 'Lanjutkan sesi'),
                                          IconButton(onPressed: _busy ? null : () => _editTheater(t), icon: const Icon(Icons.edit_outlined), tooltip: 'Ubah'),
                                          IconButton(onPressed: _busy ? null : () => _archiveTheater(t), icon: const Icon(Icons.archive_outlined), tooltip: 'Arsipkan'),
                                          const Icon(Icons.chevron_right),
                                        ],
                                      ),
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
