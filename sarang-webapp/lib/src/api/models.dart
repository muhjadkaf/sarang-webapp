import '../theme.dart';

/// Galat API (`application/problem+json`, RFC 9457).
class ApiProblem implements Exception {
  const ApiProblem({required this.status, required this.code, required this.message});

  final int status;
  final String code;
  final String message;

  bool get isUnauthenticated => status == 401 || status == 403;

  @override
  String toString() => code.isEmpty ? message : '$message ($code)';
}

class SyncedUser {
  const SyncedUser({required this.login, required this.name, required this.role});

  final String login;
  final String name;
  final String role;

  String get displayName => name.isEmpty ? login : name;

  String get roleLabel => switch (role) {
        'admin' => 'Admin',
        'ratu' => 'Ratu',
        'kasir' => 'Kasir',
        'surveyor' => 'Surveyor',
        'kurir' => 'Kurir',
        'pustakawan' => 'Pustakawan',
        'anggota' => 'Anggota',
        'semut' => 'Semut',
        _ => role.isEmpty ? 'Semut' : role,
      };

  factory SyncedUser.fromJson(Map<String, dynamic> json) => SyncedUser(
        login: '${json['login'] ?? ''}',
        name: '${json['name'] ?? ''}',
        role: '${json['role'] ?? 'semut'}',
      );
}

class MenuEntry {
  const MenuEntry({
    required this.key,
    required this.label,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.dedicated,
    required this.roles,
  });

  final String key;
  final String label;
  final String subtitle;
  final String category;
  final String icon;
  final String dedicated;
  final List<String> roles;

  factory MenuEntry.fromJson(Map<String, dynamic> json) => MenuEntry(
        key: '${json['key'] ?? ''}',
        label: '${json['label'] ?? ''}',
        subtitle: '${json['subtitle'] ?? ''}',
        category: '${json['category'] ?? ''}',
        icon: '${json['icon'] ?? ''}',
        dedicated: '${json['dedicated'] ?? ''}',
        roles: (json['roles'] as List? ?? const [])
            .map((role) => '$role')
            .where((role) => role.isNotEmpty)
            .toList(),
      );

  bool get restricted => roles.isNotEmpty;
}

class LocalRecord {
  const LocalRecord({
    required this.id,
    required this.collection,
    required this.odooId,
    required this.data,
    required this.updatedAt,
    required this.dirty,
    this.version = 1,
    this.conflictState = 'none',
    this.conflictId,
  });

  final String id;
  final String collection;
  final int? odooId;
  final Map<String, dynamic> data;
  final DateTime? updatedAt;
  final bool dirty;
  final int version;
  final String conflictState;
  final String? conflictId;

  factory LocalRecord.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    return LocalRecord(
      id: '${json['id'] ?? ''}',
      collection: '${json['collection'] ?? ''}',
      odooId: (json['odoo_id'] as num?)?.toInt(),
      data: raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{},
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['updated_at'] as num?)?.toInt() ?? 0,
      ),
      dirty: json['dirty'] == true,
      version: (json['version'] as num?)?.toInt() ?? 1,
      conflictState: '${json['conflict_state'] ?? 'none'}',
      conflictId: json['conflict_id'] == null ? null : '${json['conflict_id']}',
    );
  }

  String get title {
    final value = recordText(data, 'name');
    return value.isEmpty ? 'Tanpa judul' : value;
  }
}

class SyncInfo {
  const SyncInfo({
    required this.lastAt,
    required this.status,
    required this.message,
    required this.auto,
  });

  final DateTime? lastAt;
  final String status;
  final String message;
  final bool auto;

  factory SyncInfo.fromJson(Map<String, dynamic> json) {
    final milliseconds = (json['last_at'] as num?)?.toInt() ?? 0;
    return SyncInfo(
      lastAt: milliseconds > 0 ? DateTime.fromMillisecondsSinceEpoch(milliseconds) : null,
      status: '${json['status'] ?? 'belum'}',
      message: '${json['message'] ?? ''}',
      auto: json['auto'] == true,
    );
  }
}

class SettingsInfo {
  const SettingsInfo({
    required this.odooUrl,
    required this.odooDb,
    required this.odooUser,
    required this.autoSync,
    required this.hasPassword,
    required this.connected,
    required this.theme,
  });

  final String odooUrl;
  final String odooDb;
  final String odooUser;
  final bool autoSync;
  final bool hasPassword;
  final bool connected;
  final AppTheme? theme;

  factory SettingsInfo.fromJson(Map<String, dynamic> json) => SettingsInfo(
    odooUrl: '${json['odoo_url'] ?? ''}',
    odooDb: '${json['odoo_db'] ?? ''}',
    odooUser: '${json['odoo_user'] ?? 'admin'}',
    autoSync: json['auto_sync'] == true,
    hasPassword: json['has_password'] == true,
    connected: json['connected'] == true,
    theme: AppTheme.tryParse(json['theme'] as String?),
  );
}


class AppSnapshot {
  const AppSnapshot({
    required this.user,
    required this.menus,
    required this.counts,
    required this.pending,
    required this.settings,
    required this.sync,
  });

