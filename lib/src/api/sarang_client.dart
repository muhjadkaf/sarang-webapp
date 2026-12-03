import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Klien gateway `/v1` Sarang Semut.
///
/// Satu jalur HTTP tanpa dependency berat: token perangkat diterbitkan lewat
/// `POST /v1/auth/token`, diperbarui dengan `/v1/auth/refresh`, dan dipakai
/// sebagai `Authorization: Bearer` untuk semua bacaan. Bila [baseUrl] kosong,
/// request memakai path relatif sehingga tetap same-origin (dipanggil lewat
/// proxy Worker di Freebuff Sites).
class SarangClient {
  SarangClient({String baseUrl = '', http.Client? httpClient})
      : _baseUrl = _normalize(baseUrl),
        _http = httpClient ?? http.Client();

  final String _baseUrl;
  final http.Client _http;

  String? _token;
  String? _refreshToken;
  DateTime? _expiresAt;

  String get baseUrl => _baseUrl;

  bool get hasToken => (_token ?? '').isNotEmpty;

  /// Token dianggap kedaluwarsa 30 detik sebelum waktu server agar request
  /// berikutnya tidak gagal 401 hanya karena selisih jam.
  bool get _expired {
    final expiresAt = _expiresAt;
    if (expiresAt == null) return false;
    return DateTime.now().toUtc().isAfter(expiresAt.toUtc().subtract(const Duration(seconds: 30)));
  }

  void adopt(Session session) {
    _token = session.token;
    _refreshToken = session.refreshToken;
    _expiresAt = session.expiresAt;
  }

  void forgetToken() {
    _token = null;
    _refreshToken = null;
    _expiresAt = null;
  }

  /// Pakai token sesi D1 untuk endpoint teater same-origin saat token /v1
  /// belum tersedia (mode luring / gateway belum terhubung).
  void setFallbackToken(String? token) {
    if (!hasToken && token != null && token.isNotEmpty) _token = token;
  }

  /// Terbitkan token dari kredensial portal.
  Future<Session> issueToken({
    required String identifier,
    required String password,
    String deviceName = 'sarang-webapp',
  }) async {
    final body = await _post('/v1/auth/token', {
      'identifier': identifier.trim(),
      'password': password,
      'device_name': deviceName,
    }, authenticated: false);
    final session = Session.fromJson(body);
    if (session.token.isEmpty) {
      throw const ApiProblem(status: 500, code: 'invalid_response', message: 'Server tidak mengembalikan token.');
    }
    adopt(session);
    return session;
  }

  Future<Worker> me() async =>
      Worker.fromJson(await _get('/v1/workers/me'));

  Future<Colony> colony() async =>
      Colony.fromJson(await _get('/v1/colony'));

  Future<Page<Mission>> missions({
    String? state,
    String? template,
    int limit = 50,
    String? cursor,
  }) async {
    final body = await _get('/v1/missions', {
      if (state != null && state.isNotEmpty) 'state': state,
      if (template != null && template.isNotEmpty) 'template': template,
      'limit': '$limit',
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    });
    return Page<Mission>(
      items: _items(body).map(Mission.fromJson).toList(),
      nextCursor: _nextCursor(body),
    );
  }

  Future<Page<Resource>> resources({
    String? kind,
    int limit = 100,
    String? cursor,
  }) async {
    final body = await _get('/v1/resources', {
      if (kind != null && kind.isNotEmpty) 'kind': kind,
      'limit': '$limit',
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    });
    return Page<Resource>(
      items: _items(body).map(Resource.fromJson).toList(),
      nextCursor: _nextCursor(body),
    );
  }

  Future<Page<SarangEvent>> events({int after = 0, int limit = 100}) async {
    final body = await _get('/v1/events', {'after': '$after', 'limit': '$limit'});
    return Page<SarangEvent>(
      items: _items(body).map(SarangEvent.fromJson).toList(),
      nextCursor: _nextCursor(body),
    );
  }

  /// Generate kode QR untuk sebuah subjek (misi/sumber daya/koloni).
  Future<String> generateQr({required String subject, String kind = 'generic'}) async {
    final body = await _post('/v1/qr/generate', {'subject': subject, 'kind': kind});
    return '${body['code'] ?? body['id'] ?? ''}';
  }

  /// Verifikasi kode QR dan kembalikan ringkasan subjeknya.
  Future<String> verifyQr(String code) async {
    final body = await _post('/v1/qr/verify', {'code': code});
    return '${body['subject'] ?? body['detail'] ?? 'valid'}';
  }

  /// Daftar produk dari katalog Odoo (paginasi cursor).
  Future<Page<Product>> products({
    String? query,
    String? category,
    int limit = 50,
    String? cursor,
  }) async {
    final body = await _get('/v1/products', {
      if (query != null && query.isNotEmpty) 'q': query,
      if (category != null && category.isNotEmpty) 'category': category,
      'limit': '$limit',
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    });
    return Page<Product>(
      items: _items(body).map(Product.fromJson).toList(),
      nextCursor: _nextCursor(body),
    );
  }

