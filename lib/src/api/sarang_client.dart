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
      } catch (_) {
        /* isi bukan JSON — dilaporkan sebagai galat di bawah */
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return body;
    throw ApiProblem(
      status: response.statusCode,
      code: '${body['code'] ?? ''}',
      title: '${body['title'] ?? ''}',
      type: '${body['type'] ?? ''}',
      message: '${body['detail'] ?? body['title'] ?? body['message'] ?? 'HTTP ${response.statusCode}'}',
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
