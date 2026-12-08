import 'package:flutter/material.dart';

import 'kitabisa_style.dart';

class PublicFooter extends StatelessWidget {
  const PublicFooter({super.key, required this.onSelectTab, this.onDonate});

  final void Function(int index) onSelectTab;
  final VoidCallback? onDonate;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kBlueDark,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 48,
                runSpacing: 28,
                children: [
                  SizedBox(
                    width: 280,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.hive_rounded, color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Canapena',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Yayasan Sosial Caruban Nagari Pawenang Asih (YASCANAPENA) — '
                          'bergerak untuk pendidikan, kesehatan, dan kesejahteraan warga Cirebon.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _FooterColumn(
                    title: 'Jelajahi',
                    links: [
                      ('Beranda', () => onSelectTab(0)),
                      ('Program & kampanye', () => onSelectTab(1)),
                      ('Cara berdonasi', onDonate ?? () => onSelectTab(2)),
                      ('Komunitas', () => onSelectTab(2)),
                      ('Akun saya', () => onSelectTab(3)),
                    ],
                  ),
                  _FooterColumn(
                    title: 'Kontak',
                    links: const [],
                    extra: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FooterLine(icon: Icons.mail_outline, text: 'canapena47@gmail.com'),
                        _FooterLine(icon: Icons.chat_outlined, text: 'Dewi 0878.8637.7779'),
                        _FooterLine(icon: Icons.place_outlined, text: 'Lemahwungkuk, Kota Cirebon'),
                        _FooterLine(icon: Icons.account_balance_outlined, text: 'BJB 0151.8092.94100'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Divider(color: Colors.white.withValues(alpha: 0.16), height: 1),
              const SizedBox(height: 16),
              Text(
                '© 2026 Yayasan Canapena · #Canapena #JumatBerkah #PeduliDanTerpercaya',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({required this.title, required this.links, this.extra});

  final String title;
  final List<(String, VoidCallback)> links;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          for (final link in links)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                onTap: link.$2,
                child: Text(
                  link.$1,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          if (extra != null) extra!,
        ],
      ),
    );
  }
}

class _FooterLine extends StatelessWidget {
  const _FooterLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: Colors.white.withValues(alpha: 0.65)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
