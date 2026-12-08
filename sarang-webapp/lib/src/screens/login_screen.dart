import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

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
  final _regName = TextEditingController();
  final _regEmail = TextEditingController();
  final _regPassword = TextEditingController();

  bool _busy = false;
  bool _obscure = true;
  bool _registerMode = false;
  String? _error;
  String? _info;
  Map<String, bool> _providers = const {};

  @override
  void initState() {
    super.initState();
    _consumeCloudflareToken();
    _loadProviders();
  }

  Future<void> _loadProviders() async {
    try {
      final res = await http.get(Uri.parse('/api/auth/providers'));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final p = (body is Map && body['providers'] is Map)
            ? Map<String, dynamic>.from(body['providers'])
            : <String, dynamic>{};
        if (mounted) {
          setState(() {
            _providers = p.map((k, v) => MapEntry(k, v == true));
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _consumeCloudflareToken() async {
    final uri = Uri.base;
    final token = (uri.queryParameters['cf_token'] ?? '').trim();
    if (token.isEmpty) return;
    setState(() { _busy = true; _error = null; });
    try {
      await AppScope.of(context).loginWithToken(token);
      final clean = Uri(path: uri.path, fragment: '/');
      html.window.history.replaceState(null, '', clean.toString());
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal masuk: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _regName.dispose();
    _regEmail.dispose();
    _regPassword.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    final identifier = _identifier.text.trim();
    final password = _password.text;
    if (identifier.isEmpty || password.isEmpty) {
      setState(() => _error = 'Nama pengguna dan kata sandi wajib diisi.');
      return;
    }
    setState(() { _busy = true; _error = null; _info = null; });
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

  Future<void> _submitRegister() async {
    final name = _regName.text.trim();
    final email = _regEmail.text.trim();
    final password = _regPassword.text;
    if (name.length < 2) { setState(() => _error = 'Nama wajib diisi.'); return; }
    if (!email.contains('@')) { setState(() => _error = 'Email tidak valid.'); return; }
    if (password.length < 6) { setState(() => _error = 'Kata sandi minimal 6 karakter.'); return; }
    setState(() { _busy = true; _error = null; _info = null; });
    try {
      final res = await http.post(
        Uri.parse('/api/auth/register'),
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      );
      final body = jsonDecode(res.body);
      if (res.statusCode >= 200 && res.statusCode < 300 && body is Map && body['token'] is String) {
        await AppScope.of(context).loginWithToken(body['token'] as String);
        return;
      }
      final msg = body is Map ? (body['detail'] ?? body['message'] ?? 'Gagal daftar.') : 'Gagal daftar.';
      if (mounted) setState(() => _error = '$msg');
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal daftar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _oauth(String provider) {
    html.window.location.assign('/auth/$provider/login?next=${Uri.encodeComponent('/')}');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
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
                      _registerMode ? 'Daftar gratis ? akun internal Odoo dibuat otomatis.' : 'Masuk ke Sarang Semut.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Masuk')),
                        ButtonSegment(value: true, label: Text('Daftar gratis')),
                      ],
                      selected: {_registerMode},
                      onSelectionChanged: _busy ? null : (v) => setState(() { _registerMode = v.first; _error = null; _info = null; }),
                    ),
                    const SizedBox(height: 20),
                    if (!_registerMode) ...[
                      TextField(
                        controller: _identifier,
                        enabled: !_busy,
                        autofillHints: const [AutofillHints.username, AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'Email / nama pengguna', prefixIcon: Icon(Icons.person_outline)),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        enabled: !_busy,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _submitLogin(),
                        decoration: InputDecoration(
                          labelText: 'Kata sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _submitLogin,
                        child: _busy ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Masuk'),
                      ),
                    ] else ...[
                      TextField(controller: _regName, enabled: !_busy, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Nama lengkap', prefixIcon: Icon(Icons.badge_outlined))),
                      const SizedBox(height: 12),
                      TextField(controller: _regEmail, enabled: !_busy, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Email (Gmail / lainnya)', prefixIcon: Icon(Icons.mail_outline))),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _regPassword,
                        enabled: !_busy,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.newPassword],
                        onSubmitted: (_) => _submitRegister(),
                        decoration: InputDecoration(
                          labelText: 'Kata sandi (min. 6 karakter)',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure), icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _busy ? null : _submitRegister,
                        icon: const Icon(Icons.person_add_outlined),
                        label: _busy ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Daftar & buat akun Odoo'),
                      ),
                    ],
                    if (_error != null) ...[const SizedBox(height: 12), Text(_error!, style: TextStyle(color: scheme.error, fontSize: 13))],
                    if (_info != null) ...[const SizedBox(height: 12), Text(_info!, style: TextStyle(color: scheme.primary, fontSize: 13))],
                    const SizedBox(height: 18),
                    Row(children: [const Expanded(child: Divider()), Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('atau masuk cepat', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12))), const Expanded(child: Divider())]),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                      OutlinedButton.icon(onPressed: _busy ? null : () => _oauth('google'), icon: const Icon(Icons.g_mobiledata), label: const Text('Google / Gmail')),
                      OutlinedButton.icon(onPressed: _busy ? null : () => _oauth('facebook'), icon: const Icon(Icons.facebook), label: const Text('Facebook')),
                      OutlinedButton.icon(onPressed: _busy ? null : () => _oauth('github'), icon: const Icon(Icons.code), label: const Text('GitHub')),
                      OutlinedButton.icon(onPressed: _busy ? null : () { html.window.location.assign('/auth/oidc/login?next=/'); }, icon: const Icon(Icons.verified_user_outlined), label: const Text('AuthAction (Gmail/FB/dll)')),
                      OutlinedButton.icon(onPressed: _busy ? null : () { html.window.location.assign('/auth/cloudflare/login?next=/'); }, icon: const Icon(Icons.cloud_outlined), label: const Text('Cloudflare Access')),
                    ]),
                    const SizedBox(height: 10),
                    Text(
                      'Daftar email/sandi gratis (langsung jadi akun internal Odoo). Google/Facebook/GitHub aktif bila OAuth dikonfigurasi admin (gratis). Cloudflare Access untuk login Gmail perusahaan/Zero Trust.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
