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

  Future<AuthResult> login({required String identifier, required String password}) async {
    final body = await _send('POST', '/api/auth/login', payload: {
      'identifier': identifier.trim(),
      'password': password,
    }, authenticated: false);
    final result = AuthResult.fromJson(body);
    if (result.token.isEmpty) {
      throw const ApiProblem(status: 500, code: 'invalid_response', message: 'Server tidak mengembalikan token.');
    }
    token = result.token;
    return result;
  }

  Future<AppSnapshot> snapshot() async => AppSnapshot.fromJson(await _send('GET', '/api/state'));

  Future<List<LocalRecord>> records(String collection) async {
    final body = await _send('GET', '/api/records?collection=${Uri.encodeQueryComponent(collection)}');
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
    int? expectedVersion,
    String? mutationId,
  }) async {
    final body = await _send('POST', '/api/records', payload: {
      'collection': collection,
      if (id != null && id.isNotEmpty) 'id': id,
      'data': data,
      if (expectedVersion != null) 'expected_version': expectedVersion,
      if (mutationId != null && mutationId.isNotEmpty) 'mutation_id': mutationId,
    });
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<void> remove(String id) async {
    await _send('DELETE', '/api/records/${Uri.encodeComponent(id)}');
  }

  Future<SyncReport> sync() async => SyncReport.fromJson(await _send('POST', '/api/sync'));

  Future<List<Map<String, dynamic>>> audit() async {
    final body = await _send('GET', '/api/audit');
    final raw = body['items'] ?? body['result'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<List<SyncConflict>> conflicts() async {
    final body = await _send('GET', '/api/conflicts');
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => SyncConflict.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> resolveConflict(String id, String resolution) async {
    await _send('POST', '/api/conflicts', payload: {
      'id': id,
      'resolution': resolution,
    });
  }

  Future<SettingsResult> saveSettings({
    required String odooUrl,
    required String odooDb,
    required String odooUser,
    String password = '',
    required bool autoSync,
    AppTheme? theme,
  }) async {
    final body = await _send('PUT', '/api/settings', payload: {
      'odoo_url': odooUrl,
      'odoo_db': odooDb,
      'odoo_user': odooUser,
      if (password.isNotEmpty) 'odoo_password': password,
      'auto_sync': autoSync,
      if (theme != null) 'theme': theme.name,
    });
    return SettingsResult.fromJson(body);
  }

  Future<void> logout() async {
    try {
      await _send('POST', '/api/auth/logout', payload: const {});
    } finally {
      token = null;
    }
  }

  Future<List<LocalRecord>> websites() async {
    final body = await _send('GET', '/api/website/websites');
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => LocalRecord.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<LocalRecord> saveWebsite({String? id, required Map<String, dynamic> data}) async {
    final body = await _send(id == null || id.isEmpty ? 'POST' : 'PUT',
        id == null || id.isEmpty ? '/api/website/websites' : '/api/website/websites/${Uri.encodeComponent(id)}',
        payload: {'data': data});
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<void> removeWebsite(String id) async {
    await _send('DELETE', '/api/website/websites/${Uri.encodeComponent(id)}');
  }

  Future<List<LocalRecord>> webPages({String? websiteId}) async {
    final path = websiteId == null || websiteId.isEmpty
        ? '/api/website/pages'
        : '/api/website/pages?website_id=${Uri.encodeQueryComponent(websiteId)}';
    final body = await _send('GET', path);
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => LocalRecord.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<LocalRecord> saveWebPage({String? id, required Map<String, dynamic> data}) async {
    final body = await _send(id == null || id.isEmpty ? 'POST' : 'PUT',
        id == null || id.isEmpty ? '/api/website/pages' : '/api/website/pages/${Uri.encodeComponent(id)}',
        payload: {'data': data});
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<LocalRecord> setWebPagePublished(String id, bool published) async {
    final body = await _send('POST', '/api/website/pages/${Uri.encodeComponent(id)}/${published ? 'publish' : 'unpublish'}');
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<void> removeWebPage(String id) async {
    await _send('DELETE', '/api/website/pages/${Uri.encodeComponent(id)}');
  }

  Future<List<LocalRecord>> blogPosts({String? websiteId}) async {
    final path = websiteId == null || websiteId.isEmpty
        ? '/api/website/posts'
        : '/api/website/posts?website_id=${Uri.encodeQueryComponent(websiteId)}';
    final body = await _send('GET', path);
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => LocalRecord.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<LocalRecord> saveBlogPost({String? id, required Map<String, dynamic> data}) async {
    final body = await _send(id == null || id.isEmpty ? 'POST' : 'PUT',
        id == null || id.isEmpty ? '/api/website/posts' : '/api/website/posts/${Uri.encodeComponent(id)}',
        payload: {'data': data});
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<LocalRecord> setBlogPostPublished(String id, bool published) async {
    final body = await _send('POST', '/api/website/posts/${Uri.encodeComponent(id)}/${published ? 'publish' : 'unpublish'}');
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<void> removeBlogPost(String id) async {
    await _send('DELETE', '/api/website/posts/${Uri.encodeComponent(id)}');
  }

  Future<List<LocalRecord>> webGalleries({String? websiteId}) async {
    final path = websiteId == null || websiteId.isEmpty
        ? '/api/website/galleries'
        : '/api/website/galleries?website_id=${Uri.encodeQueryComponent(websiteId)}';
    final body = await _send('GET', path);
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => LocalRecord.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<LocalRecord> saveWebGallery({String? id, required Map<String, dynamic> data}) async {
    final body = await _send(id == null || id.isEmpty ? 'POST' : 'PUT',
        id == null || id.isEmpty ? '/api/website/galleries' : '/api/website/galleries/${Uri.encodeComponent(id)}',
        payload: {'data': data});
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<LocalRecord> setWebGalleryPublished(String id, bool published) async {
    final body = await _send('POST', '/api/website/galleries/${Uri.encodeComponent(id)}/${published ? 'publish' : 'unpublish'}');
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<void> removeWebGallery(String id) async {
    await _send('DELETE', '/api/website/galleries/${Uri.encodeComponent(id)}');
  }

  Future<List<LocalRecord>> projectActivities({String? websiteId, String? colonyCode}) async {
    final params = <String, String>{};
    if (websiteId != null && websiteId.isNotEmpty) params['website_id'] = websiteId;
    if (colonyCode != null && colonyCode.isNotEmpty) params['colony_code'] = colonyCode;
    final path = params.isEmpty
        ? '/api/website/projects'
        : '/api/website/projects?${params.entries.map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}').join('&')}';
    final body = await _send('GET', path);
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => LocalRecord.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<LocalRecord> saveProjectActivity({String? id, required Map<String, dynamic> data}) async {
    final body = await _send(id == null || id.isEmpty ? 'POST' : 'PUT',
        id == null || id.isEmpty ? '/api/website/projects' : '/api/website/projects/${Uri.encodeComponent(id)}',
        payload: {'data': data});
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<LocalRecord> setProjectActivityPublished(String id, bool published) async {
    final body = await _send('POST', '/api/website/projects/${Uri.encodeComponent(id)}/${published ? 'publish' : 'unpublish'}');
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<void> removeProjectActivity(String id) async {
    await _send('DELETE', '/api/website/projects/${Uri.encodeComponent(id)}');
  }

  Future<List<Map<String, dynamic>>> sarangMemberships({String? colonyCode, String? status}) async {
    final params = <String, String>{};
    if (colonyCode != null && colonyCode.isNotEmpty) params['colony_code'] = colonyCode;
    if (status != null && status.isNotEmpty) params['status'] = status;
    final path = params.isEmpty
        ? '/api/sarang/memberships'
        : '/api/sarang/memberships?${params.entries.map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}').join('&')}';
    final body = await _send('GET', path);
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<List<Map<String, dynamic>>> sarangProjectTemplates() async {
    final body = await _send('GET', '/api/sarang/project-templates');
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>> createProjectFromTemplate(String templateId, {required String name, String? dateStart, String? date}) async {
    final body = await _send('POST', '/api/sarang/project-templates/${Uri.encodeComponent(templateId)}/create', payload: {
      'name': name,
      if (dateStart != null) 'date_start': dateStart,
      if (date != null) 'date': date,
    });
    return Map<String, dynamic>.from(body['project'] as Map? ?? const {});
  }

  Future<Map<String, dynamic>> updateProjectTemplate(String templateId, {
    String? name,
    String? description,
    List<Map<String, dynamic>>? tasks,
    List<Map<String, dynamic>>? milestones,
    List<Map<String, dynamic>>? rab,
  }) async {
    final payload = <String, dynamic>{
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (tasks != null) 'tasks': tasks,
      if (milestones != null) 'milestones': milestones,
      if (rab != null) 'rab': rab,
    };
    return await _send('PUT', '/api/sarang/project-templates/${Uri.encodeComponent(templateId)}/update', payload: payload);
  }

  Future<Map<String, dynamic>> approveSarangMembership(String id, {String roleCode = 'member', String? note}) async {
    final body = await _send('POST', '/api/sarang/memberships/${Uri.encodeComponent(id)}/approve',
        payload: {'role_code': roleCode, if (note != null) 'note': note});
    return Map<String, dynamic>.from(body['record'] as Map? ?? const {});
  }

  Future<Map<String, dynamic>> rejectSarangMembership(String id, {String? note}) async {
    final body = await _send('POST', '/api/sarang/memberships/${Uri.encodeComponent(id)}/reject',
        payload: {if (note != null) 'note': note});
    return Map<String, dynamic>.from(body['record'] as Map? ?? const {});
  }

  Future<Map<String, dynamic>> blockSarangMembership(String id, {String? note}) async {
    final body = await _send('POST', '/api/sarang/memberships/${Uri.encodeComponent(id)}/block',
        payload: {if (note != null) 'note': note});
    return Map<String, dynamic>.from(body['record'] as Map? ?? const {});
  }

  Future<List<Map<String, dynamic>>> sarangDonations({String? state, String? projectId}) async {
    final params = <String, String>{};
    if (state != null && state.isNotEmpty) params['state'] = state;
    if (projectId != null && projectId.isNotEmpty) params['project_id'] = projectId;
    final path = params.isEmpty
        ? '/api/sarang/donations'
        : '/api/sarang/donations?${params.entries.map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}').join('&')}';
    final body = await _send('GET', path);
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<List<Map<String, dynamic>>> sarangDonationSummary() async {
    final body = await _send('GET', '/api/sarang/donations/summary');
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>> sarangDonationReconcile() async {
    final body = await _send('POST', '/api/sarang/donations/reconcile');
    return Map<String, dynamic>.from(body as Map? ?? const {});
  }

  Future<Map<String, dynamic>> sarangDiagnostics() async {
    final body = await _send('GET', '/api/sarang/diagnostics');
    return Map<String, dynamic>.from(body as Map? ?? const {});
  }

  Future<Map<String, dynamic>> sarangDiagnosticsRepair() async {
    final body = await _send('POST', '/api/sarang/diagnostics/repair');
    return Map<String, dynamic>.from(body as Map? ?? const {});
  }

  Future<Map<String, dynamic>> createSarangDonation({
    required String donorName,
    required List<Map<String, dynamic>> allocations,
    String? donorEmail,
    String? donorPhone,
    bool isAnonymous = false,
    String? transferRef,
    String? note,
    String? paymentDate,
  }) async {
    final payload = <String, dynamic>{
      'donor_name': donorName,
      'allocations': allocations,
      'is_anonymous': isAnonymous,
    };
    if (donorEmail != null && donorEmail.isNotEmpty) payload['donor_email'] = donorEmail;
    if (donorPhone != null && donorPhone.isNotEmpty) payload['donor_phone'] = donorPhone;
    if (transferRef != null && transferRef.isNotEmpty) payload['transfer_ref'] = transferRef;
    if (note != null && note.isNotEmpty) payload['note'] = note;
    if (paymentDate != null && paymentDate.isNotEmpty) payload['payment_date'] = paymentDate;
    final body = await _send('POST', '/api/sarang/donations', payload: payload);
    return Map<String, dynamic>.from(body as Map? ?? const {});
  }

  Future<Map<String, dynamic>> verifySarangDonation(String id) async {
    final body = await _send('POST', '/api/sarang/donations/${Uri.encodeComponent(id)}/verify');
    return Map<String, dynamic>.from(body as Map? ?? const {});
  }

  Future<Map<String, dynamic>> rejectSarangDonation(String id, {String? reason}) async {
    final body = await _send('POST', '/api/sarang/donations/${Uri.encodeComponent(id)}/reject',
        payload: {if (reason != null) 'reason': reason});
    return Map<String, dynamic>.from(body as Map? ?? const {});
  }

  Future<Map<String, dynamic>> postSarangDonation(String id) async {
    final body = await _send('POST', '/api/sarang/donations/${Uri.encodeComponent(id)}/post');
    return Map<String, dynamic>.from(body as Map? ?? const {});
  }

  Future<Map<String, dynamic>> reverseSarangDonation(String id, {String? reason}) async {
    final body = await _send('POST', '/api/sarang/donations/${Uri.encodeComponent(id)}/reverse',
        payload: {if (reason != null) 'reason': reason});
    return Map<String, dynamic>.from(body as Map? ?? const {});
  }

  Future<List<LocalRecord>> pustakaBooks({String? libraryId, String? query}) async {
    final params = <String, String>{};
    if (libraryId != null && libraryId.isNotEmpty) params['library_id'] = libraryId;
    if (query != null && query.isNotEmpty) params['q'] = query;
    final path = params.isEmpty
        ? '/api/pustaka/books'
        : '/api/pustaka/books?${params.entries.map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}').join('&')}';
    final body = await _send('GET', path);
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => LocalRecord.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<LocalRecord> savePustakaBook({String? id, required Map<String, dynamic> data}) async {
    final body = await _send(id == null || id.isEmpty ? 'POST' : 'PUT',
        id == null || id.isEmpty ? '/api/pustaka/books' : '/api/pustaka/books/${Uri.encodeComponent(id)}',
        payload: {'data': data});
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<void> removePustakaBook(String id) async {
    await _send('DELETE', '/api/pustaka/books/${Uri.encodeComponent(id)}');
  }

  Future<List<LocalRecord>> pustakaLoans({String? status}) async {
    final path = status == null || status.isEmpty
        ? '/api/pustaka/loans'
        : '/api/pustaka/loans?status=${Uri.encodeQueryComponent(status)}';
    final body = await _send('GET', path);
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => LocalRecord.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<LocalRecord> savePustakaLoan({String? id, required Map<String, dynamic> data}) async {
    final body = await _send(id == null || id.isEmpty ? 'POST' : 'PUT',
        id == null || id.isEmpty ? '/api/pustaka/loans' : '/api/pustaka/loans/${Uri.encodeComponent(id)}',
        payload: {'data': data});
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<void> removePustakaLoan(String id) async {
    await _send('DELETE', '/api/pustaka/loans/${Uri.encodeComponent(id)}');
  }

  // Pustaka generik (library, author, publisher, category, copy, ebook, member, reservation, fine)
  Future<List<LocalRecord>> pustakaCollection(String entity, {String? query}) async {
    final path = query == null || query.isEmpty
        ? '/api/pustaka/$entity'
        : '/api/pustaka/$entity?q=${Uri.encodeQueryComponent(query)}';
    final body = await _send('GET', path);
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => LocalRecord.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<LocalRecord> savePustakaCollection(String entity, {String? id, required Map<String, dynamic> data}) async {
    final body = await _send(id == null || id.isEmpty ? 'POST' : 'PUT',
        id == null || id.isEmpty ? '/api/pustaka/$entity' : '/api/pustaka/$entity/${Uri.encodeComponent(id)}',
        payload: {'data': data});
    return LocalRecord.fromJson(Map<String, dynamic>.from(body['record'] as Map? ?? const {}));
  }

  Future<void> removePustakaCollection(String entity, String id) async {
    await _send('DELETE', '/api/pustaka/$entity/${Uri.encodeComponent(id)}');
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
      if (method != 'GET') 'Idempotency-Key': 'sarang-${DateTime.now().microsecondsSinceEpoch}',
      if (authenticated) ..._authHeader(),
    };

    final http.Response response;
    switch (method) {
      case 'GET':
        response = await _http.get(uri, headers: headers);
      case 'DELETE':
        response = await _http.delete(uri, headers: headers);
      case 'PUT':
        response = await _http.put(uri, headers: headers, body: jsonEncode(payload ?? const {}));
      default:
        response = await _http.post(uri, headers: headers, body: jsonEncode(payload ?? const {}));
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
      message: '${body['detail'] ?? body['title'] ?? 'HTTP ${response.statusCode}'}',
    );
  }

  Map<String, String> _authHeader() {
    final value = token;
    if (value == null || value.isEmpty) return const {};
    return {'authorization': 'Bearer $value'};
  }

  static String _normalize(String baseUrl) => baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
}
