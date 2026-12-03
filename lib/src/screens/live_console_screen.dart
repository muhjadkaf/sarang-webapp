import 'dart:async';

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../profile_store.dart';
import '../format.dart';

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
  Map<String, dynamic>? _theaterProduct;
  List<LocalRecord> _orders = const [];
  List<LocalRecord> _savedLive = const [];
  String _profile = 'premium-showcase';
  String? _appliedProfile;
  static const Map<String, String> _profileOptions = {
    'premium-showcase': 'Premium Showcase',
    'fast-scan': 'Fast Scan',
    'process-sop': 'SOP Proses',
    'bottle-focus': 'Fokus Botol',
    'racks-overview': 'Rak Semua Botol',
    'premium-reveal': 'Premium Reveal',
    'inject-showcase': 'Inject Showcase',
    'shake-demo': 'Shake Demo',
  };

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfilePreference());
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
      final app = AppScope.of(context);
      final api = app.api;
      Map<String, dynamic> health = const {};
      Map<String, dynamic> status = const {};
      Map<String, dynamic> control = const {};
      Map<String, dynamic> queue = {'items': _queue};
      Map<String, dynamic> coin = _coinDrive;
      Map<String, dynamic> events = const {};
      try {
        health = await api.getJson('/api/health');
      } catch (_) {}
      try {
        status = await api.getJson('/api/live/status');
      } catch (_) {}
      try {
        control = await api.getJson('/control/state?channel=$_channel');
      } catch (_) {}
      try {
        queue = await api.getJson('/api/gift-queue?channel=$_channel');
      } catch (_) {}
      try {
        coin = await api.getJson('/api/coin-drive/state?channel=$_channel');
      } catch (_) {}
      try {
        events = await api.getJson(
          '/api/live-events?channel=$_channel&since=$_since',
        );
      } catch (_) {}
      Map<String, dynamic> sessionRes = const {};
      try {
        sessionRes = await api.getJson(
          '/api/theater/sessions/current?channel=$_channel',
        );
      } catch (_) {}
      List<Product> products = _products;
      List<LocalRecord> orders = _orders;
      try {
        orders = await app.loadRecords('kasir');
      } catch (_) {}
      List<LocalRecord> savedLive = _savedLive;
      try {
        savedLive = await app.loadRecords('live_console');
      } catch (_) {}
      if (products.isEmpty) {
        try {
          final page = await app.client.products(limit: 100);
          products = page.items;
        } catch (_) {}
      }
      if (products.isEmpty) {
        try {
          final records = await app.loadRecords('produk');
          products = [
            for (var index = 0; index < records.length; index += 1)
              Product(
                id: index + 1,
                name: records[index].title,
                code: recordText(records[index].data, 'sku'),
                price: recordNumber(records[index].data, 'amount'),
                currency: 'Rp',
                category: recordText(records[index].data, 'category'),
                description: recordText(records[index].data, 'description'),
              ),
          ];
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
        _session = rawSession is Map
            ? TheaterLiveSession.fromJson(Map<String, dynamic>.from(rawSession))
            : _session;
        _products = products;
        _orders = orders;
        _savedLive = savedLive;
        final state = control['state'] ?? control;
        final settings = (state is Map ? state['editorSettings'] : null);
        if (settings is Map && settings['product'] is Map) {
          _theaterProduct = Map<String, dynamic>.from(
            settings['product'] as Map,
          );
          final tp = _theaterProduct!;
          if (_selectedProduct != null) {
            _selectedProduct = Product(
              id: _selectedProduct!.id,
              name: (tp['name'] ?? _selectedProduct!.name).toString(),
              code: _selectedProduct!.code,
              price: tp['price'] is num
                  ? (tp['price'] as num).toDouble()
                  : _selectedProduct!.price,
              currency: _selectedProduct!.currency,
              category: _selectedProduct!.category,
              description: (tp['notes'] ?? _selectedProduct!.description)
                  ?.toString(),
              imageUrl:
                  (tp['image'] ??
                          tp['imageUrl'] ??
                          tp['modelUrl'] ??
                          _selectedProduct!.imageUrl)
                      ?.toString(),
              cta: (tp['cta'] ?? _selectedProduct!.cta)?.toString(),
              active: tp['visible'] != false,
            );
          }
        }
        if (_selectedProduct == null && products.isNotEmpty)
          _selectedProduct = products.first;
        _loading = false;
      });
      if (_appliedProfile != _profile) {
        unawaited(_applyProfile(_profile));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _loadProfilePreference() async {
    try {
      final saved = await ProfileStore.load(
        AppScope.of(context).user?.login ?? AppScope.of(context).user?.name,
      );
      if (saved != null && _profileOptions.containsKey(saved) && mounted) {
        setState(() => _profile = saved);
      }
    } catch (_) {}
  }

  Future<void> _selectProfile(String value) async {
    if (!_profileOptions.containsKey(value)) return;
    setState(() => _profile = value);
    try {
      await ProfileStore.save(
        AppScope.of(context).user?.login ?? AppScope.of(context).user?.name,
        value,
      );
    } catch (_) {}
    await _applyProfile(value);
  }

  Future<void> _applyProfile(String value) async {
    if (_appliedProfile == value) return;
    _appliedProfile = value;
    final api = AppScope.of(context).api;
    try {
      await api.postJson('/control', {
        'channel': _channel,
        'command': 'profile',
        'payload': {'profile': value},
        'source': 'sarang',
      });
    } catch (_) {}
    try {
      final control = await api.getJson('/control/state?channel=$_channel');
      final state = (control['state'] ?? control);
      final merged = state is Map
          ? Map<String, dynamic>.from(state)
          : <String, dynamic>{};
      final settings = merged['editorSettings'] is Map
          ? Map<String, dynamic>.from(merged['editorSettings'] as Map)
          : <String, dynamic>{};
      settings['profile'] = value;
      merged['editorSettings'] = settings;
      merged['profile'] = value;
      await api.postJson('/control/state', {
        'channel': _channel,
        'state': merged,
      });
    } catch (_) {}
  }

  Future<void> _enqueue() async {
    try {
      await AppScope.of(context).api.postJson('/api/gift-queue', {
        'channel': _channel,
        'username': _username.text.trim().isEmpty
            ? 'viewer_demo'
            : _username.text.trim(),
        'giftName': _giftName.text.trim().isEmpty
            ? 'Simulasi'
            : _giftName.text.trim(),
      });
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal enqueue: $e')));
    }
  }

  Future<void> _serve(int id) async {
    try {
      await AppScope.of(
        context,
      ).api.postJson('/api/gift-queue/serve', {'channel': _channel, 'id': id});
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal serve: $e')));
    }
  }

  Future<void> _simulate() async {
    try {
      final result = await AppScope.of(
        context,
      ).api.postJson('/api/live/simulate', {'channel': _channel, 'count': 5});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Simulasi TikTok LIVE: ${result['count'] ?? 0} event dikirim.',
          ),
        ),
      );
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal simulasi: $e')));
    }
  }

  Future<void> _createSession() async {
    try {
      final result = await AppScope.of(context).api.postJson(
        '/api/theater/sessions',
        {'channel': _channel, 'state': 'draft'},
      );
      if (!mounted) return;
      final raw = result['session'];
      setState(() {
        _session = raw is Map
            ? TheaterLiveSession.fromJson(Map<String, dynamic>.from(raw))
            : _session;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Sesi live dibuat.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal buat sesi: $e')));
    }
  }

  Future<void> _startSession() async {
    final session = _session;
    if (session == null) return;
    try {
      final result = await AppScope.of(context).api.putJson(
        '/api/theater/sessions/${session.id}',
        {'state': 'live', 'hostStatus': 'live'},
      );
      if (!mounted) return;
      final raw = result['session'];
      setState(() {
        _session = raw is Map
            ? TheaterLiveSession.fromJson(Map<String, dynamic>.from(raw))
            : _session;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Sesi live dimulai.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mulai sesi: $e')));
    }
  }

  Future<void> _endSession() async {
    final session = _session;
    if (session == null) return;
    try {
      final result = await AppScope.of(
        context,
      ).api.postJson('/api/theater/sessions/${session.id}/end');
      if (!mounted) return;
      final raw = result['session'];
      setState(() {
        _session = raw is Map
            ? TheaterLiveSession.fromJson(Map<String, dynamic>.from(raw))
            : _session;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Sesi live diakhiri.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal akhiri sesi: $e')));
    }
  }

  Future<void> _pushProduct() async {
    final session = _session;
    final product = _selectedProduct;
    if (session == null || product == null) return;
    try {
      final app = AppScope.of(context);
      await app.api.postJson('/api/theater/sessions/${session.id}/products', {
        'product': {
          'id': product.id,
          'name': product.name,
          'price': product.price,
          'description': product.description,
          'category': product.category,
        },
      });
      await app.api.postJson('/control', {
        'channel': _channel,
        'command': 'product',
        'payload': {
          'name': product.name,
          'price': product.price,
          'detail': product.description,
          'family': product.category,
          'cta': 'QUOTE',
          'sessionId': session.id,
        },
        'source': 'sarang',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${product.name}" dikirim ke teater live.')),
      );
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal kirim produk: $e')));
    }
  }

  Future<void> _push(String command) async {
    try {
      await AppScope.of(context).api.postJson('/control', {
        'channel': _channel,
        'command': command,
        'payload': const <String, dynamic>{},
        'source': 'sarang',
      });
      await _refresh(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal kirim: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (!app.signedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Live Console')),
        body: const Center(
          child: Text('Login diperlukan untuk mengakses Live Console.'),
        ),
      );
    }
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
                  FilledButton(
                    onPressed: _refresh,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _card('Status', [
                  Text('Host: ${AppScope.of(context).user?.name ?? '-'}'),
                  Text('Health: ${_health['ok'] == true ? 'OK' : 'offline'}'),
                  Text(
                    'Live: ${_liveStatus['live']?['connected'] == true ? 'terhubung' : 'simulasi'}',
                  ),
                  Text('Alasan: ${_liveStatus['live']?['reason'] ?? '-'}'),
                ]),
                const SizedBox(height: 12),
                _card('Metrik live', [
                  Text(
                    'Sesi: ${_session?.id ?? '-'} · ${_session?.state ?? '-'}',
                  ),
                  Text(
                    'Gift: ${_session?.giftCount ?? 0} · Diamond: ${_session?.diamondCount ?? 0}',
                  ),
                  Text(
                    'Antrian: ${_queue.length} · Event: ${_events.length} · Struk: ${_orders.length}',
                  ),
                  if (_health['ok'] != true)
                    Text(
                      'Peringatan: backend offline/simulasi',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
                _card('Coin drive', [
                  Text('Koin: ${_coinDrive['coins'] ?? 0}'),
                  Text('Viewer baru: ${_coinDrive['newViewers'] ?? 0}'),
                ]),
                const SizedBox(height: 12),
                _card('Sesi live tersimpan (${_savedLive.length})', [
                  if (_savedLive.isEmpty)
                    const Text('Belum ada sesi tersimpan.'),
                  for (final record in _savedLive)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(record.title),
                      subtitle: Text(
                        [
                          recordText(record.data, 'description'),
                          statusLabel(recordText(record.data, 'status')),
                          if (recordText(record.data, 'place').isNotEmpty)
                            recordText(record.data, 'place'),
                        ].join(' · '),
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
                _card('Sesi live terpersist', [
                  Text('ID: ${_session?.id ?? '-'}'),
                  Text(
                    'State: ${_session?.state ?? '-'} · Host: ${_session?.hostStatus ?? '-'}',
                  ),
                  Text(
                    'Produk aktif: ${_session?.currentProduct?['name'] ?? '-'}',
                  ),
                  Text(
                    'Gift: ${_session?.giftCount ?? 0} · Diamond: ${_session?.diamondCount ?? 0}',
                  ),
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
                        onPressed: _session != null && _session!.state != 'live'
                            ? _startSession
                            : null,
                        child: const Text('Mulai live'),
                      ),
                      FilledButton.tonal(
                        onPressed: _session != null && _session!.isActive
                            ? _endSession
                            : null,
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
                      onChanged: (value) =>
                          setState(() => _selectedProduct = value),
                    ),
                  FilledButton.icon(
                    onPressed: _session != null && _selectedProduct != null
                        ? _pushProduct
                        : null,
                    icon: const Icon(Icons.theater_comedy_outlined),
                    label: const Text('Kirim produk ke teater'),
                  ),
                ]),
                const SizedBox(height: 12),
                _card('Enqueue hadiah', [
                  TextField(
                    controller: _username,
                    decoration: const InputDecoration(
                      labelText: 'Username TikTok',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _giftName,
                    decoration: const InputDecoration(labelText: 'Nama hadiah'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _enqueue,
                    icon: const Icon(Icons.send),
                    label: const Text('Kirim ke antrian'),
                  ),
                ]),
                const SizedBox(height: 12),
                _card('Antrian hadiah (${_queue.length})', [
                  if (_queue.isEmpty) const Text('Belum ada antrian.'),
                  for (final q in _queue)
                    ListTile(
                      dense: true,
                      title: Text(
                        '${q['username'] ?? ''} · ${q['giftName'] ?? ''}',
                      ),
                      subtitle: Text(
                        'id ${q['id']} · ${q['diamonds'] ?? 1} koin',
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: () => _serve((q['id'] as num).toInt()),
                        child: const Text('Serve'),
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
                _card('Profil animasi host', [
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _profile,
                    items: [
                      for (final entry in _profileOptions.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) unawaited(_selectProfile(value));
                    },
                  ),
                  Text(
                    'Profil aktif: ${_profileOptions[_profile] ?? _profile}',
                  ),
                  Text(
                    'Persisten per host (SharedPreferences).',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ]),
                const SizedBox(height: 12),
                _card('Perintah cepat', [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in const [
                        'boot',
                        'scan',
                        'mix',
                        'analyze',
                        'result',
                        'racks',
                        'reset',
                      ])
                        FilledButton.tonal(
                          onPressed: () => _push(c),
                          child: Text(c),
                        ),
                    ],
                  ),
                ]),
                const SizedBox(height: 12),
                _card('Struk terbaru (${_orders.length})', [
                  if (_orders.isEmpty) const Text('Belum ada struk.'),
                  for (final o in _orders.take(5))
                    ListTile(
                      dense: true,
                      title: Text(o.title),
                      subtitle: Text(
                        '${recordAmountLabel(o.data)} · ${formatRelative(o.updatedAt)} · ${((o.data['items'] as List?)?.length ?? 0)} item',
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
                _card('Produk teater (editor)', [
                  if (_theaterProduct == null)
                    const Text('Belum ada produk editor.'),
                  if (_theaterProduct != null) ...[
                    Text('${_theaterProduct!['name'] ?? '-'}'),
                    Text('Harga: ${_theaterProduct!['price'] ?? '-'}'),
                    if ((_theaterProduct!['image'] ??
                            _theaterProduct!['imageUrl'] ??
                            _theaterProduct!['modelUrl'] ??
                            '')
                        .toString()
                        .isNotEmpty)
                      Text(
                        'Gambar/Model: ${_theaterProduct!['image'] ?? _theaterProduct!['imageUrl'] ?? _theaterProduct!['modelUrl']}',
                      ),
                    if ((_theaterProduct!['notes'] ?? '').toString().isNotEmpty)
                      Text('Catatan: ${_theaterProduct!['notes']}'),
                    if ((_theaterProduct!['cta'] ?? '').toString().isNotEmpty)
                      Text('CTA: ${_theaterProduct!['cta']}'),
                    Text('Aktif: ${_theaterProduct!['visible'] != false}'),
                  ],
                ]),
                const SizedBox(height: 12),
                _card('Event terbaru (${_events.length})', [
                  FilledButton.icon(
                    onPressed: _simulate,
                    icon: const Icon(Icons.play_circle_outline),
                    label: const Text('Simulasi TikTok LIVE'),
                  ),
                  const SizedBox(height: 8),
                  if (_events.isEmpty) const Text('Belum ada event.'),
                  for (final e in _events.take(20))
                    ListTile(
                      dense: true,
                      title: Text('${e['type'] ?? ''}'),
                      subtitle: Text(
                        '${e['subject'] ?? ''} · ${e['ts'] ?? ''}',
                      ),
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
