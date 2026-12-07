import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';

/// Mini-app **QR (Odoo)** via gateway `/v1/qr/*`.
class SarangQrScreen extends StatefulWidget {
  const SarangQrScreen({super.key});

  @override
  State<SarangQrScreen> createState() => _SarangQrScreenState();
}

class _SarangQrScreenState extends State<SarangQrScreen> {
  final LocalApi _api = LocalApi();

  final TextEditingController _subject = TextEditingController();
  final TextEditingController _kind = TextEditingController(text: 'generic');
  final TextEditingController _code = TextEditingController();

  bool _busy = false;
  String? _error;
  String? _result;

  @override
  void dispose() {
    _subject.dispose();
    _kind.dispose();
    _code.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() { _busy = true; _error = null; _result = null; });
    try {
      final response = await http.post(
        Uri.parse('${_api.baseUrl}/api/sarang/qr/generate'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'subject': _subject.text.trim(), 'kind': _kind.text.trim().isEmpty ? 'generic' : _kind.text.trim()}),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final code = body is Map ? (body['code'] ?? '') : '';
      _code.text = '$code';
      setState(() { _result = const JsonEncoder.withIndent('  ').convert(body); });
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  Future<void> _verify() async {
    setState(() { _busy = true; _error = null; _result = null; });
    try {
      final response = await http.post(
        Uri.parse('${_api.baseUrl}/api/sarang/qr/verify'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'code': _code.text.trim()}),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      setState(() { _result = const JsonEncoder.withIndent('  ').convert(body); });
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
      child: ListView(
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_outlined),
              const SizedBox(width: 8),
              Text('QR (Odoo)', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          TextField(controller: _subject, decoration: const InputDecoration(labelText: 'Subject (wajib)')),
          const SizedBox(height: 8),
          TextField(controller: _kind, decoration: const InputDecoration(labelText: 'Kind')),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: _busy ? null : _generate, child: const Text('Generate QR')),
          const SizedBox(height: 16),
          TextField(controller: _code, decoration: const InputDecoration(labelText: 'Kode QR')),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: _busy ? null : _verify, child: const Text('Verifikasi QR')),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          if (_result != null) Padding(padding: const EdgeInsets.only(top: 12), child: SelectableText(_result!)),
        ],
      ),
    );
  }
}
