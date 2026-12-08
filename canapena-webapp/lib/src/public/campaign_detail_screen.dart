import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/public_content_api.dart';
import '../format.dart';
import '../screens/canapena_donation_screen.dart';
import 'campaign.dart';
import 'donation_intent_form.dart';
import 'kitabisa_style.dart';
import 'live_updates.dart';

/// Halaman detail program: ringkasan donasi, RAB, milestone, dan kabar
/// terbaru. Perubahan pengurus dikirim lewat WebSocket (Odoo LiveHub); bila
/// server mati, data tetap tampil dari salinan D1 tanpa polling.
class CampaignDetailScreen extends StatefulWidget {
  const CampaignDetailScreen({super.key, required this.campaign});

  final CampaignView campaign;

  @override
  State<CampaignDetailScreen> createState() => _CampaignDetailScreenState();
}

class _CampaignDetailScreenState extends State<CampaignDetailScreen> {
  final PublicContentApi _api = PublicContentApi();
  late CampaignView _campaign = widget.campaign;
  LiveUpdates? _live;
  LiveState _liveState = LiveState.connecting;
  DateTime? _lastSync;
  bool _refreshing = false;

  bool get _canTrack => widget.campaign.isLive && widget.campaign.id.isNotEmpty;

  String get _liveLabel => switch (_liveState) {
        LiveState.live => 'LIVE',
        LiveState.connecting => 'menyambung',
        LiveState.offline => 'D1',
      };

  @override
  void initState() {
    super.initState();
    if (_canTrack) {
      _refresh(silent: true);
      _live = LiveUpdates(
        channel: 'project:${widget.campaign.id}',
        onEvent: _onLiveEvent,
        onState: _onLiveState,
      )..connect();
    }
  }

  @override
  void dispose() {
    _live?.close();
    _api.close();
    super.dispose();
  }

  void _onLiveEvent(Map<String, dynamic> event) {
    if (event['type'] != 'project') return;
    final item = event['item'];
    if (item is! Map) return;
    final parsed = PublicCampaign.fromJson(Map<String, dynamic>.from(item));
    if (parsed.title.isEmpty) return;
    setState(() {
      _campaign = CampaignView.fromPublic(parsed);
      _lastSync = DateTime.now();
    });
  }

  void _onLiveState(LiveState state) {
    if (!mounted) return;
    final recovered = _liveState == LiveState.offline && state == LiveState.live;
    setState(() => _liveState = state);
    // Sekali sinkron ketika sambungan pulih; bukan polling berkala.
    if (recovered) _refresh(silent: true);
  }

