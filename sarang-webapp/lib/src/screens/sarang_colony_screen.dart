import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';

/// Mini-app **Info Koloni (Odoo)** via gateway `/v1/colony`.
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
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/sarang/colony'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      setState(() { _data = body is Map ? Map<String, dynamic>.from(body) : null; });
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
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.apartment_outlined),
              const SizedBox(width: 8),
              Text('Info Koloni (Odoo)', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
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
                        SizedBox(width: 120, child: Text('${e.key}', style: const TextStyle(fontWeight: FontWeight.bold))),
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
