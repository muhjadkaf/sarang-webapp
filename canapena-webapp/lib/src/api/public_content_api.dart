import 'dart:convert';

import 'package:http/http.dart' as http;

double _number(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.replaceAll('.', '').replaceAll(',', '.')) ?? 0;
  return 0;
}

/// Satu baris Rencana Anggaran Biaya (RAB) program.
class PublicRabLine {
  const PublicRabLine({
    required this.name,
    required this.category,
    required this.note,
    required this.amount,
  });

  final String name;
  final String category;
  final String note;
  final double amount;

  factory PublicRabLine.fromJson(Map<String, dynamic> json) => PublicRabLine(
        name: '${json['name'] ?? json['label'] ?? json['description'] ?? ''}'.trim(),
        category: '${json['category'] ?? json['account'] ?? json['group'] ?? ''}'.trim(),
        note: '${json['note'] ?? json['memo'] ?? ''}'.trim(),
        amount: _number(json['planned_amount'] ?? json['amount'] ?? json['total']),
      );
}

/// Milestone program beserta status dan progresnya.
class PublicMilestone {
  const PublicMilestone({
    required this.name,
    required this.deadline,
    required this.note,
    required this.status,
    required this.progress,
  });

  final String name;
  final String deadline;
  final String note;
  final String status;
  final int progress;

  bool get isDone => status == 'selesai' || progress >= 100;

  factory PublicMilestone.fromJson(Map<String, dynamic> json) {
    final rawStatus = '${json['status'] ?? ''}'.toLowerCase().trim();
    var progress = _number(json['progress'] ?? json['percent'] ?? 0).round();
    if (progress > 0 && progress <= 1) progress = (progress * 100).round();
    if (progress > 100) progress = 100;
    final done = rawStatus == 'selesai' || rawStatus == 'done' || progress >= 100;
    final running = rawStatus == 'berjalan' || rawStatus == 'proses' || rawStatus == 'progress' || (!done && progress > 0);
    return PublicMilestone(
      name: '${json['name'] ?? json['title'] ?? ''}'.trim(),
      deadline: '${json['deadline'] ?? json['date_deadline'] ?? json['end_date'] ?? ''}'.trim(),
      note: '${json['note'] ?? json['description'] ?? ''}'.trim(),
      status: done ? 'selesai' : (running ? 'berjalan' : 'rencana'),
      progress: done ? 100 : progress,
    );
  }
}

/// Satu misi/pekerjaan turunan milestone.
class PublicMission {
  const PublicMission({
    required this.name,
    required this.status,
    required this.deadline,
    required this.note,
  });

  final String name;
  final String status;
  final String deadline;
  final String note;

  bool get isDone => status == 'selesai';

  factory PublicMission.fromJson(Map<String, dynamic> json) {
    final rawStatus = '${json['status'] ?? ''}'.toLowerCase().trim();
    return PublicMission(
      name: '${json['name'] ?? json['title'] ?? ''}'.trim(),
      status: switch (rawStatus) {
        'selesai' || 'done' => 'selesai',
        'proses' || 'berjalan' || 'progress' => 'berjalan',
        _ => 'rencana',
      },
      deadline: '${json['deadline'] ?? json['date_deadline'] ?? ''}'.trim(),
      note: '${json['note'] ?? json['description'] ?? ''}'.trim(),
    );
  }
}

/// Kabar terbaru program: laporan progres, kendala lapangan, atau rencana.
class PublicUpdate {
  const PublicUpdate({
    required this.at,
    required this.title,
    required this.note,
    required this.kind,
    required this.progress,
  });

  final String at;
  final String title;
  final String note;
  final String kind;
  final int progress;

  String get kindLabel => switch (kind) {
        'kendala' => 'Kendala',
        'rencana' => 'Rencana',
        'laporan' => 'Laporan',
        _ => 'Progres',
      };

  factory PublicUpdate.fromJson(Map<String, dynamic> json) {
    final rawKind = '${json['kind'] ?? json['type'] ?? 'progres'}'.toLowerCase().trim();
    var progress = _number(json['progress'] ?? json['percent'] ?? 0).round();
    if (progress > 0 && progress <= 1) progress = (progress * 100).round();
    if (progress > 100) progress = 100;
    return PublicUpdate(
      at: '${json['at'] ?? json['date'] ?? json['created_at'] ?? ''}'.trim(),
      title: '${json['title'] ?? ''}'.trim(),
      note: '${json['note'] ?? json['body'] ?? json['description'] ?? ''}'.trim(),
      kind: switch (rawKind) {
        'kendala' || 'masalah' || 'hambatan' => 'kendala',
        'rencana' || 'plan' => 'rencana',
        'laporan' => 'laporan',
        _ => 'progres',
      },
      progress: progress,
    );
  }
}

/// Program yang dipublikasikan lewat endpoint publik worker.
class PublicCampaign {
  const PublicCampaign({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.category,
    required this.imageUrl,
    required this.raised,
    required this.target,
    required this.budget,
    required this.publishedAt,
    this.rab = const [],
    this.milestones = const [],
    this.missions = const [],
    this.updates = const [],
    this.startDate = '',
    this.endDate = '',
    this.updatedAt = '',
  });