  Future<void> _refresh({bool silent = false}) async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final host = Uri.base.host;
      final domain = host.contains('.') ? host : 'canapena';
      final detail = await _api.campaignDetail(domain, widget.campaign.id);
      if (!mounted || detail == null) return;
      setState(() {
        _campaign = CampaignView.fromPublic(detail);
        _lastSync = DateTime.now();
      });
    } catch (_) {
      // Jaringan lambat: tampilkan data terakhir tanpa mengganggu donatur.
    } finally {
      _refreshing = false;
    }
  }

  void _copy(BuildContext context, String value, String message) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final campaign = _campaign;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Program'),
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          IconButton(
            tooltip: 'Salin tautan program',
            onPressed: () => _copy(
              context,
              'https://${Uri.base.host}/?program=${Uri.encodeComponent(campaign.id)}',
              'Tautan program disalin.',
            ),
            icon: const Icon(Icons.share_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: CampaignCover(campaign: campaign, height: 320),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    children: [
                      CampaignTag(label: campaign.category, filled: true),
                      if (campaign.hasTransparency) const CampaignTag(label: 'RAB & Milestone'),
                      if (!campaign.isLive) const CampaignTag(label: 'Program Unggulan Yayasan'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    campaign.title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: kInk,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    campaign.description.isEmpty
                        ? 'Program kebaikan Yayasan Canapena untuk warga Cirebon.'
                        : campaign.description,
                    style: const TextStyle(fontSize: 14, color: kMuted, height: 1.7),
                  ),
                  if (campaign.startDate.isNotEmpty || campaign.endDate.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.event_outlined, size: 16, color: kMuted),
                        const SizedBox(width: 6),
                        Text(
                          'Pelaksanaan ${_dateLabel(campaign.startDate)} – ${_dateLabel(campaign.endDate)}',
                          style: const TextStyle(fontSize: 12, color: kMuted),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (campaign.target > 0)
                    _FundingCard(campaign: campaign)
                  else
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Icon(Icons.volunteer_activism_outlined, color: kBlue),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Program ini menerima donasi terbuka. Setiap bantuan akan disalurkan oleh pengurus yayasan.',
                                style: TextStyle(fontSize: 12.5, color: kInk, height: 1.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (campaign.isLive || campaign.hasTransparency) ...[
                    const SizedBox(height: 24),
                    _RabSection(campaign: campaign),
                    const SizedBox(height: 20),
                    _MilestoneSection(campaign: campaign),
                    const SizedBox(height: 20),
                    _UpdatesSection(
                      campaign: campaign,
                      lastSync: _lastSync,
                      refreshing: _refreshing,
                      liveLabel: _liveLabel,
                      onRefresh: () => _refresh(),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Text(
                    'Salurkan donasi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk),
                  ),
                  const SizedBox(height: 10),
                  DonationIntentForm(campaign: campaign),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: kBlue,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'BJB',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Rekening resmi yayasan',
                                style: TextStyle(fontSize: 12, color: kMuted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '0151.8092.94100',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: kInk,
                            ),
                          ),
                          const Text(
                            'a.n. YASCANAPENA',
                            style: TextStyle(fontSize: 12.5, color: kMuted),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => _copy(
                              context,
                              '0151809294100',
                              'Nomor rekening disalin.',
                            ),
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('Salin nomor rekening'),
                          ),
                          const Divider(height: 28),
                          const Text(
                            'QRIS YAYASAN CANAPENA',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: kInk),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'NMID: ID1026497570667 · A01',
                            style: TextStyle(fontSize: 12, color: kMuted),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const CanapenaDonationScreen()),
                            ),
                            icon: const Icon(Icons.qr_code_2, size: 16),
                            label: const Text('Lihat QRIS & konfirmasi'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Konfirmasi donasi',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Setelah transfer, kirim bukti ke WhatsApp pengurus: Dewi 0878.8637.7779, '
                            'Putra 0897.7777.881, atau alternatif 0877.3110.897.',
                            style: TextStyle(fontSize: 12.5, color: kMuted, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: kBorder)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          campaign.target > 0 ? rupiah(campaign.raised) : 'Donasi terbuka',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: kInk,
                          ),
                        ),
                        const Text(
                          'Donasi disalurkan oleh pengurus yayasan',
                          style: TextStyle(fontSize: 10.5, color: kMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const CanapenaDonationScreen()),
                    ),
                    child: const Text('Donasi Sekarang'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FundingCard extends StatelessWidget {
  const _FundingCard({required this.campaign});

  final CampaignView campaign;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Donasi terkumpul',
                        style: TextStyle(fontSize: 11.5, color: kMuted),
                      ),
                      Text(
                        rupiah(campaign.raised),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: kBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${campaign.percent}%',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: kInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: campaign.progress,
                minHeight: 10,
                backgroundColor: const Color(0xFFE9EFF7),
                valueColor: const AlwaysStoppedAnimation<Color>(kBlue),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Target ${rupiah(campaign.target)}',
              style: const TextStyle(fontSize: 12, color: kMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// RAB transparan: setiap mata anggaran, porsinya, dan totalnya.
class _RabSection extends StatelessWidget {
  const _RabSection({required this.campaign});

  final CampaignView campaign;

  @override
  Widget build(BuildContext context) {
    final lines = campaign.rab.where((line) => line.name.isNotEmpty).toList();
    final total = campaign.rabTotal > 0 ? campaign.rabTotal : campaign.target;
    return _SectionCard(
      icon: Icons.receipt_long_outlined,
      title: 'Rencana Anggaran Biaya (RAB)',
      subtitle: 'Rincian penggunaan dana yang direncanakan pengurus.',
      trailing: lines.isEmpty
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: kGreen.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Terbuka',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: kGreen),
              ),
            ),
      child: lines.isEmpty
          ? const _TransparencyEmpty(
              message: 'Pengurus belum mengunggah RAB untuk program ini. '
                  'Rincian anggaran akan tampil di sini setelah dipublikasikan.',
            )
          : Column(
              children: [
                for (final line in lines) ...[
                  _RabRow(line: line, total: total),
                  if (line != lines.last) const Divider(height: 20),
                ],
                const Divider(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Total RAB',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kInk),
                      ),
                    ),
                    Text(
                      rupiah(campaign.rabTotal),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kBlue),
                    ),
                  ],
                ),
                if (campaign.target > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Target donasi',
                          style: TextStyle(fontSize: 12, color: kMuted),
                        ),
                      ),
                      Text(
                        rupiah(campaign.target),
                        style: const TextStyle(fontSize: 12, color: kMuted),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

class _RabRow extends StatelessWidget {
  const _RabRow({required this.line, required this.total});

  final PublicRabLine line;
  final double total;

  @override
  Widget build(BuildContext context) {
    final share = total > 0 ? (line.amount / total).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: kInk,
                      height: 1.35,
                    ),
                  ),
                  if (line.category.isNotEmpty || line.note.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (line.category.isNotEmpty) line.category,
                        if (line.note.isNotEmpty) line.note,
                      ].join(' · '),
                      style: const TextStyle(fontSize: 11, color: kMuted, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              rupiah(line.amount),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: share,
            minHeight: 5,
            backgroundColor: const Color(0xFFEDF2F8),
            valueColor: const AlwaysStoppedAnimation<Color>(kBlue),
          ),
        ),
      ],
    );
  }
}

