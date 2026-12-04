import '../theme.dart';

/// Galat API (`application/problem+json`, RFC 9457).
class ApiProblem implements Exception {
  const ApiProblem({
    required this.status,
    required this.code,
    required this.message,
    this.title = '',
    this.type = '',
  });

  final int status;
  final String code;
  final String message;

  /// Judul singkat galat (RFC 9457 `title`).
  final String title;

  /// URI tipe galat (RFC 9457 `type`).
  final String type;

  bool get isUnauthenticated => status == 401 || status == 403;

  bool get isServerError => status >= 500;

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
  });

  final String id;
  final String collection;
  final int? odooId;
  final Map<String, dynamic> data;
  final DateTime? updatedAt;
  final bool dirty;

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
  });

  final bool ok;
  final String status;
  final String message;
  final int pushed;
  final int pulled;
  final int pending;

  factory SyncReport.fromJson(Map<String, dynamic> json) => SyncReport(
        ok: json['ok'] == true,
        status: '${json['status'] ?? 'luring'}',
        message: '${json['message'] ?? ''}',
        pushed: (json['pushed'] as num?)?.toInt() ?? 0,
        pulled: (json['pulled'] as num?)?.toInt() ?? 0,
        pending: (json['pending'] as num?)?.toInt() ?? 0,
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
class Session {
  const Session({
    required this.token,
    required this.refreshToken,
    required this.expiresAt,
    required this.worker,
    required this.colony,
    required this.roles,
  });

  final String token;
  final String refreshToken;
  final DateTime? expiresAt;
  final Worker worker;
  final Colony colony;
  final List<String> roles;

  /// Apakah sesi ini memiliki peran [role].
  bool hasRole(String role) => roles.contains(role);

  /// Steward atau admin platform: boleh melakukan aksi steward.
  bool get isSteward => hasRole('steward') || hasRole('admin');

  /// Admin platform.
  bool get isAdmin => hasRole('admin');

  factory Session.fromJson(Map<String, dynamic> json) => Session(
        token: '${json['token'] ?? ''}',
        refreshToken: '${json['refresh_token'] ?? ''}',
        expiresAt: DateTime.tryParse('${json['expires_at'] ?? ''}'),
        worker: Worker.fromJson(_map(json['worker'])),
        colony: Colony.fromJson(_map(json['colony'])),
        roles: (json['roles'] as List? ?? const [])
            .map((role) => '$role')
            .where((role) => role.isNotEmpty)
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'token': token,
        'refresh_token': refreshToken,
        'expires_at': expiresAt?.toUtc().toIso8601String(),
        'worker': worker.toJson(),
        'colony': colony.toJson(),
        'roles': roles,
      };
}

class Worker {
  const Worker({required this.id, required this.name, required this.code});

  final String id;
  final String name;
  final String code;

  factory Worker.fromJson(Map<String, dynamic> json) => Worker(
        id: '${json['id'] ?? ''}',
        name: '${json['name'] ?? ''}',
        code: '${json['code'] ?? ''}',
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'code': code};
}

class Colony {
  const Colony({required this.id, required this.code, this.name, this.status, this.timezone});

  final String id;
  final String code;
  final String? name;
  final String? status;
  final String? timezone;

  factory Colony.fromJson(Map<String, dynamic> json) => Colony(
        id: '${json['id'] ?? ''}',
        code: '${json['code'] ?? ''}',
        name: json['name'] == null ? null : '${json['name']}',
        status: json['status'] == null ? null : '${json['status']}',
        timezone: json['timezone'] == null ? null : '${json['timezone']}',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        if (name != null) 'name': name,
        if (status != null) 'status': status,
        if (timezone != null) 'timezone': timezone,
      };
}

class Resource {
  const Resource({
    required this.id,
    required this.kind,
    required this.name,
    required this.active,
    required this.version,
    this.unit,
  });

  final String id;
  final String kind;
  final String name;
  final String? unit;
  final bool active;
  final int version;

  factory Resource.fromJson(Map<String, dynamic> json) => Resource(
        id: '${json['id'] ?? ''}',
        kind: '${json['kind'] ?? ''}',
        name: '${json['name'] ?? ''}',
        unit: json['unit'] == null ? null : '${json['unit']}',
        active: json['active'] == true,
        version: (json['version'] as num?)?.toInt() ?? 0,
      );
}

class Mission {
  const Mission({
    required this.id,
    required this.title,
    required this.state,
    required this.version,
    required this.proofRequired,
    this.template,
    this.colony,
    this.description,
    this.due,
    this.assignedTo,
    this.confirmer,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String state;
  final int version;
  final bool proofRequired;
  final String? template;
  final String? colony;
  final String? description;
  final DateTime? due;
  final String? assignedTo;
  final String? confirmer;
  final DateTime? updatedAt;

  factory Mission.fromJson(Map<String, dynamic> json) => Mission(
        id: '${json['id'] ?? ''}',
        title: '${json['title'] ?? ''}',
        state: '${json['state'] ?? ''}',
        version: (json['version'] as num?)?.toInt() ?? 0,
        proofRequired: json['proof_required'] == true,
        template: json['template'] == null ? null : '${json['template']}',
        colony: json['colony'] == null ? null : '${json['colony']}',
        description: json['description'] == null ? null : '${json['description']}',
        due: DateTime.tryParse('${json['due'] ?? ''}'),
        assignedTo: json['assigned_to'] == null ? null : '${json['assigned_to']}',
        confirmer: json['confirmer'] == null ? null : '${json['confirmer']}',
        updatedAt: DateTime.tryParse('${json['updated_at'] ?? ''}'),
      );
}

class SarangEvent {
  const SarangEvent({
    required this.id,
    required this.seq,
    required this.type,
    required this.subject,
    required this.data,
    this.actor,
    this.at,
  });

  final String id;
  final int seq;
  final String type;
  final String subject;
  final Map<String, dynamic> data;
  final String? actor;
  final DateTime? at;

  factory SarangEvent.fromJson(Map<String, dynamic> json) => SarangEvent(
        id: '${json['id'] ?? ''}',
        seq: (json['seq'] as num?)?.toInt() ?? 0,
        type: '${json['type'] ?? ''}',
        subject: '${json['subject'] ?? ''}',
        data: _map(json['data']),
        actor: json['actor'] == null ? null : '${json['actor']}',
        at: DateTime.tryParse('${json['at'] ?? ''}'),
      );
}

/// Satu halaman `{items, next_cursor}` dari gateway.
class Page<T> {
  const Page({required this.items, this.nextCursor});

  final List<T> items;
  final String? nextCursor;

  bool get hasMore => (nextCursor ?? '').isNotEmpty;
}

/// Produk dari katalog Odoo (`/v1/products`).
class Product {
  const Product({
    required this.id,
    required this.name,
    this.code,
    this.price,
    this.currency,
    this.category,
    this.description,
    this.active = true,
  });

  final int id;
  final String name;
  final String? code;
  final double? price;
  final String? currency;
  final String? category;
  final String? description;
  final bool active;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: '${json['name'] ?? ''}',
        code: json['code'] == null ? null : '${json['code']}',
        price: (json['price'] as num?)?.toDouble(),
        currency: json['currency'] == null ? null : '${json['currency']}',
        category: json['category'] == null ? null : '${json['category']}',
        description: json['description'] == null ? null : '${json['description']}',
        active: json['active'] != false,
      );
}

/// Teater dari `/v1/theaters`.
class Theater {
  const Theater({
    required this.name,
    required this.slug,
    this.actions = const [],
  });

  final String name;
  final String slug;
  final List<String> actions;

  factory Theater.fromJson(Map<String, dynamic> json) => Theater(
        name: '${json['name'] ?? json['slug'] ?? ''}',
        slug: '${json['slug'] ?? ''}',
        actions: (json['actions'] as List? ?? const []).map((a) => '$a').toList(),
      );
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

/// Sesi live teater yang dipersist di Worker/D1 (dan best-effort Odoo).
class TheaterLiveSession {
  const TheaterLiveSession({
    required this.id,
    required this.channel,
    this.name,
    this.brand,
    this.state = 'draft',
    this.hostStatus = 'offline',
    this.currentProduct,
    this.tiktokUsername,
    this.giftCount = 0,
    this.diamondCount = 0,
    this.odooId,
    this.startedAt,
    this.endedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String channel;
  final String? name;
  final String? brand;
  final String state;
  final String hostStatus;
  final Map<String, dynamic>? currentProduct;
  final String? tiktokUsername;
  final int giftCount;
  final int diamondCount;
  final int? odooId;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => state == 'draft' || state == 'live';

  factory TheaterLiveSession.fromJson(Map<String, dynamic> json) {
    DateTime? parse(Object? value) {
      if (value == null) return null;
      if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true).toLocal();
      final text = value.toString();
      if (text.isEmpty) return null;
      return DateTime.tryParse(text)?.toLocal();
    }

    final product = json['currentProduct'] ?? json['current_product'];
    return TheaterLiveSession(
      id: '${json['id'] ?? ''}',
      channel: '${json['channel'] ?? 'live'}',
      name: json['name']?.toString(),
      brand: json['brand']?.toString(),
      state: '${json['state'] ?? 'draft'}',
      hostStatus: '${json['hostStatus'] ?? json['host_status'] ?? 'offline'}',
      currentProduct: product is Map ? Map<String, dynamic>.from(product) : null,
      tiktokUsername: (json['tiktokUsername'] ?? json['tiktok_username'])?.toString(),
      giftCount: (json['giftCount'] ?? json['gift_count'] ?? 0) is num
          ? ((json['giftCount'] ?? json['gift_count'] ?? 0) as num).toInt()
          : int.tryParse('${json['giftCount'] ?? json['gift_count'] ?? 0}') ?? 0,
      diamondCount: (json['diamondCount'] ?? json['diamond_count'] ?? 0) is num
          ? ((json['diamondCount'] ?? json['diamond_count'] ?? 0) as num).toInt()
          : int.tryParse('${json['diamondCount'] ?? json['diamond_count'] ?? 0}') ?? 0,
      odooId: (json['odooId'] ?? json['odoo_id']) is num ? ((json['odooId'] ?? json['odoo_id']) as num).toInt() : int.tryParse('${json['odooId'] ?? json['odoo_id'] ?? ''}'),
      startedAt: parse(json['startedAt'] ?? json['started_at']),
      endedAt: parse(json['endedAt'] ?? json['ended_at']),
      createdAt: parse(json['createdAt'] ?? json['created_at']),
      updatedAt: parse(json['updatedAt'] ?? json['updated_at']),
    );
  }
}
