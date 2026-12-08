import 'package:flutter/material.dart';

import '../api/public_content_api.dart';
import 'kitabisa_style.dart';

/// Satu program/kampanye yang ditampilkan di feed publik.
class CampaignView {
  const CampaignView({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.imageUrl = '',
    this.raised = 0,
    this.target = 0,
    this.publishedAt = '',
    this.isLive = false,
    this.rab = const [],
    this.milestones = const [],
    this.missions = const [],
    this.updates = const [],
    this.startDate = '',
    this.endDate = '',
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String imageUrl;
  final double raised;
  final double target;
  final String publishedAt;
  final bool isLive;
  final List<PublicRabLine> rab;
  final List<PublicMilestone> milestones;
  final List<PublicMission> missions;
  final List<PublicUpdate> updates;
  final String startDate;
  final String endDate;

  double get progress => target > 0 ? (raised / target).clamp(0.0, 1.0) : 0.0;
  int get percent => (progress * 100).round();

  double get rabTotal => rab.fold<double>(0, (total, line) => total + line.amount);

  int get milestoneProgress {
    if (milestones.isEmpty) return 0;
    final total = milestones.fold<int>(0, (sum, milestone) => sum + milestone.progress);
    return (total / milestones.length).round();
  }

  bool get hasTransparency => rab.isNotEmpty || milestones.isNotEmpty || updates.isNotEmpty;

  factory CampaignView.fromPublic(PublicCampaign campaign) => CampaignView(
        id: campaign.id,
        title: campaign.title,
        description: campaign.description,
        category: campaign.category.isEmpty ? 'Sosial' : campaign.category,
        imageUrl: campaign.imageUrl,
        raised: campaign.raised,
        target: campaign.target,
        publishedAt: campaign.publishedAt,
        isLive: true,
        rab: campaign.rab,
        milestones: campaign.milestones,
        missions: campaign.missions,
        updates: campaign.updates,
        startDate: campaign.startDate,
        endDate: campaign.endDate,
      );
}

/// Program unggulan yayasan — selalu tampil agar pengunjung selalu punya
/// pilihan program meski data lapangan belum dipublikasikan.
const List<CampaignView> curatedCampaigns = [
  CampaignView(
    id: 'kurasi-maghrib-mengaji',
    title: 'Gerakan Maghrib Mengaji',
    description: 'Mendampingi anak-anak Kota Cirebon belajar mengaji selepas Maghrib bersama guru ngaji relawan.',
    category: 'Keagamaan',
  ),
  CampaignView(
    id: 'kurasi-santunan-yatim',
    title: 'Santunan Anak Yatim & Dhuafa',
    description: 'Paket kebutuhan harian dan bantuan pendidikan untuk anak yatim serta keluarga dhuafa binaan yayasan.',
    category: 'Sosial',
  ),
  CampaignView(
    id: 'kurasi-jumat-berkah',
    title: 'Jumat Berkah Canapena',
    description: 'Berbagi makan siang dan sembako setiap Jumat untuk warga prasejahtera di sekitar Cirebon.',
    category: 'Keagamaan',
  ),
  CampaignView(
    id: 'kurasi-sembako',
    title: 'Paket Sembako Keluarga Prasejahtera',
    description: 'Satu paket sembako bulanan berisi beras, minyak, telur, dan kebutuhan pokok lainnya.',
    category: 'Sosial',
  ),
  CampaignView(
    id: 'kurasi-beasiswa',
    title: 'Beasiswa Semut Cerdas',
    description: 'Dukungan biaya sekolah dan perlengkapan belajar untuk anak-anak berprestasi dari keluarga tidak mampu.',
    category: 'Pendidikan',
  ),
  CampaignView(
    id: 'kurasi-kesehatan',
    title: 'Layanan Kesehatan Gratis',
    description: 'Pemeriksaan kesehatan dan obat-obatan gratis untuk lansia dan warga kurang mampu.',
    category: 'Kesehatan',
  ),
];

/// Sampul kampanye: foto dari data lapangan, atau gradasi warna bila kosong.
class CampaignCover extends StatelessWidget {
  const CampaignCover({super.key, required this.campaign, this.height = 160});

  final CampaignView campaign;
  final double height;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: switch (campaign.category) {
            'Kesehatan' => const [Color(0xFF12855F), Color(0xFF1FA37B)],
            'Pendidikan' => const [Color(0xFF0B65C2), Color(0xFF3E90EA)],
            'Keagamaan' => const [Color(0xFF0A4A8A), Color(0xFF1B7FC9)],
            _ => const [Color(0xFF0B65C2), Color(0xFF0A8FA6)],
          },
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -24,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.09),
              ),
            ),
          ),
          Positioned(
            left: -18,
            bottom: -36,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Center(
            child: Icon(
              Icons.hive_rounded,
              size: height * 0.3,
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
        ],
      ),
    );

    return SizedBox(
      height: height,
      width: double.infinity,
      child: campaign.imageUrl.isEmpty
          ? placeholder
          : Image.network(
              campaign.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return placeholder;
              },
            ),
    );
  }
}

class CampaignCard extends StatelessWidget {
  const CampaignCard({super.key, required this.campaign, required this.onTap});

  final CampaignView campaign;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            CampaignCover(campaign: campaign, height: 158),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      CampaignTag(label: campaign.category, filled: true),
                      if (campaign.hasTransparency) const CampaignTag(label: 'RAB & Milestone'),
                      if (!campaign.isLive) const CampaignTag(label: 'Program Unggulan'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    campaign.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      height: 1.25,
                      color: kInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    campaign.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: kMuted, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  if (campaign.target > 0) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: campaign.progress,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFE9EFF7),
                        valueColor: const AlwaysStoppedAnimation<Color>(kBlue),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Terkumpul ${rupiah(campaign.raised)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: kBlue,
                            ),
                          ),
                        ),
                        Text(
                          'Target ${rupiah(campaign.target)}',
                          style: const TextStyle(fontSize: 11, color: kMuted),
                        ),
                      ],
                    ),
                  ] else
                    const Row(
                      children: [
                        Icon(Icons.volunteer_activism_outlined, size: 16, color: kBlue),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Salurkan donasi terbaik Anda',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: kBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CampaignTag extends StatelessWidget {
  const CampaignTag({super.key, required this.label, this.filled = false});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? kBlue.withValues(alpha: 0.09) : const Color(0xFFF2F4F8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: filled ? kBlue : kMuted,
        ),
      ),
    );
  }
}

/// Grid responsif kartu kampanye.
class CampaignGrid extends StatelessWidget {
  const CampaignGrid({super.key, required this.campaigns, required this.onOpen});

  final List<CampaignView> campaigns;
  final void Function(CampaignView campaign) onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 960 ? 3 : (width >= 620 ? 2 : 1);
        const spacing = 16.0;
        final itemWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final campaign in campaigns)
              SizedBox(
                width: itemWidth,
                child: CampaignCard(campaign: campaign, onTap: () => onOpen(campaign)),
              ),
          ],
        );
      },
    );
  }
}
