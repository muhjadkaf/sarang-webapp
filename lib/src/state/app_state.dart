import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../api/sarang_client.dart';
import '../api/session_store.dart';

/// State global aplikasi: klien `/v1` dan sesi token.
class AppState extends ChangeNotifier {
  AppState({SessionStore? store}) : _store = store ?? SessionStore();

  final SessionStore _store;

  SarangClient _client = SarangClient();
  Session? _session;
  bool _restoring = true;

  SarangClient get client => _client;

  Session? get session => _session;

  bool get restoring => _restoring;

  bool get signedIn => _session != null;

  /// Apakah sesi aktif memiliki peran steward/admin platform.
  bool get isSteward => _session?.isSteward ?? false;

  /// Apakah sesi aktif adalah admin platform.
  bool get isAdmin => _session?.isAdmin ?? false;

  /// Muat base URL dan sesi tersimpan sebelum layar pertama tampil.
  Future<void> bootstrap() async {
    final baseUrl = await _store.loadBaseUrl();
    _client = SarangClient(baseUrl: baseUrl);
    final saved = await _store.load();
    if (saved != null) {
      _client.adopt(saved);
      _session = saved;
    }
    _restoring = false;
    notifyListeners();
  }

  /// Terbitkan token `/v1`. Melempar [ApiProblem] bila ditolak server.
  Future<void> login({
    required String identifier,
    required String password,
    required String baseUrl,
  }) async {
    _client.close();
    _client = SarangClient(baseUrl: baseUrl);
    final session = await _client.issueToken(identifier: identifier, password: password);
    _session = session;
    await _store.saveBaseUrl(baseUrl);
    await _store.save(session);
    notifyListeners();
  }

  /// Cabut token di server (best-effort) lalu hapus sesi lokal.
  Future<void> logout() async {
    try {
      await _client.revoke();
    } finally {
      _session = null;
      await _store.clear();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}
