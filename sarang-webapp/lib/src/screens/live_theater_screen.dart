import 'dart:convert';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/models.dart';
import '../widgets/status_views.dart';

/// Menu **Live Theater**.
///
/// Layar ini menjadi panel kontrol untuk menjalankan TikTok LIVE pada server
/// teater (Node) dan mengirim perintah ke panggung 3D. URL server teater bisa
/// diubah (default localhost) agar cocok dengan server yang sedang berjalan.
class LiveTheaterMenuScreen extends StatefulWidget {
  const LiveTheaterMenuScreen({super.key, required this.menu});

  final MenuEntry menu;

  @override
  State<LiveTheaterMenuScreen> createState() => _LiveTheaterMenuScreenState();
}

class _LiveTheaterMenuScreenState extends State<LiveTheaterMenuScreen> {
  static const _viewType = 'sarang-live-theater-iframe';

  final TextEditingController _serverUrl = TextEditingController();
  final TextEditingController _username = TextEditingController();
  final TextEditingController _channel = TextEditingController(text: 'live');
  final TextEditingController _slug = TextEditingController();
  final TextEditingController _signApiKey = TextEditingController();
  final TextEditingController _command = TextEditingController(text: 'chat');
  final TextEditingController _payload = TextEditingController(text: '{"comment":"Halo dari Sarang"}');

  bool _obscureKey = true;
  bool _busy = false;
  String? _error;
  String _statusText = 'Belum dicek.';
  Map<String, dynamic>? _health;
  Map<String, dynamic>? _liveStatus;
  String _iframeUrl = '';

  bool _registered = false;