/// Papan milestone: Rencana, Berjalan, Selesai — plus rincian misi.
class _MilestoneSection extends StatelessWidget {
  const _MilestoneSection({required this.campaign});

  final CampaignView campaign;

  static const _columns = <({String key, String label, Color color})>[
    (key: 'rencana', label: 'Rencana', color: kMuted),
    (key: 'berjalan', label: 'Berjalan', color: kBlue),
    (key: 'selesai', label: 'Selesai', color: kGreen),
  ];

  @override
  Widget build(BuildContext context) {
    final milestones = campaign.milestones.where((m) => m.name.isNotEmpty).toList();
    final missions = campaign.missions.where((m) => m.name.isNotEmpty).toList();
    return _SectionCard(
      icon: Icons.view_kanban_outlined,
      title: 'Rencana & Milestone',
      subtitle: milestones.isEmpty
          ? 'Tahapan program dan tenggatnya.'
          : '${campaign.milestoneProgress}% milestone tercapai dari ${milestones.length} tahap.',
      trailing: milestones.isEmpty
          ? null
          : SizedBox(
              width: 74,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: campaign.milestoneProgress / 100,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFEDF2F8),
                  valueColor: const AlwaysStoppedAnimation<Color>(kGreen),
                ),
              ),
            ),
      child: milestones.isEmpty
          ? const _TransparencyEmpty(
              message: 'Milestone program belum disusun. Pengurus akan menayangkan '
                  'tahapan pekerjaan beserta tenggatnya di sini.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 680;
                    final columns = [
                      for (final column in _columns)
                        _MilestoneColumn(
                          label: column.label,
                          color: column.color,
                          items: milestones
                              .where((m) => (m.isDone ? 'selesai' : m.status) == column.key)
                              .toList(),
                        ),
                    ];
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < columns.length; i++) ...[
                            Expanded(child: columns[i]),
                            if (i != columns.length - 1) const SizedBox(width: 10),
                          ],
                        ],
                      );
                    }
                    return Column(
                      children: [
                        for (final column in columns) ...[
                          column,
                          const SizedBox(height: 10),
                        ],
                      ],
                    );
                  },
                ),
                if (missions.isNotEmpty) ...[
                  const Divider(height: 26),
                  const Text(
                    'Rincian pekerjaan',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kInk),
                  ),
                  const SizedBox(height: 6),
                  for (final mission in missions)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            mission.isDone
                                ? Icons.check_circle
                                : (mission.status == 'berjalan'
                                    ? Icons.timelapse
                                    : Icons.radio_button_unchecked),
                            size: 18,
                            color: mission.isDone
                                ? kGreen
                                : (mission.status == 'berjalan' ? kBlue : kMuted),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mission.name,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    color: mission.isDone ? kMuted : kInk,
                                    decoration: mission.isDone ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                                if (mission.deadline.isNotEmpty || mission.note.isNotEmpty)
                                  Text(
                                    [
                                      if (mission.deadline.isNotEmpty) 'Tenggat ${_dateLabel(mission.deadline)}',
                                      if (mission.note.isNotEmpty) mission.note,
                                    ].join(' · '),
                                    style: const TextStyle(fontSize: 10.5, color: kMuted),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

class _MilestoneColumn extends StatelessWidget {
  const _MilestoneColumn({required this.label, required this.color, required this.items});

  final String label;
  final Color color;
  final List<PublicMilestone> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
                ),
              ),
              Text('${items.length}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text('Belum ada', style: TextStyle(fontSize: 10.5, color: kMuted.withValues(alpha: 0.8))),
            )
          else
            for (final milestone in items)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: kBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      milestone.name,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kInk, height: 1.35),
                    ),
                    if (milestone.deadline.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.schedule, size: 12, color: kMuted),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              _dateLabel(milestone.deadline),
                              style: const TextStyle(fontSize: 10, color: kMuted),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (milestone.note.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        milestone.note,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: kMuted, height: 1.35),
                      ),
                    ],
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: milestone.progress / 100,
                        minHeight: 4,
                        backgroundColor: const Color(0xFFEDF2F8),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${milestone.progress}%',
                      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: color),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Kabar terbaru: progres, kendala, dan rencana berikutnya.
