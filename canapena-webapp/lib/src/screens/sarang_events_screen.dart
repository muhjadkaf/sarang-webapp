import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';

/// Mini-app **Event Audit (Odoo)** via gateway `/v1/events`.
class SarangEventsScreen extends StatefulWidget {
  const SarangEventsScreen({super.key});

  @override
  State<SarangEventsScreen> createState() => _SarangEventsScreenState();
}

class _SarangEventsScreenState extends State<SarangEventsScreen> {
  final LocalApi _api = LocalApi();

  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];
  int _after = 0;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) _after = 0;
    setState(() { _busy = true; _error = null; });
    try {
      await _api.sync();
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/records/sarang_event'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final list = body is Map ? (body['items'] ?? []) : (body is List ? body : []);
      final newItems = (list as List).whereType<Map>().map((e) {
        final m = Map<String, dynamic>.from(e);
        final d = m['data'];
        if (d is Map) {
          final merged = Map<String, dynamic>.from(d);
          merged['id'] = merged['id'] ?? m['id'] ?? m['odoo_id'];
          merged['odoo_id'] = merged['odoo_id'] ?? m['odoo_id'];
          return merged;
        }
        return m;
      }).toList();
      setState(() {
        if (reset) {
          _items = newItems;
        } else {
          _items = [..._items, ...newItems];
        }
        if (newItems.isNotEmpty) {
          _after = newItems.map((e) => (e['seq'] as num?)?.toInt() ?? 0).fold<int>(_after, (a, b) => b > a ? b : a);
        }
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
    _load(reset: true);
  }

  Future<void> _createEvent() async {
    final typeCtrl = TextEditingController(text: 'mission.created');
    final subjectCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Event manual'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: typeCtrl, decoration: const InputDecoration(labelText: 'Tipe event')),
            TextField(controller: subjectCtrl, decoration: const InputDecoration(labelText: 'Subject')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() { _busy = true; _error = null; });
    try {
      final uri = Uri.parse('${_api.baseUrl}/api/sarang/events');
      final response = await http.post(
        uri,
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'type': typeCtrl.text.trim(), 'subject': subjectCtrl.text.trim()}),
      );
      if (response.statusCode >= 400) {
        final body = jsonDecode(response.body);
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      await _load(reset: true);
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
              const Icon(Icons.history_outlined),
              const SizedBox(width: 8),
              Expanded(child: Text('Event Audit (Odoo)', style: Theme.of(context).textTheme.titleMedium)),
              IconButton(onPressed: _busy ? null : () => _load(reset: true), icon: const Icon(Icons.refresh)),
              IconButton(onPressed: _busy ? null : _createEvent, icon: const Icon(Icons.add)),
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
                      ? const Center(child: Text('Belum ada event.'))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.bolt_outlined),
                                title: Text('${item['type'] ?? '-'}'),
                                subtitle: Text('${item['subject'] ?? ''} · seq ${item['seq'] ?? ''}'),
                                trailing: Text('${item['at'] ?? ''}', style: const TextStyle(fontSize: 10)),
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}
