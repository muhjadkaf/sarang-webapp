import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';
import '../app.dart';

/// Layar pendaftaran koloni untuk pengguna yang masuk via Freebuff.
class FreebuffRegisterScreen extends StatefulWidget {
  const FreebuffRegisterScreen({super.key});

  @override
  State<FreebuffRegisterScreen> createState() => _FreebuffRegisterScreenState();
}

class _FreebuffRegisterScreenState extends State<FreebuffRegisterScreen> {
  final _colony = TextEditingController();
  Map<String, dynamic>? _session;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _result;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await http.get(Uri.parse('/api/freebuff/session'));
      if (res.statusCode == 401) {
        setState(() {
          _session = null;
          _loading = false;
        });
        return;
      }
      final body = jsonDecode(res.body);
      if (body is Map) {
        setState(() {
          _session = Map<String, dynamic>.from(body as Map);
          _loading = false;
        });
      } else {
        setState(() {
          _loading = false;
          _error = 'Respons tidak valid.';
        });
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Gagal memuat sesi: $e';
      });
    }
  }

  Future<void> _register() async {
    final code = _colony.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _error = 'Kode koloni wajib diisi.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final res = await http.post(
        Uri.parse('/api/freebuff/register'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'colony_code': code}),
      );
      final body = jsonDecode(res.body);
      if (res.statusCode >= 400) {
        setState(() => _error = body is Map ? (body['detail'] ?? body['title'] ?? res.body) : res.body);
      } else if (body is Map) {
        final token = body['token']?.toString();
        setState(() => _result = 'Terdaftar: ${body['semut_id']} (koloni ${body['colony_code']})');
        if (token != null && token.isNotEmpty) {
          try {
            final state = AppScope.of(context);
            state.api.token = token;
            await state.store.saveToken(token);
            await state.refresh();
            if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
          } catch (_) {
            /* biarkan pengguna masuk manual */
          }
        }
      }
    } catch (e) {
      setState(() => _error = 'Gagal mendaftar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _colony.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = _session?['user'];
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Koloni (Freebuff)')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (user == null) ...[
                  const Text('Belum sign in dengan Freebuff.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      html.window.location.href = '/auth/freebuff/signin?returnTo=/freebuff';
                    },
                    child: const Text('Sign in with Freebuff'),
                  ),
                ] else ...[
                  Text('Halo, ${user['name'] ?? user['email'] ?? user['sub']}'),
                  const SizedBox(height: 12),
                  if (_session?['registered'] == true)
                    Text('Sudah terdaftar di koloni ${_session?['colony_code']} (semut ${_session?['semut_id']}).')
                  else ...[
                    TextField(
                      controller: _colony,
                      decoration: const InputDecoration(
                        labelText: 'Kode koloni',
                        hintText: 'mis. JSW',
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _busy ? null : _register,
                      child: _busy
                          ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Daftar koloni'),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  if (_result != null) ...[
                    const SizedBox(height: 8),
                    Text(_result!),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