  final SyncedUser user;
  final List<MenuEntry> menus;
  final Map<String, int> counts;
  final int pending;
  final SettingsInfo settings;
  final SyncInfo sync;

  int get totalRecords => counts.values.fold(0, (total, value) => total + value);

  int countFor(String key) => counts[key] ?? 0;

  factory AppSnapshot.fromJson(Map<String, dynamic> json) {
    final rawCounts = json['counts'];
    final counts = <String, int>{};
    if (rawCounts is Map) {
      for (final entry in rawCounts.entries) {
        counts['${entry.key}'] = (entry.value as num?)?.toInt() ?? 0;
      }
    }
    return AppSnapshot(
      user: SyncedUser.fromJson(Map<String, dynamic>.from(json['user'] as Map? ?? const {})),
      menus: (json['menus'] as List? ?? const [])
          .whereType<Map>()
          .map((menu) => MenuEntry.fromJson(Map<String, dynamic>.from(menu)))
          .where((menu) => menu.key.isNotEmpty)
          .toList(),
      counts: counts,
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      settings: SettingsInfo.fromJson(Map<String, dynamic>.from(json['settings'] as Map? ?? const {})),
      sync: SyncInfo.fromJson(Map<String, dynamic>.from(json['sync'] as Map? ?? const {})),
    );
  }
}

class AuthResult {
  const AuthResult({required this.token, required this.user, required this.connected, required this.message});

  final String token;
  final SyncedUser user;
  final bool connected;
  final String message;

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    final odoo = Map<String, dynamic>.from(json['odoo'] as Map? ?? const {});
    return AuthResult(
      token: '${json['token'] ?? ''}',
      user: SyncedUser.fromJson(Map<String, dynamic>.from(json['user'] as Map? ?? const {})),
      connected: odoo['connected'] == true,
      message: '${odoo['message'] ?? ''}',
    );
  }
}

class SyncReport {
  const SyncReport({
    required this.ok,
    required this.status,
    required this.message,
    required this.pushed,
    required this.pulled,
    required this.pending,
    this.conflicts = 0,
  });

  final bool ok;
  final String status;
  final String message;
  final int pushed;
  final int pulled;
  final int pending;
  final int conflicts;

  factory SyncReport.fromJson(Map<String, dynamic> json) => SyncReport(
        ok: json['ok'] == true,
        status: '${json['status'] ?? 'luring'}',
        message: '${json['message'] ?? ''}',
        pushed: (json['pushed'] as num?)?.toInt() ?? 0,
        pulled: (json['pulled'] as num?)?.toInt() ?? 0,
        pending: (json['pending'] as num?)?.toInt() ?? 0,
        conflicts: (json['conflicts'] as num?)?.toInt() ?? 0,
      );
}

class SettingsResult {
  const SettingsResult({required this.ok, required this.connected, required this.message, required this.settings});

  final bool ok;
  final bool connected;
  final String message;
  final SettingsInfo settings;

  factory SettingsResult.fromJson(Map<String, dynamic> json) => SettingsResult(
        ok: json['ok'] == true,
        connected: json['connected'] == true,
        message: '${json['message'] ?? ''}',
        settings: SettingsInfo.fromJson(Map<String, dynamic>.from(json['settings'] as Map? ?? const {})),
      );
}

/// Nilai teks dari payload catatan.
String recordText(Map<String, dynamic> data, String key) => '${data[key] ?? ''}'.trim();

/// Nilai angka dari payload catatan (menerima teks berisi angka).
double? recordNumber(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.replaceAll(',', '.'));
  return null;
}

class SyncConflict {
  const SyncConflict({
    required this.id,
    required this.recordId,
    required this.collection,
    required this.local,
    required this.remote,
    required this.createdAt,
  });

  final String id;
  final String recordId;
  final String collection;
  final Map<String, dynamic> local;
  final Map<String, dynamic> remote;
  final int createdAt;

  factory SyncConflict.fromJson(Map<String, dynamic> json) => SyncConflict(
        id: '${json['id'] ?? ''}',
        recordId: '${json['record_id'] ?? ''}',
        collection: '${json['collection'] ?? ''}',
        local: json['local'] is Map
            ? Map<String, dynamic>.from(json['local'] as Map)
            : <String, dynamic>{},
        remote: json['remote'] is Map
            ? Map<String, dynamic>.from(json['remote'] as Map)
            : <String, dynamic>{},
        createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
      );
}

String recordAmountLabel(Map<String, dynamic> data) {
  final amount = recordNumber(data, 'amount');
  if (amount == null) return '—';
  return 'Rp ${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (match) => '${match[1]}.')}';
}

String menuCountLabel(int count) => count == 0 ? 'Belum ada data' : '$count catatan';

String syncStatusLabel(String status) => switch (status) {
      'tersambung' => 'Odoo tersambung',
      'luring' => 'Mode luring',
      'nonaktif' => 'Odoo belum diatur',
      'belum' => 'Belum sinkron',
      _ => status,
    };

Map<String, dynamic> decodeJsonObject(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
