import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';

/// Layar verifikasi integrasi Sarang API (Odoo /v1/*).
class SarangApiScreen extends StatefulWidget {
  const SarangApiScreen({super.key});

  @override
  State<SarangApiScreen> createState() => _SarangApiScreenState();
}

class _SarangApiScreenState extends State<SarangApiScreen> {
  final LocalApi _api = LocalApi();
  final TextEditingController _identifier = TextEditingController();
  final TextEditingController _password = TextEditingController();

  bool _busy = false;
  String? _error;
  String? _result;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() { _busy = true; _error = null; _result = null; });
    try {
      final response = await http.post(
        Uri.parse('${_api.baseUrl}/api/sarang/token'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'identifier': _identifier.text.trim(), 'password': _password.text}),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body['detail'] ?? body['title'] ?? response.body);
      }
      setState(() { _result = 'Token diterbitkan: ${body['token'] ?? '(ok)'}'; });
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  Future<void> _me() async {
    setState(() { _busy = true; _error = null; _result = null; });
    try {
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/sarang/workers/me'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body['detail'] ?? body['title'] ?? response.body);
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: _identifier, decoration: const InputDecoration(labelText: 'Identifier (email/HP/Semut-ID)')),
          const SizedBox(height: 8),
          TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
          const SizedBox(height: 12),
          Row(
            children: [
              ElevatedButton(onPressed: _busy ? null : _login, child: const Text('Login Sarang')),
              const SizedBox(width: 8),
              ElevatedButton(onPressed: _busy ? null : _me, child: const Text('Cek Identitas')),
            ],
          ),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          if (_result != null) Padding(padding: const EdgeInsets.only(top: 12), child: SelectableText(_result!)),
        ],
      ),
    );
  }
}
