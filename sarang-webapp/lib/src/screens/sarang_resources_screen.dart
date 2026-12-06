import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';

/// Mini-app **Sumber Daya Koloni** (Odoo `sarang.resource` via gateway).
class SarangResourcesScreen extends StatefulWidget {
  const SarangResourcesScreen({super.key});

  @override
  State<SarangResourcesScreen> createState() => _SarangResourcesScreenState();
}

class _SarangResourcesScreenState extends State<SarangResourcesScreen> {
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
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/records/sarang_resource'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final list = body is Map ? (body['items'] ?? body['data'] ?? []) : (body is List ? body : []);
      setState(() {
        _items = (list as List).whereType<Map>().map((e) {
          final row = Map<String, dynamic>.from(e);
          final data = row['data'];
          if (data is Map) {
            final merged = Map<String, dynamic>.from(data);
            merged['id'] = merged['id'] ?? row['id'];
            merged['odoo_id'] = merged['odoo_id'] ?? row['odoo_id'];
            return merged;
          }
          return row;
        }).toList();
      });
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _submit({Map<String, dynamic>? existing}) async {
    final nameController = TextEditingController(text: existing?['name']?.toString() ?? '');
    String kind = existing?['kind']?.toString() ?? 'commodity';
    final unitController = TextEditingController(text: existing?['unit']?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null ? 'Tambah Sumber Daya' : 'Ubah Sumber Daya'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nama')),
            DropdownButtonFormField<String>(
              initialValue: kind,
              decoration: const InputDecoration(labelText: 'Jenis'),
              items: const [
                DropdownMenuItem(value: 'commodity', child: Text('Komoditas')),
                DropdownMenuItem(value: 'facility', child: Text('Fasilitas')),
              ],
              onChanged: (v) { if (v != null) kind = v; },
            ),
            TextField(controller: unitController, decoration: const InputDecoration(labelText: 'Satuan')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() { _busy = true; _error = null; });
    try {
      final payload = {
        'name': nameController.text.trim(),
        'kind': kind,
        'unit': unitController.text.trim(),
      };
      final uri = existing == null
          ? Uri.parse('${_api.baseUrl}/api/sarang/resources')
          : Uri.parse('${_api.baseUrl}/api/sarang/resources/${Uri.encodeComponent('${existing['odoo_id'] ?? existing['id']}')}');
      final response = existing == null
          ? await http.post(uri, headers: {'content-type': 'application/json'}, body: jsonEncode(payload))
          : await http.put(uri, headers: {'content-type': 'application/json'}, body: jsonEncode(payload));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _api.sync();
      await _load();
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Sumber Daya'),
        content: Text('Hapus ${item['name'] ?? item['id']}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() { _busy = true; _error = null; });
    try {
      final uri = Uri.parse('${_api.baseUrl}/api/sarang/resources/${Uri.encodeComponent('${item['odoo_id'] ?? item['id']}')}');
      final response = await http.delete(uri);
      if (response.statusCode >= 400) {
        final body = jsonDecode(response.body);
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _api.sync();
      await _load();
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              const Icon(Icons.inventory_2_outlined),
              const SizedBox(width: 8),
              Expanded(child: Text('Sumber Daya Koloni (Odoo)', style: Theme.of(context).textTheme.titleMedium)),
              IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
              IconButton(onPressed: _busy ? null : () => _submit(), icon: const Icon(Icons.add)),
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
                      ? const Center(child: Text('Belum ada sumber daya.'))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.category_outlined),
                                title: Text('${item['name'] ?? item['id'] ?? '-'}'),
                                subtitle: Text('${item['kind'] ?? ''}${item['unit'] != null ? ' · ${item['unit']}' : ''}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(onPressed: _busy ? null : () => _submit(existing: item), icon: const Icon(Icons.edit_outlined)),
                                    IconButton(onPressed: _busy ? null : () => _delete(item), icon: const Icon(Icons.delete_outline)),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}