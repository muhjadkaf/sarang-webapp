/// Galat gateway `/v1` (`application/problem+json`, RFC 9457).
class ApiProblem implements Exception {
  const ApiProblem({required this.status, required this.code, required this.message});

  final int status;
  final String code;
  final String message;

  bool get isUnauthenticated => status == 401 || status == 403;

  @override
  String toString() => code.isEmpty ? message : '$message ($code)';
}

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
