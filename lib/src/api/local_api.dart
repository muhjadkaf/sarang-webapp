import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';
import '../theme.dart';

/// Klien API cermin Sarang Semut di Worker Sites (`/api/*`).
///
/// Bila [baseUrl] kosong, request memakai path relatif sehingga tetap
/// same-origin dengan situs. Token disimpan di perangkat dan dikirim sebagai
/// `Authorization: Bearer`.
class LocalApi {
  LocalApi({String baseUrl = '', http.Client? httpClient})
    : _baseUrl = _normalize(baseUrl),
      _http = httpClient ?? http.Client();

  final String _baseUrl;
  final http.Client _http;

  String? token;

  String get baseUrl => _baseUrl;

  Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    final body = await _send(
      'POST',
      '/api/auth/login',
      payload: {'identifier': identifier.trim(), 'password': password},
      authenticated: false,
    );
    final result = AuthResult.fromJson(body);
    if (result.token.isEmpty) {
      throw const ApiProblem(
        status: 500,
        code: 'invalid_response',
        message: 'Server tidak mengembalikan token.',
      );
    }
    token = result.token;
    return result;
  }

  Future<Map<String, dynamic>> getJson(String path) => _send('GET', path);

  Future<Map<String, dynamic>> postJson(
    String path, [
    Map<String, dynamic>? payload,
  ]) => _send('POST', path, payload: payload ?? const <String, dynamic>{});

  Future<Map<String, dynamic>> putJson(
    String path,
    Map<String, dynamic> payload,
  ) => _send('PUT', path, payload: payload);

  Future<AppSnapshot> snapshot() async =>
      AppSnapshot.fromJson(await _send('GET', '/api/state'));

  Future<List<LocalRecord>> records(String collection) async {
    final body = await _send(
      'GET',
      '/api/records?collection=${Uri.encodeQueryComponent(collection)}',
    );
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => LocalRecord.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<LocalRecord> save({
    String? id,
    required String collection,
    required Map<String, dynamic> data,
  }) async {
    final body = await _send(
      'POST',
      '/api/records',
      payload: {
        'collection': collection,
        if (id != null && id.isNotEmpty) 'id': id,
        'data': data,
      },
    );
    return LocalRecord.fromJson(
      Map<String, dynamic>.from(body['record'] as Map? ?? const {}),
    );
  }

  Future<void> remove(String id) async {
    await _send('DELETE', '/api/records/${Uri.encodeComponent(id)}');
  }

  Future<SyncReport> sync() async =>
      SyncReport.fromJson(await _send('POST', '/api/sync'));

  Future<SettingsResult> saveSettings({
    required String odooUrl,
    required String odooDb,
    required String odooUser,
    String password = '',
    required bool autoSync,
    AppTheme? theme,
  }) async {
    final body = await _send(
      'PUT',
      '/api/settings',
      payload: {
        'odoo_url': odooUrl,
        'odoo_db': odooDb,
        'odoo_user': odooUser,
        if (password.isNotEmpty) 'odoo_password': password,
        'auto_sync': autoSync,
        if (theme != null) 'theme': theme.name,
      },
    );
    return SettingsResult.fromJson(body);
  }

  Future<void> logout() async {
    try {
      await _send('POST', '/api/auth/logout', payload: const {});
    } finally {
      token = null;
    }
  }

  void close() => _http.close();

  // --------------------------------------------------------------------- //

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? payload,
    bool authenticated = true,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{
      'accept': 'application/json',
      if (payload != null) 'content-type': 'application/json',
      if (authenticated) ..._authHeader(),
    };

    final http.Response response;
    switch (method) {
      case 'GET':
        response = await _http.get(uri, headers: headers);
      case 'DELETE':
        response = await _http.delete(uri, headers: headers);
      case 'PUT':
        response = await _http.put(
          uri,
          headers: headers,
          body: jsonEncode(payload ?? const {}),
        );
      default:
        response = await _http.post(
          uri,
          headers: headers,
          body: jsonEncode(payload ?? const {}),
        );
    }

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
      message:
          '${body['detail'] ?? body['title'] ?? 'HTTP ${response.statusCode}'}',
    );
  }

  Map<String, String> _authHeader() {
    final value = token;
    if (value == null || value.isEmpty) return const {};
    return {'authorization': 'Bearer $value'};
  }

  static String _normalize(String baseUrl) =>
      baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
}
