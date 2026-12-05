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
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/sarang/resources?limit=200'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final list = body is List ? body : (body is Map ? (body['items'] ?? body['data'] ?? []) : []);
      setState(() {
        _items = (list as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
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
                                subtitle: Text('${item['kind'] ?? ''}'),
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}
