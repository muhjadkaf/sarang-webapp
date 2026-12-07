import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';

/// Mini-app **Info & Pengaturan Koloni (Odoo)** via gateway `/v1/colony`.
class SarangColonyScreen extends StatefulWidget {
  const SarangColonyScreen({super.key});

  @override
  State<SarangColonyScreen> createState() => _SarangColonyScreenState();
}

class _SarangColonyScreenState extends State<SarangColonyScreen> {
  final LocalApi _api = LocalApi();

  bool _busy = false;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; _data = null; });
    try {
      await _api.sync();
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/records/koloni'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final list = body is Map ? (body['items'] ?? []) : (body is List ? body : []);
      Map<String, dynamic>? data;
      if ((list as List).isNotEmpty) {
        final rec = (list).firstWhere((e) => e is Map, orElse: () => null);
        if (rec is Map) {
          final m = Map<String, dynamic>.from(rec);
          final d = m['data'];
          if (d is Map) {
            final merged = Map<String, dynamic>.from(d);
            merged['id'] = merged['id'] ?? m['id'] ?? m['odoo_id'];
            merged['odoo_id'] = merged['odoo_id'] ?? m['odoo_id'];
            merged['code'] = merged['code'] ?? merged['sarang_code'] ?? '';
            merged['status'] = merged['status'] ?? merged['sarang_status'] ?? 'draft';
            merged['host'] = merged['host'] ?? merged['sarang_host'];
            data = merged;
          } else {
            data = m;
          }
        }
      }
      setState(() { _data = data; });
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

  Future<void> _edit() async {
    if (_data == null) return;
    final nameController = TextEditingController(text: _data!['name']?.toString() ?? '');
    final codeController = TextEditingController(text: _data!['code']?.toString() ?? '');
    final hostController = TextEditingController(text: _data!['host']?.toString() ?? '');
    String status = _data!['status']?.toString() ?? 'draft';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ubah Koloni'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nama')),
              TextField(controller: codeController, decoration: const InputDecoration(labelText: 'Kode')),
              TextField(controller: hostController, decoration: const InputDecoration(labelText: 'Host')),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'draft', child: Text('Draf')),
                  DropdownMenuItem(value: 'active', child: Text('Aktif')),
                  DropdownMenuItem(value: 'suspended', child: Text('Ditangguhkan')),
                  DropdownMenuItem(value: 'archived', child: Text('Diarsipkan')),
                ],
                onChanged: (v) { if (v != null) setDialogState(() { status = v; }); },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    setState(() { _busy = true; _error = null; });
    try {
      final payload = {
        'name': nameController.text.trim(),
        'code': codeController.text.trim(),
        'host': hostController.text.trim(),
        'status': status,
      };
      final response = await http.put(
        Uri.parse('${_api.baseUrl}/api/sarang/colony'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode(payload),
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
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.apartment_outlined),
              const SizedBox(width: 8),
              Text('Info & Pengaturan Koloni (Odoo)', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
              IconButton(onPressed: _busy || _data == null ? null : _edit, icon: const Icon(Icons.edit_outlined)),
            ],
          ),
          const SizedBox(height: 12),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          if (_data != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _data!.entries.map((e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 160, child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold))),
                        Expanded(child: SelectableText('${e.value}')),
                      ],
                    ),
                  )).toList(),
                ),
              ),
            ),
          if (!_busy && _data == null && _error == null) const Center(child: Text('Belum ada data koloni.')),
        ],
      ),
    );
  }
}