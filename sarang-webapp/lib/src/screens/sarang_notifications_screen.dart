import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';
import '../api/session_store.dart';

class SarangNotificationsScreen extends StatefulWidget {
  const SarangNotificationsScreen({super.key});

  @override
  State<SarangNotificationsScreen> createState() => _SarangNotificationsScreenState();
}

class _SarangNotificationsScreenState extends State<SarangNotificationsScreen> {
  final LocalApi _api = LocalApi();
  final SessionStore _store = SessionStore();

  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<Map<String, String>> _headers() async {
    final token = await _store.loadToken();
    return {
      'content-type': 'application/json',
      if (token != null) 'authorization': 'Bearer $token',
    };
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; });
    try {
      final headers = await _headers();
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/notifications'), headers: headers);
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      }
      final list = body is List ? body : (body is Map ? (body['items'] ?? []) : []);
      setState(() { _items = (list as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(); });
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  Future<void> _check() async {
    setState(() { _busy = true; _error = null; });
    try {
      final headers = await _headers();
      final response = await http.post(Uri.parse('${_api.baseUrl}/api/notifications/check'), headers: headers);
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

  Future<void> _markRead(int id) async {
    try {
      final headers = await _headers();
      await http.post(Uri.parse('${_api.baseUrl}/api/notifications/$id/read'), headers: headers);
      await _load();
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ElevatedButton(onPressed: _busy ? null : _check, child: const Text('Cek threshold')),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _busy ? null : _load, child: const Text('Muat ulang')),
              ],
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          Expanded(
            child: ListView.builder(
              itemCount: _items.length,
              itemBuilder: (ctx, i) {
                final n = _items[i];
                final unread = n['state'] == 'unread';
                return ListTile(
                  title: Text(n['subject']?.toString() ?? ''),
                  subtitle: Text(n['body']?.toString() ?? ''),
                  trailing: unread ? IconButton(icon: const Icon(Icons.done), onPressed: () => _markRead(n['id'] as int)) : const Icon(Icons.check),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