class _UpdatesSection extends StatelessWidget {
  const _UpdatesSection({
    required this.campaign,
    required this.lastSync,
    required this.refreshing,
    required this.liveLabel,
    required this.onRefresh,
  });

  final CampaignView campaign;
  final DateTime? lastSync;
  final bool refreshing;
  final String liveLabel;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final updates = [...campaign.updates];
    updates.sort((a, b) {
      final left = DateTime.tryParse(a.at);
      final right = DateTime.tryParse(b.at);
      if (left == null || right == null) return 0;
      return right.compareTo(left);
    });
    final updated = lastSync == null ? '' : formatRelative(lastSync);
    return _SectionCard(
      icon: Icons.campaign_outlined,
      title: 'Kabar Terbaru Program',
      subtitle: campaign.isLive
          ? 'Progres, kendala, dan rencana — dikirim langsung lewat koneksi live.'
          : 'Laporan berkala pengurus untuk donatur.',
      trailing: IconButton(
        tooltip: 'Muat ulang kabar',
        onPressed: refreshing ? null : onRefresh,
        icon: refreshing
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.refresh, size: 18, color: kBlue),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (campaign.isLive) ...[
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: liveLabel == 'LIVE' ? kGreen : kMuted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  updated.isEmpty ? liveLabel : '$liveLabel · Sinkron $updated',
                  style: const TextStyle(fontSize: 10.5, color: kMuted),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          if (updates.isEmpty)
            const _TransparencyEmpty(
              message: 'Belum ada kabar terbaru. Setelah program berjalan, pengurus '
                  'menayangkan progres, kendala lapangan, dan rencana berikutnya di sini.',
            )
          else
            for (final update in updates)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFBFD),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _kindColor(update.kind).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            update.kindLabel,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: _kindColor(update.kind),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _timeLabel(update.at),
                            style: const TextStyle(fontSize: 10.5, color: kMuted),
                          ),
                        ),
                        if (update.progress > 0)
                          Text(
                            '${update.progress}%',
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: kGreen),
                          ),
                      ],
                    ),
                    if (update.title.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        update.title,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk),
                      ),
                    ],
                    if (update.note.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        update.note,
                        style: const TextStyle(fontSize: 12, color: kInk, height: 1.55),
                      ),
                    ],
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

Color _kindColor(String kind) => switch (kind) {
      'kendala' => const Color(0xFFC62828),
      'rencana' => kBlue,
      'laporan' => const Color(0xFF6A4FA3),
      _ => kGreen,
    };

DateTime? _parseDate(String raw) {
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw) ?? DateTime.tryParse(raw.replaceFirst(' ', 'T'));
}

String _dateLabel(String raw) {
  final parsed = _parseDate(raw);
  if (parsed == null) return raw.isEmpty ? '—' : raw;
  return formatShortDate(parsed);
}

String _timeLabel(String raw) {
  final parsed = _parseDate(raw);
  if (parsed == null) return raw;
  return '${formatShortDate(parsed)} · ${formatRelative(parsed)}';
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: kBlue.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 20, color: kBlue),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(fontSize: 11, color: kMuted, height: 1.4),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _TransparencyEmpty extends StatelessWidget {
  const _TransparencyEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 17, color: kMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 11.5, color: kMuted, height: 1.55),
            ),
          ),
        ],
      ),
    );
  }
}