  final String id;
  final String slug;
  final String title;
  final String description;
  final String category;
  final String imageUrl;
  final double raised;
  final double target;
  final double budget;
  final String publishedAt;
  final List<PublicRabLine> rab;
  final List<PublicMilestone> milestones;
  final List<PublicMission> missions;
  final List<PublicUpdate> updates;
  final String startDate;
  final String endDate;
  final String updatedAt;

  factory PublicCampaign.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(Object? raw, T Function(Map<String, dynamic>) build) {
      if (raw is! List) return const [];
      return raw.whereType<Map>().map((item) => build(Map<String, dynamic>.from(item))).toList();
    }

    return PublicCampaign(
      id: '${json['id'] ?? ''}',
      slug: '${json['slug'] ?? ''}',
      title: '${json['title'] ?? ''}'.trim(),
      description: '${json['description'] ?? ''}'.trim(),
      category: '${json['project_type'] ?? ''}'.trim(),
      imageUrl: '${json['cover_image_url'] ?? ''}'.trim(),
      raised: _number(json['funding_raised']),
      target: _number(json['funding_target']),
      budget: _number(json['budget_total']),
      publishedAt: '${json['published_at'] ?? ''}',
      rab: list(json['rab'], PublicRabLine.fromJson),
      milestones: list(json['milestones'], PublicMilestone.fromJson),
      missions: list(json['missions'] ?? json['tasks'], PublicMission.fromJson),
      updates: list(json['updates'], PublicUpdate.fromJson),
      startDate: '${json['start_date'] ?? ''}'.trim(),
      endDate: '${json['end_date'] ?? ''}'.trim(),
      updatedAt: '${json['updated_at'] ?? ''}'.trim(),
    );
  }
}

class PublicArticle {
  const PublicArticle({
    required this.id,
    required this.title,
    required this.summary,
    required this.body,
  });

  final String id;
  final String title;
  final String summary;
  final String body;

  factory PublicArticle.fromJson(Map<String, dynamic> json) => PublicArticle(
        id: '${json['id'] ?? ''}',
        title: '${json['title'] ?? ''}'.trim(),
        summary: '${json['summary'] ?? ''}'.trim(),
        body: '${json['body'] ?? ''}'.trim(),
      );
}

class PublicGalleryItem {
  const PublicGalleryItem({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
  });

  final String id;
  final String title;
  final String description;
  final String imageUrl;

  factory PublicGalleryItem.fromJson(Map<String, dynamic> json) => PublicGalleryItem(
        id: '${json['id'] ?? ''}',
        title: '${json['title'] ?? ''}'.trim(),
        description: '${json['description'] ?? ''}'.trim(),
        imageUrl: '${json['image_url'] ?? json['photo_url'] ?? json['file_url'] ?? ''}'.trim(),
      );
}

/// Pembaca konten publik — tanpa token, bisa dipakai pengunjung anonim.
class PublicContentApi {
  PublicContentApi({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;

  Future<Map<String, dynamic>> _get(String path) async {
    final response = await _http.get(
      Uri.parse(path),
      headers: const {'accept': 'application/json'},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
  }

  Future<List<PublicCampaign>> campaigns(String domain) async {
    final body = await _get('/api/public/websites/${Uri.encodeComponent(domain)}/projects');
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => PublicCampaign.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.title.isNotEmpty)
        .toList();
  }

  /// Detail satu program (RAB, milestone, kabar terbaru) untuk pemuatan ulang.
  Future<PublicCampaign?> campaignDetail(String domain, String id) async {
    final body = await _get(
      '/api/public/websites/${Uri.encodeComponent(domain)}/projects/${Uri.encodeComponent(id)}',
    );
    final item = body['item'];
    if (item is! Map) return null;
    final campaign = PublicCampaign.fromJson(Map<String, dynamic>.from(item));
    return campaign.title.isEmpty ? null : campaign;
  }

  /// Status live komunitas: apakah server Odoo aktif dan salinan kabar D1.
  Future<Map<String, dynamic>> communityStatus() => _get('/api/community/status');

  /// Token akses LiveKit untuk ruang komunitas (diterbitkan server).
  Future<Map<String, dynamic>> submitDonationIntent(String domain, Map<String, dynamic> data) async {
    final response = await _http.post(
      Uri.parse('/api/public/websites/${Uri.encodeComponent(domain)}/donation-intents'),
      headers: const {'content-type': 'application/json', 'accept': 'application/json'},
      body: jsonEncode({'data': data}),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}: ${response.body}');
    }
    final decoded = jsonDecode(response.body);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> livekitToken({String room = 'canapena-community'}) async {
    final uri = Uri.parse('/api/community/livekit/token').replace(
      queryParameters: {'room': room},
    );
    final response = await _http.get(uri, headers: const {'accept': 'application/json'});
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}: ${response.body}');
    }
    final decoded = jsonDecode(response.body);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
  }

  Future<List<PublicArticle>> articles(String domain) async {
    final body = await _get('/api/public/websites/${Uri.encodeComponent(domain)}/articles');
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => PublicArticle.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.title.isNotEmpty)
        .toList();
  }

  Future<List<PublicGalleryItem>> gallery(String domain) async {
    final body = await _get('/api/public/websites/${Uri.encodeComponent(domain)}/gallery');
    final raw = body['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => PublicGalleryItem.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.title.isNotEmpty || item.imageUrl.isNotEmpty)
        .toList();
  }

  void close() => _http.close();
}
