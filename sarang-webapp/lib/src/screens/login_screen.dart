import 'dart:html' as html;

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifier = TextEditingController(text: 'admin');
  final _password = TextEditingController(text: 'admin');

  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _consumeCloudflareToken();
  }

  Future<void> _consumeCloudflareToken() async {
    final uri = Uri.base;
    final token = (uri.queryParameters['cf_token'] ?? '').trim();
    if (token.isEmpty) return;
    setState(() { _busy = true; _error = null; });
    try {
      await AppScope.of(context).loginWithToken(token);
      // bersihkan query param
      final clean = uri.removeFragment().replace(queryParameters: {});
      html.window.history.replaceState(null, '', clean.toString());
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal masuk via Cloudflare: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final identifier = _identifier.text.trim();
    final password = _password.text;
    if (identifier.isEmpty || password.isEmpty) {
      setState(() => _error = 'Nama pengguna dan kata sandi wajib diisi.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(context).login(identifier: identifier, password: password);
    } on ApiProblem catch (problem) {
      if (mounted) setState(() => _error = problem.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Gagal masuk: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _loginCloudflareGmail() {
    final next = Uri.base.toString();
    final url = '/auth/cloudflare/login?next=${Uri.encodeComponent('/')}';
    html.window.location.assign(url);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: sarangGold.withValues(alpha: 0.18),
                        child: const Icon(Icons.hive_outlined, size: 30, color: sarangSeed),
                      ),
                      const SizedBox(height: 16),
                      Text('Sarang Semut', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Text(
                        'Cermin data koloni di Freebuff Sites, tersinkron ke Odoo saat server hidup.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _identifier,
                        enabled: !_busy,
                        autofillHints: const [AutofillHints.username],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nama pengguna',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        enabled: !_busy,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Kata sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(_error!, style: TextStyle(color: scheme.error, fontSize: 13)),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Masuk'),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _loginCloudflareGmail,
                        icon: const Icon(Icons.mail_outline),
                        label: const Text('Masuk / Daftar dengan Gmail (Cloudflare)'),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Masuk Gmail memakai Cloudflare Access: akun internal Odoo dibuat otomatis. Admin bawaan: admin / admin.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
