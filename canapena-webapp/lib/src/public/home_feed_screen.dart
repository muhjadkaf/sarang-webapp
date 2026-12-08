import 'package:flutter/material.dart';

import '../api/public_content_api.dart';
import '../screens/canapena_profile_screen.dart';
import 'campaign.dart';
import 'kitabisa_style.dart';
import 'public_footer.dart';

/// Beranda publik bergaya platform donasi: hero, program, cara berdonasi.
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({
    super.key,
    required this.showHero,
    required this.onSelectTab,
    required this.onOpenCampaign,
    this.onDonate,
  });

  final bool showHero;
  final void Function(int index) onSelectTab;
  final void Function(CampaignView campaign) onOpenCampaign;
  final VoidCallback? onDonate;

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  final PublicContentApi _api = PublicContentApi();
  final TextEditingController _search = TextEditingController();

  List<CampaignView> _live = const [];
  bool _loading = true;
  String _category = 'Semua';

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
    _load();
  }

  void _onSearchChanged() => setState(() {});

  @override
  void dispose() {
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final host = Uri.base.host;
      final domain = host.contains('.') ? host : 'canapena';
      final campaigns = await _api.campaigns(domain);
      if (!mounted) return;
      setState(() {
        _live = campaigns.map(CampaignView.fromPublic).toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<CampaignView> get _all => [..._live, ...curatedCampaigns];

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final categories = <String>{
      'Semua',
      for (final campaign in _all) campaign.category,
    }.toList();
    final filtered = _all.where((campaign) {
      if (_category != 'Semua' && campaign.category != _category) return false;
      if (query.isEmpty) return true;
      return campaign.title.toLowerCase().contains(query) ||
          campaign.description.toLowerCase().contains(query);
    }).toList();
    final totalRaised = _live.fold<double>(0, (total, campaign) => total + campaign.raised);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.showHero) ...[
                    _Hero(
                      onDonate: widget.onDonate ?? (() => widget.onSelectTab(2)),
                      onBrowse: () => widget.onSelectTab(1),
                    ),
                    const SizedBox(height: 20),
                    _StatsRow(
                      programs: _all.length,
                      raised: totalRaised,
                      live: _live.length,
                    ),
                    const SizedBox(height: 28),
                  ] else ...[
                    const Text(
                      'Program & Kampanye',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kInk),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Pilih program yang ingin Anda dukung. Setiap donasi dicatat dan disalurkan oleh pengurus yayasan.',
                      style: TextStyle(fontSize: 13, color: kMuted, height: 1.5),
                    ),
                    const SizedBox(height: 20),
                  ],
                  TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Cari program, misalnya “mengaji” atau “sembako”',
                      prefixIcon: const Icon(Icons.search, color: kMuted),
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              onPressed: _search.clear,
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final category in categories)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(category),
                              selected: _category == category,
                              selectedColor: kBlue,
                              labelStyle: TextStyle(
                                color: _category == category ? Colors.white : kInk,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                              onSelected: (_) => setState(() => _category = category),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Pilih program kebaikan',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kInk),
                        ),
                      ),
                      if (_loading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: kBlue),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _live.isEmpty
                        ? 'Program unggulan yayasan. Program dari lapangan akan tampil setelah dipublikasikan pengurus.'
                        : '${_live.length} program dari lapangan dan program unggulan yayasan.',
                    style: const TextStyle(fontSize: 12, color: kMuted),
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          'Belum ada program yang cocok. Coba kata kunci lain.',
                          style: TextStyle(color: kMuted),
                        ),
                      ),
                    )
                  else
                    CampaignGrid(campaigns: filtered, onOpen: widget.onOpenCampaign),
                  const SizedBox(height: 40),
                  const _HowToSection(),
                  const SizedBox(height: 32),
                  _TransparencySection(onSelectTab: widget.onSelectTab),
                  const SizedBox(height: 32),
                  _AboutSection(),
                ],
              ),
            ),
          ),
        ),
        PublicFooter(onSelectTab: widget.onSelectTab, onDonate: widget.onDonate),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onDonate, required this.onBrowse});

  final VoidCallback onDonate;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kBlue, kBlueDark],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            right: 90,
            bottom: -70,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Yayasan Canapena · Cirebon',
                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Bersama, kita ringankan\nbeban sesama',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Dukung pendidikan, kesehatan, dan kebutuhan warga prasejahtera. '
                'Donasi Anda dikelola langsung oleh Yayasan Canapena.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.86),
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton(
                    onPressed: onDonate,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: kBlue,
                    ),
                    child: const Text('Donasi Sekarang'),
                  ),
                  OutlinedButton(
                    onPressed: onBrowse,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.65)),
                    ),
                    child: const Text('Lihat Program'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.programs, required this.raised, required this.live});

  final int programs;
  final double raised;
  final int live;

  @override
  Widget build(BuildContext context) {
    final items = [
      (icon: Icons.campaign_outlined, value: '$programs', label: 'Program aktif'),
      (icon: Icons.savings_outlined, value: raised > 0 ? rupiahShort(raised) : 'Terbuka', label: 'Donasi terkumpul'),
      (icon: Icons.verified_user_outlined, value: '$live', label: 'Program lapangan'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 720 ? 3 : 1;
        const spacing = 12.0;
        final itemWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: itemWidth,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: kBlue.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(item.icon, color: kBlue, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.value,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: kInk,
                              ),
                            ),
                            Text(item.label, style: const TextStyle(fontSize: 11.5, color: kMuted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HowToSection extends StatelessWidget {
  const _HowToSection();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (icon: Icons.search, title: 'Pilih program', text: 'Temukan program yang paling dekat dengan kepedulian Anda.'),
      (icon: Icons.account_balance_wallet_outlined, title: 'Salurkan donasi', text: 'Transfer ke rekening resmi yayasan atau pindai QRIS.'),
      (icon: Icons.fact_check_outlined, title: 'Konfirmasi & pantau', text: 'Kirim bukti transfer lewat WhatsApp, lalu pantau penyalurannya.'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Cara berdonasi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
        const SizedBox(height: 4),
        const Text('Tiga langkah mudah, tanpa biaya tambahan.', style: TextStyle(fontSize: 12.5, color: kMuted)),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 780 ? 3 : 1;
            const spacing = 12.0;
            final itemWidth = (width - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (var i = 0; i < steps.length; i++)
                  SizedBox(
                    width: itemWidth,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: kBlue,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(steps[i].icon, color: Colors.white, size: 18),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Langkah ${i + 1}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: kMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              steps[i].title,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: kInk),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              steps[i].text,
                              style: const TextStyle(fontSize: 12.5, color: kMuted, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TransparencySection extends StatelessWidget {
  const _TransparencySection({required this.onSelectTab});

  final void Function(int index) onSelectTab;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 24,
          runSpacing: 18,
          children: [
            SizedBox(
              width: 420,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Transparansi & amanah',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Setiap donasi dicatat oleh pengurus dan dilaporkan melalui kanal resmi yayasan. '
                    'Rekening resmi hanya atas nama YASCANAPENA.',
                    style: TextStyle(fontSize: 12.5, color: kMuted, height: 1.6),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.tonalIcon(
                    onPressed: () => onSelectTab(3),
                    icon: const Icon(Icons.login, size: 18),
                    label: const Text('Masuk sebagai anggota'),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 420,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  _TrustLine(icon: Icons.account_balance_outlined, text: 'Rekening BJB 0151.8092.94100 a.n. YASCANAPENA'),
                  _TrustLine(icon: Icons.qr_code_2, text: 'QRIS resmi: YAYASAN CANAPENA (NMID ID1026497570667)'),
                  _TrustLine(icon: Icons.badge_outlined, text: 'Badan hukum AHU-0008920.AH.01.04.TAHUN 2025'),
                  _TrustLine(icon: Icons.support_agent, text: 'Konfirmasi donasi via WhatsApp pengurus yayasan'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustLine extends StatelessWidget {
  const _TrustLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: kBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 12.5, color: kInk, height: 1.5)),
          ),
        ],
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 680;
            final text = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tentang Yayasan Canapena',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Yayasan Sosial Caruban Nagari Pawenang Asih (YASCANAPENA) berkedudukan di Kota Cirebon. '
                  'Program utama kami adalah Gerakan Maghrib Mengaji, santunan anak yatim dan dhuafa, '
                  'serta pendampingan ekonomi keluarga prasejahtera.',
                  style: TextStyle(fontSize: 12.5, color: kMuted, height: 1.7),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const CanapenaProfileScreen()),
                  ),
                  icon: const Icon(Icons.info_outline, size: 18),
                  label: const Text('Profil lengkap yayasan'),
                ),
              ],
            );
            final badge = Container(
              width: 150,
              height: 110,
              decoration: BoxDecoration(
                color: kBlue.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.hive_rounded, color: kBlue, size: 34),
                  SizedBox(height: 6),
                  Text(
                    'Sejak 2025',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: kBlue),
                  ),
                ],
              ),
            );
            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [text, const SizedBox(height: 16), badge],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: text),
                const SizedBox(width: 24),
                badge,
              ],
            );
          },
        ),
      ),
    );
  }
}