  /// Detail satu produk.
  Future<Product> product(int id) async {
    final body = await _get('/v1/products/$id');
    return Product.fromJson(body);
  }

  /// Daftar teater koloni.
  Future<List<Theater>> theaters() async {
    final response = await _get('/v1/theaters');
    // endpoint mengembalikan array langsung (bukan {items}); _decode hanya Map,
    // jadi baca 'items' bila ada, fallback ke daftar kosong.
    final items = (response['items'] as List?) ?? const [];
    return items.whereType<Map>().map((m) => Theater.fromJson(Map<String, dynamic>.from(m))).toList();
  }

  /// Detail teater.
  Future<Map<String, dynamic>> theaterDetail(String slug) async =>
      await _get('/v1/theaters/$slug');

  /// Adegan teater.
  Future<List<dynamic>> theaterScenes(String slug) async {
    final body = await _get('/v1/theaters/$slug/scenes');
    if (body['items'] is List) return body['items'] as List;
    return const [];
  }

  /// Ubah status live teater.
  Future<Map<String, dynamic>> theaterLive(String slug, Map<String, dynamic> payload) async =>
      await _post('/v1/theaters/$slug/live', payload);

  // --------------------------------------------------------------------- //
  // Theater live console (mock gateway / Worker in-memory)

  Future<Map<String, dynamic>> theaterControlPush({
    String channel = 'live',
    required String command,
    Map<String, dynamic> payload = const {},
    String source = 'sarang',
  }) async =>
      await _post('/control', {
        'channel': channel,
        'command': command,
        'payload': payload,
        'source': source,
      });

  Future<Map<String, dynamic>> theaterControlPoll({
    String channel = 'live',
    int since = 0,
  }) async =>
      await _get('/control', {'channel': channel, 'since': '$since'});

  Future<Map<String, dynamic>> theaterControlStateGet({String channel = 'live'}) async =>
      await _get('/control/state', {'channel': channel});

  Future<Map<String, dynamic>> theaterControlStatePost({
    String channel = 'live',
    required Map<String, dynamic> state,
  }) async =>
      await _post('/control/state', {'channel': channel, 'state': state});

  Future<Map<String, dynamic>> giftQueueGet({String channel = 'live'}) async =>
      await _get('/api/gift-queue', {'channel': channel});

  Future<Map<String, dynamic>> giftQueueEnqueue({
    String channel = 'live',
    required String username,
    String giftName = 'Simulasi',
    int diamonds = 1,
    int tier = 1,
  }) async =>
      await _post('/api/gift-queue', {
        'channel': channel,
        'username': username,
        'giftName': giftName,
        'diamonds': diamonds,
        'tier': tier,
      });

  Future<Map<String, dynamic>> giftQueueServe({
    String channel = 'live',
    required int id,
  }) async =>
      await _post('/api/gift-queue/serve', {'channel': channel, 'id': id});

  Future<Map<String, dynamic>> coinDriveState({String channel = 'live'}) async =>
      await _get('/api/coin-drive/state', {'channel': channel});

  Future<Map<String, dynamic>> liveEvents({
    String channel = 'live',
    int since = 0,
  }) async =>
      await _get('/api/live-events', {'channel': channel, 'since': '$since'});

  Future<Map<String, dynamic>> liveStatus() async => await _get('/api/live/status');

  /// Simulasi event TikTok LIVE (mock) untuk menguji alur penjualan teater.
  Future<Map<String, dynamic>> simulateLive({String channel = 'live', int count = 5}) async =>
      await _post('/api/live/simulate', {'channel': channel, 'count': count});

  Future<Map<String, dynamic>> theaterHealth() async => await _get('/api/health');

  // --------------------------------------------------------------------- //
  // Persisted theater live sessions

  Future<Map<String, dynamic>> theaterSessionCreate({
    String channel = 'live',
    String? name,
    String? brand,
    String state = 'draft',
    String? tiktokUsername,
  }) async =>
      await _post('/api/theater/sessions', {
        'channel': channel,
        if (name != null) 'name': name,
        if (brand != null) 'brand': brand,
        'state': state,
        if (tiktokUsername != null) 'tiktokUsername': tiktokUsername,
      });

  Future<Map<String, dynamic>> theaterSessionCurrent({String channel = 'live'}) async =>
      await _get('/api/theater/sessions/current', {'channel': channel});

  Future<Map<String, dynamic>> theaterSessionGet(String id) async =>
      await _get('/api/theater/sessions/$id');