  @override
  void initState() {
    super.initState();
    final origin = html.window.location.origin;
    _serverUrl.text = origin;
    _iframeUrl = '$origin/';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = html.IFrameElement()
        ..src = _iframeUrl
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%';
      return iframe;
    });
    _registered = true;
  }

  @override
  void dispose() {
    _serverUrl.dispose();
    _username.dispose();
    _channel.dispose();
    _slug.dispose();
    _signApiKey.dispose();
    _command.dispose();
    _payload.dispose();
    super.dispose();
  }

  String _normalizeServer() {
    final text = _serverUrl.text.trim();
    if (text.isEmpty) return html.window.location.origin;
    return text.replaceAll(RegExp(r'/+$'), '');
  }

  Uri _uri(String path) => Uri.parse('${_normalizeServer()}$path');

  Future<Map<String, dynamic>> _get(String path) async {
    final response = await http.get(_uri(path)).timeout(const Duration(seconds: 10));
    return _decode(response);
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final response = await http
        .post(
          _uri(path),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body = const {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) body = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiProblem(
        status: response.statusCode,
        code: '${body['code'] ?? ''}',
        message: '${body['detail'] ?? body['error'] ?? body['message'] ?? 'HTTP ${response.statusCode}'}',
      );
    }
    return body;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkHealth() async {
    await _run(() async {
      final body = await _get('/api/health');
      if (!mounted) return;
      setState(() {
        _health = body;
        _statusText = 'Server teater terhubung.';
      });
    });
  }

  Future<void> _refreshLiveStatus() async {
    await _run(() async {
      final body = await _get('/api/live/status');
      if (!mounted) return;
      setState(() {
        _liveStatus = body;
        _statusText = 'Status live diperbarui.';
      });
    });
  }

  Future<void> _startLive() async {
    await _run(() async {
      final body = await _post('/api/live/start', {
        'username': _username.text.trim(),
        'channel': _channel.text.trim().isEmpty ? 'live' : _channel.text.trim(),
        if (_slug.text.trim().isNotEmpty) 'slug': _slug.text.trim(),
        if (_signApiKey.text.trim().isNotEmpty) 'signApiKey': _signApiKey.text.trim(),
      });
      if (!mounted) return;
      setState(() {
        _liveStatus = body;
        _statusText = '${body['message'] ?? 'LIVE dimulai.'}';
      });
    });
  }

  Future<void> _stopLive() async {
    await _run(() async {
      final body = await _post('/api/live/stop', {
        if (_slug.text.trim().isNotEmpty) 'slug': _slug.text.trim(),
      });
      if (!mounted) return;
      setState(() {
        _liveStatus = body;
        _statusText = '${body['message'] ?? 'LIVE dihentikan.'}';
      });
    });
  }

  Future<void> _sendCommand() async {
    await _run(() async {
      Map<String, dynamic> payload = const {};
      final raw = _payload.text.trim();
      if (raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) payload = Map<String, dynamic>.from(decoded);
      }
      final body = await _post('/control', {
        'command': _command.text.trim().isEmpty ? 'chat' : _command.text.trim(),
        'payload': payload,
        'channel': _channel.text.trim().isEmpty ? 'live' : _channel.text.trim(),
      });
      if (!mounted) return;
      setState(() => _statusText = 'Perintah terkirim: ${body['command']?['command'] ?? _command.text.trim()}');
    });
  }

  void _openTheater() {
    final url = '$_normalizeServer()/?controls=1';
    html.window.open(url, '_blank');
  }

  void _openConsole() {
    html.window.open('$_normalizeServer()/console.html', '_blank');
  }

  void _applyServerUrl() {
    final url = _normalizeServer();
    if (url.isEmpty) return;
    setState(() {
      _iframeUrl = '$url/';
      _statusText = 'URL teater diperbarui.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Server teater', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                TextField(
                  controller: _serverUrl,
                  decoration: const InputDecoration(
                    labelText: 'URL server teater',
                    hintText: 'http://127.0.0.1:8089',
                    prefixIcon: Icon(Icons.dns_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _busy ? null : _applyServerUrl,
                      icon: const Icon(Icons.link, size: 18),
                      label: const Text('Terapkan URL'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _busy ? null : _checkHealth,
                      icon: _busy
                          ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.health_and_safety_outlined, size: 18),
                      label: const Text('Cek koneksi'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _openTheater,
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('Buka Theater'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _openConsole,
                      icon: const Icon(Icons.terminal, size: 18),
                      label: const Text('Buka Konsol'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(_statusText, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: scheme.error, fontSize: 12)),
                ],
                if (_health != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Health: ${_health!['service'] ?? '-'} · produk ${_health!['products'] ?? '-'} · tema ${_health!['themes'] ?? '-'}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('TikTok LIVE', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                TextField(
                  controller: _username,
                  decoration: const InputDecoration(
                    labelText: 'Username TikTok (tanpa @)',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _channel,
                  decoration: const InputDecoration(
                    labelText: 'Channel',
                    prefixIcon: Icon(Icons.tag),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _signApiKey,
                  obscureText: _obscureKey,
                  decoration: InputDecoration(
                    labelText: 'Sign API key (opsional)',
                    prefixIcon: const Icon(Icons.key_outlined),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscureKey = !_obscureKey),
                      icon: Icon(_obscureKey ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : _startLive,
                      icon: const Icon(Icons.play_arrow, size: 18),
                      label: const Text('Mulai LIVE'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _busy ? null : _stopLive,
                      icon: const Icon(Icons.stop, size: 18),
                      label: const Text('Hentikan LIVE'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _refreshLiveStatus,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Status LIVE'),
                    ),
                  ],
                ),
                if (_liveStatus != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'enabled: ${_liveStatus!['enabled']} · connected: ${_liveStatus!['connected']} · '
                    'user: ${_liveStatus!['username'] ?? '-'} · room: ${_liveStatus!['roomId'] ?? '-'} · '
                    'alasan: ${_liveStatus!['reason'] ?? '-'}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Kirim perintah ke panggung', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                TextField(
                  controller: _command,
                  decoration: const InputDecoration(
                    labelText: 'Command',
                    hintText: 'chat, gift, scene, zoom, ...',
                    prefixIcon: Icon(Icons.terminal),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _payload,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Payload JSON',
                    prefixIcon: Icon(Icons.data_object),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : _sendCommand,
                  icon: const Icon(Icons.send, size: 18),
                  label: const Text('Kirim'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Preview theater', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                SizedBox(
                  height: 360,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _registered
                        ? HtmlElementView(viewType: _viewType, key: ValueKey(_iframeUrl))
                        : const LoadingView(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Jika preview kosong, pastikan URL server teater benar dan server sedang berjalan.',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
