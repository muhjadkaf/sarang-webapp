import 'dart:async';

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';

class LiveConsoleScreen extends StatefulWidget {
  const LiveConsoleScreen({super.key});

  @override
  State<LiveConsoleScreen> createState() => _LiveConsoleScreenState();
}

class _LiveConsoleScreenState extends State<LiveConsoleScreen> {
  final _username = TextEditingController(text: 'viewer_demo');
  final _giftName = TextEditingController(text: 'Simulasi');
  final String _channel = 'live';
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _health = const {};
  Map<String, dynamic> _liveStatus = const {};
  Map<String, dynamic> _coinDrive = const {};
  List<dynamic> _queue = const [];
  List<dynamic> _events = const [];
  int _since = 0;
  Timer? _timer;
  bool _auto = true;
  TheaterLiveSession? _session;
  List<Product> _products = const [];
  Product? _selectedProduct;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (_auto && mounted) _refresh(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _username.dispose();
    _giftName.dispose();
    super.dispose();
  }

  Future<void> _refresh({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final client = AppScope.of(context).client;
      final health = await client.theaterHealth();
      final status = await client.liveStatus();
      final queue = await client.giftQueueGet(channel: _channel);
      final coin = await client.coinDriveState(channel: _channel);
      final events = await client.liveEvents(channel: _channel, since: _since);
      Map<String, dynamic> sessionRes = const {};
      try {
        sessionRes = await client.theaterSessionCurrent(channel: _channel);
      } catch (_) {}
      List<Product> products = _products;
      if (products.isEmpty) {
        try {
          final page = await client.products(limit: 100);
          products = page.items;
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _health = health;
        _liveStatus = status;
        _queue = (queue['items'] as List?) ?? const [];
        _coinDrive = coin;
        final ev = (events['items'] as List?) ?? const [];
        if (ev.isNotEmpty) _events = [..._events, ...ev];
        _since = (events['cursor'] as num?)?.toInt() ?? _since;
        final rawSession = sessionRes['session'];
        _session = rawSession is Map ? TheaterLiveSession.fromJson(Map<String, dynamic>.from(rawSession)) : _session;
        _products = products;
        if (_selectedProduct == null && products.isNotEmpty) _selectedProduct = products.first;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _enqueue() async {
    try {
      await AppScope.of(context).client.giftQueueEnqueue(
        channel: _channel,
        username: _username.text.trim().isEmpty ? 'viewer_demo' : _username.text.trim(),
        giftName: _giftName.text.trim().isEmpty ? 'Simulasi' : _giftName.text.trim(),
      );
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal enqueue: $e')));
    }
  }

  Future<void> _serve(int id) async {
    try {
      await AppScope.of(context).client.giftQueueServe(channel: _channel, id: id);
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal serve: $e')));
    }
  }

  Future<void> _simulate() async {
    try {
      final result = await AppScope.of(context).client.simulateLive(channel: _channel, count: 5);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Simulasi TikTok LIVE: ${result['count'] ?? 0} event dikirim.')),
      );
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal simulasi: $e')));
    }
  }

  Future<void> _createSession() async {
    try {
      final result = await AppScope.of(context).client.theaterSessionCreate(channel: _channel, state: 'draft');
      if (!mounted) return;
      final raw = result['session'];
      setState(() {
        _session = raw is Map ? TheaterLiveSession.fromJson(Map<String, dynamic>.from(raw)) : _session;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sesi live dibuat.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal buat sesi: $e')));
    }
  }

  Future<void> _endSession() async {
    final session = _session;
    if (session == null) return;
    try {
      final result = await AppScope.of(context).client.theaterSessionEnd(session.id);
      if (!mounted) return;
      final raw = result['session'];
      setState(() {
        _session = raw is Map ? TheaterLiveSession.fromJson(Map<String, dynamic>.from(raw)) : _session;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sesi live diakhiri.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal akhiri sesi: $e')));
    }
  }

  Future<void> _pushProduct() async {
    final session = _session;
    final product = _selectedProduct;
    if (session == null || product == null) return;
    try {
      await AppScope.of(context).client.theaterSessionPushProduct(
        session.id,
        product: {
          'id': product.id,
          'name': product.name,
          'price': product.price,
          'description': product.description,
          'category': product.category,
        },
      );
      await AppScope.of(context).client.theaterControlPush(
        channel: _channel,
        command: 'product',
        payload: {
          'name': product.name,
          'price': product.price,
          'detail': product.description,
          'family': product.category,
          'cta': 'QUOTE',
          'sessionId': session.id,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('"${product.name}" dikirim ke teater live.')));
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal kirim produk: $e')));
    }
  }

  Future<void> _push(String command) async {
    try {
      await AppScope.of(context).client.theaterControlPush(channel: _channel, command: command);
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal kirim: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Console'),
        actions: [
          IconButton(
            tooltip: _auto ? 'Auto-refresh aktif' : 'Auto-refresh mati',
            icon: Icon(_auto ? Icons.sync : Icons.sync_disabled),
            onPressed: () => setState(() => _auto = !_auto),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: () => _refresh(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _refresh, child: const Text('Coba lagi')),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _card('Status', [
                      Text('Health: ${_health['ok'] == true ? 'OK' : 'offline'}'),
                      Text('Live: ${_liveStatus['live']?['connected'] == true ? 'terhubung' : 'simulasi'}'),
                      Text('Alasan: ${_liveStatus['live']?['reason'] ?? '-'}'),
                    ]),
                    const SizedBox(height: 12),
                    _card('Coin drive', [
                      Text('Koin: ${_coinDrive['coins'] ?? 0}'),
                      Text('Viewer baru: ${_coinDrive['newViewers'] ?? 0}'),
                    ]),
                    const SizedBox(height: 12),
                    _card('Sesi live terpersist', [
                      Text('ID: ${_session?.id ?? '-'}'),
                      Text('State: ${_session?.state ?? '-'} · Host: ${_session?.hostStatus ?? '-'}'),
                      Text('Produk aktif: ${_session?.currentProduct?['name'] ?? '-'}'),
                      Text('Gift: ${_session?.giftCount ?? 0} · Diamond: ${_session?.diamondCount ?? 0}'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: _session == null ? _createSession : null,
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Buat sesi'),
                          ),
                          FilledButton.tonal(
                            onPressed: _session != null && _session!.isActive ? _endSession : null,
                            child: const Text('Akhiri sesi'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_products.isNotEmpty)
                        DropdownButton<Product>(
                          isExpanded: true,
                          value: _selectedProduct,
                          items: [
                            for (final p in _products)
                              DropdownMenuItem(value: p, child: Text(p.name)),
                          ],
                          onChanged: (value) => setState(() => _selectedProduct = value),
                        ),
                      FilledButton.icon(
                        onPressed: _session != null && _selectedProduct != null ? _pushProduct : null,
                        icon: const Icon(Icons.theater_comedy_outlined),
                        label: const Text('Kirim produk ke teater'),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    _card('Enqueue hadiah', [
                      TextField(controller: _username, decoration: const InputDecoration(labelText: 'Username TikTok')),
                      const SizedBox(height: 8),
                      TextField(controller: _giftName, decoration: const InputDecoration(labelText: 'Nama hadiah')),
                      const SizedBox(height: 8),
                      FilledButton.icon(onPressed: _enqueue, icon: const Icon(Icons.send), label: const Text('Kirim ke antrian')),
                    ]),
                    const SizedBox(height: 12),
                    _card('Antrian hadiah (${_queue.length})', [
                      if (_queue.isEmpty) const Text('Belum ada antrian.'),
                      for (final q in _queue)
                        ListTile(
                          dense: true,
                          title: Text('${q['username'] ?? ''} · ${q['giftName'] ?? ''}'),
                          subtitle: Text('id ${q['id']} · ${q['diamonds'] ?? 1} koin'),
                          trailing: FilledButton.tonal(onPressed: () => _serve((q['id'] as num).toInt()), child: const Text('Serve')),
                        ),
                    ]),
                    const SizedBox(height: 12),
                    _card('Perintah cepat', [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in const ['boot', 'scan', 'mix', 'analyze', 'result', 'racks', 'reset'])
                            FilledButton.tonal(onPressed: () => _push(c), child: Text(c)),
                        ],
                      ),
                    ]),
                    const SizedBox(height: 12),
                    _card('Event terbaru (${_events.length})', [
                      FilledButton.icon(onPressed: _simulate, icon: const Icon(Icons.play_circle_outline), label: const Text('Simulasi TikTok LIVE')),
                      const SizedBox(height: 8),
                      if (_events.isEmpty) const Text('Belum ada event.'),
                      for (final e in _events.take(20))
                        ListTile(
                          dense: true,
                          title: Text('${e['type'] ?? ''}'),
                          subtitle: Text('${e['subject'] ?? ''}'),
                        ),
                    ]),
                  ],
                ),
    );
  }

  Widget _card(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}