  Future<Map<String, dynamic>> theaterSessionUpdate(
    String id, {
    String? state,
    String? hostStatus,
    Map<String, dynamic>? currentProduct,
    int? giftCount,
    int? diamondCount,
  }) async =>
      await _patch('/api/theater/sessions/$id', {
        if (state != null) 'state': state,
        if (hostStatus != null) 'hostStatus': hostStatus,
        if (currentProduct != null) 'currentProduct': currentProduct,
        if (giftCount != null) 'giftCount': giftCount,
        if (diamondCount != null) 'diamondCount': diamondCount,
      });

  Future<Map<String, dynamic>> theaterSessionEnd(String id) async =>
      await _post('/api/theater/sessions/$id/end', const {});

  Future<Map<String, dynamic>> theaterSessionPushProduct(
    String id, {
    required Map<String, dynamic> product,
  }) async =>
      await _post('/api/theater/sessions/$id/products', {'product': product});

  Future<Map<String, dynamic>> theaterControlState({String channel = 'live'}) async =>
      await _get('/control/state', {'channel': channel});

  /// Cabut token di server (best-effort).
  Future<void> revoke() async {
    final token = _token;
    if (token == null || token.isEmpty) return;
    try {
      await _post('/v1/auth/revoke', {'token': token}, authenticated: false);
    } catch (_) {
      /* token tetap dibuang di sisi klien */
    } finally {
      forgetToken();
    }
  }

  void close() => _http.close();

  // --------------------------------------------------------------------- //

  Future<Map<String, dynamic>> _patch(String path, Map<String, dynamic> body) async {
    Future<Map<String, dynamic>> send(String? token) async {
      final request = http.Request('PATCH', _uri(path, null))
        ..headers.addAll({..._headers(token), 'content-type': 'application/json'})
        ..body = jsonEncode(body);
      final streamed = await _http.send(request);
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    }

    return hasToken ? _withAuth(send) : send(_token);
  }

  Future<Map<String, dynamic>> _get(String path, [Map<String, String>? query]) =>
      _withAuth((token) async {
        final response = await _http.get(_uri(path, query), headers: _headers(token));
        return _decode(response);
      });

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    bool authenticated = true,
  }) async {
    Future<Map<String, dynamic>> send(String? token) async {
      final response = await _http.post(
        _uri(path, null),
        headers: {..._headers(token), 'content-type': 'application/json'},
        body: jsonEncode(body),
      );
      return _decode(response);
    }

    return authenticated ? _withAuth(send) : send(_token);
  }

  Future<Map<String, dynamic>> _withAuth(
    Future<Map<String, dynamic>> Function(String token) send,
  ) async {
    if (!hasToken) {
      throw const ApiProblem(
        status: 401,
        code: 'unauthenticated',
        message: 'Belum ada token /v1. Masuk terlebih dahulu.',
      );
    }
    if (_expired) await _refresh();
    try {
      return await send(_token!);
    } on ApiProblem catch (problem) {
      if (!problem.isUnauthenticated) rethrow;
      await _refresh();
      return send(_token!);
    }
  }

  Future<void> _refresh() async {
    final refresh = _refreshToken;
    if (refresh == null || refresh.isEmpty) {
      forgetToken();
      throw const ApiProblem(
        status: 401,
        code: 'unauthenticated',
        message: 'Sesi berakhir. Silakan masuk lagi.',
      );
    }
    try {
      final body = await _post('/v1/auth/refresh', {'refresh_token': refresh}, authenticated: false);
      adopt(Session.fromJson(body));
      if (!hasToken) throw const ApiProblem(status: 401, code: 'unauthenticated', message: 'Refresh tidak menghasilkan token.');
    } on ApiProblem {
      forgetToken();
      rethrow;
    }
  }

  Uri _uri(String path, Map<String, String>? query) {
    final uri = Uri.parse('$_baseUrl$path');
    return query == null || query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  Map<String, String> _headers(String? token) => {
        'accept': 'application/json',
        if (token != null && token.isNotEmpty) 'authorization': 'Bearer $token',
      };

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body = const {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) body = Map<String, dynamic>.from(decoded);
        if (decoded is List) body = {'items': decoded};
      } catch (_) {
        /* isi bukan JSON — dilaporkan sebagai galat di bawah */
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return body;
    throw ApiProblem(
      status: response.statusCode,
      code: '${body['code'] ?? ''}',
      message: '${body['detail'] ?? body['title'] ?? 'HTTP ${response.statusCode}'}',
    );
  }

  static String _normalize(String baseUrl) {
    final trimmed = baseUrl.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.replaceAll(RegExp(r'/+$'), '');
  }

  static List<Map<String, dynamic>> _items(Map<String, dynamic> body) {
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  static String? _nextCursor(Map<String, dynamic> body) {
    final cursor = body['next_cursor'];
    if (cursor == null) return null;
    final value = '$cursor';
    return value.isEmpty ? null : value;
  }
}
