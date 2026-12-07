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
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/records/sarang_products'));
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
            merged['code'] = merged['code'] ?? merged['default_code'] ?? '';
            merged['price'] = merged['price'] ?? merged['list_price'] ?? 0;
            return merged;
          }
          return m;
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

  Future<void> _createProduct() async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final categoryCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Produk baru'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama')),
            TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Kode')),
            TextField(controller: priceCtrl, decoration: const InputDecoration(labelText: 'Harga'), keyboardType: TextInputType.number),
            TextField(controller: categoryCtrl, decoration: const InputDecoration(labelText: 'Kategori')),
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
      final uri = Uri.parse('${_api.baseUrl}/api/sarang/products');
      final response = await http.post(
        uri,
        headers: {'content-type': 'application/json'},
        body: jsonEncode({
          'name': nameCtrl.text.trim(),
          'code': codeCtrl.text.trim(),
          'price': double.tryParse(priceCtrl.text.trim()) ?? 0,
          'category': categoryCtrl.text.trim(),
        }),
      );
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
              const Icon(Icons.shopping_bag_outlined),
              const SizedBox(width: 8),
              Expanded(child: Text('Katalog Produk (Odoo)', style: Theme.of(context).textTheme.titleMedium)),
              IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
              IconButton(onPressed: _busy ? null : _createProduct, icon: const Icon(Icons.add)),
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
