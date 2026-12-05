import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';

/// Mini-app **Katalog Produk (Odoo)** via gateway `/v1/products`.
class SarangProductsScreen extends StatefulWidget {
  const SarangProductsScreen({super.key});

  @override
  State<SarangProductsScreen> createState() => _SarangProductsScreenState();
}

class _SarangProductsScreenState extends State<SarangProductsScreen> {
  final LocalApi _api = LocalApi();

  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; });
    try {
      final q = _query.text.trim();
      final uri = Uri.parse('${_api.baseUrl}/api/sarang/products?limit=200${q.isNotEmpty ? '&q=${Uri.encodeQueryComponent(q)}' : ''}');
      final response = await http.get(uri);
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
              const Icon(Icons.shopping_bag_outlined),
              const SizedBox(width: 8),
              Expanded(child: Text('Katalog Produk (Odoo)', style: Theme.of(context).textTheme.titleMedium)),
              IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _query,
            decoration: const InputDecoration(labelText: 'Cari produk', prefixIcon: Icon(Icons.search)),
            onSubmitted: (_) => _load(),
          ),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1),
        Expanded(
          child: _busy && _items.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!, textAlign: TextAlign.center)))
                  : _items.isEmpty
                      ? const Center(child: Text('Belum ada produk.'))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.inventory_2_outlined),
                                title: Text('${item['name'] ?? item['id'] ?? '-'}'),
                                subtitle: Text('${item['code'] ?? ''} · ${item['category'] ?? ''}'),
                                trailing: Text('${item['price'] ?? ''} ${item['currency'] ?? ''}'),
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}
