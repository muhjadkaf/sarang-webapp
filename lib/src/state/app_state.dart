import 'dart:async';

import 'package:flutter/foundation.dart';
import '../theme.dart';

import '../api/local_api.dart';
import '../api/models.dart';
import '../api/sarang_client.dart';
import '../api/session_store.dart';

/// State global aplikasi: sesi, cermin data, dan sinkron Odoo.
class AppState extends ChangeNotifier {
  AppState({SessionStore? store, SarangClient? client})
      : _store = store ?? SessionStore(),
        _sarangClient = client ?? SarangClient();

  final SessionStore _store;

  final LocalApi _api = LocalApi();
  final SarangClient _sarangClient;
  SessionStore get store => _store;

  SyncedUser? _user;
  AppSnapshot? _snapshot;
  bool _restoring = true;
  bool _syncing = false;
  bool _saving = false;
  String? _error;
  Timer? _timer;
  Timer? _debounce;

  LocalApi get api => _api;

  SarangClient get client => _sarangClient;

  SyncedUser? get user => _user;

  AppSnapshot? get snapshot => _snapshot;

  bool get restoring => _restoring;

  bool get signedIn => _user != null;

  bool get syncing => _syncing;

  bool get saving => _saving;

  String? get error => _error;

  AppTheme? _theme;

  AppTheme? get theme => _theme;
  set theme(AppTheme? value) {
    if (_theme == value) return;
    _theme = value;
    notifyListeners();
  }

  bool get autoSync => _snapshot?.settings.autoSync ?? false;

  /// Muat token tersimpan lalu ambil snapshot awal.
  Future<void> bootstrap() async {
    final token = await _store.loadToken();
    if (token != null) {
      _api.token = token;
      _sarangClient.setFallbackToken(token);
      try {
        await _refresh(quiet: true);
      } on ApiProblem catch (problem) {
        if (problem.isUnauthenticated) await _clearSession();
      } catch (_) {
        /* biarkan tampil layar masuk bila server belum siap */
      }
    }
    _restoring = false;
    notifyListeners();
    _restartTimer();
  }

  /// Masuk lewat API cermin. Bila Odoo hidup, kredensial Odoo divalidasi
  /// langsung; bila mati, kredensial terakhir yang berhasil tetap dipakai.
  Future<void> login({required String identifier, required String password}) async {
    final result = await _api.login(identifier: identifier, password: password);
    await _store.saveToken(result.token);
    _sarangClient.setFallbackToken(result.token);
    _user = result.user;
    await _refresh(quiet: true);
    _restartTimer();
  }

  Future<void> refresh({bool quiet = false}) => _refresh(quiet: quiet);

  Future<void> _refresh({bool quiet = false}) async {
    try {
      final next = await _api.snapshot();
      _snapshot = next;
      _user = next.user;
      _theme = next.settings.theme;
      _error = null;
      notifyListeners();
    } on ApiProblem catch (problem) {
      if (problem.isUnauthenticated) {
        await _clearSession();
        return;
      }
      if (!quiet) {
        _error = problem.message;
        notifyListeners();
      }
      rethrow;
    } catch (error) {
      if (!quiet) {
        _error = 'Gagal memuat data: $error';
        notifyListeners();
      }
      rethrow;
    }
  }

  /// Jalankan sinkron sekarang (dorong outbox + tarik perubahan Odoo).
  Future<SyncReport?> syncNow({bool silent = false}) async {
    if (_syncing) return null;
    _syncing = true;
    notifyListeners();
    SyncReport? report;
    try {
      report = await _api.sync();
      await _refresh(quiet: true);
    } on ApiProblem catch (problem) {
      if (problem.isUnauthenticated) {
        await _clearSession();
      } else if (!silent) {
        _error = problem.message;
      }
    } catch (error) {
      if (!silent) _error = 'Sinkron gagal: $error';
    } finally {
      _syncing = false;
      notifyListeners();
    }
    return report;
  }

  Future<LocalRecord> saveRecord(String collection, {String? id, required Map<String, dynamic> data}) async {
    final record = await _api.save(collection: collection, id: id, data: data);
    _scheduleSync();
    return record;
  }

  Future<void> deleteRecord(String id) async {
    await _api.remove(id);
    _scheduleSync();
  }

  Future<List<LocalRecord>> loadRecords(String collection) async => _api.records(collection);

  Future<SettingsResult> saveSettings({
    required String odooUrl,
    required String odooDb,
    required String odooUser,
    required String password,
    required bool autoSync,
    required AppTheme? theme,
  }) async {
    _saving = true;
    notifyListeners();
    try {
      final result = await _api.saveSettings(
        odooUrl: odooUrl,
        odooDb: odooDb,
        odooUser: odooUser,
        password: password,
        autoSync: autoSync,
        theme: theme,
      );
      await _refresh(quiet: true);
      return result;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await _api.logout();
    } catch (_) {
      /* token lokal tetap dihapus */
    } finally {
      await _clearSession();
    }
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> _clearSession() async {
    _api.token = null;
    _sarangClient.forgetToken();
    await _store.clear();
    _user = null;
    _snapshot = null;
    _timer?.cancel();
    notifyListeners();
  }

  void _scheduleSync() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () {
      if (autoSync) unawaited(syncNow(silent: true));
    });
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 45), (_) {
      if (autoSync) unawaited(syncNow(silent: true));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _debounce?.cancel();
    _api.close();
    super.dispose();
  }
}
