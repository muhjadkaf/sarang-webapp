import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'kitabisa_style.dart';

/// Halaman donasi publik — rekening, QRIS, dan konfirmasi tanpa perlu masuk.
class PublicDonationScreen extends StatelessWidget {
  const PublicDonationScreen({super.key});

  static const _bankNumber = '0151809294100';
  static const _bankDisplay = '0151.8092.94100';

  void _copy(BuildContext context, String value, String message) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sedekah & Donasi',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kInk),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Mari berbagi keberkahan. Pilih cara paling mudah untuk menyalurkan donasi Anda.',
                    style: TextStyle(fontSize: 13, color: kMuted, height: 1.5),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: kBlue,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'BJB',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const CampaignBadgeRing(label: 'Rekening Resmi'),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Nomor Rekening',
                            style: TextStyle(fontSize: 12, color: kMuted),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            _bankDisplay,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: kInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'a.n. YASCANAPENA',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: kInk),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: () => _copy(context, _bankNumber, 'Nomor rekening disalin.'),
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('Salin nomor rekening'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.qr_code_2, color: kGreen),
                              SizedBox(width: 8),
                              Text(
                                'QRIS',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk),
                              ),
                              SizedBox(width: 8),
                              CampaignBadgeRing(label: 'Scan & Bayar'),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'YAYASAN CANAPENA',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: kInk),
                          ),
                          const Text(
                            'NMID: ID1026497570667 · A01',
                            style: TextStyle(fontSize: 12, color: kMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Konfirmasi donasi (WhatsApp)',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Kirim bukti transfer ke salah satu pengurus berikut agar donasi dapat dicatat.',
                            style: TextStyle(fontSize: 12.5, color: kMuted, height: 1.5),
                          ),
                          SizedBox(height: 12),
                          _ContactChip(name: 'Dewi', phone: '0878.8637.7779'),
                          _ContactChip(name: 'Putra', phone: '0897.7777.881'),
                          _ContactChip(name: 'Alternatif', phone: '0877.3110.897'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Catatan penting',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk),
                          ),
                          SizedBox(height: 8),
                          _NoteLine(text: 'Yayasan tidak pernah meminta donasi ke rekening pribadi.'),
                          _NoteLine(text: 'Rekening resmi hanya BJB 0151.8092.94100 a.n. YASCANAPENA.'),
                          _NoteLine(text: 'Konfirmasi selalu lewat nomor pengurus resmi di atas.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CampaignBadgeRing extends StatelessWidget {
  const CampaignBadgeRing({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kMuted),
      ),
    );
  }
}

class _ContactChip extends StatelessWidget {
  const _ContactChip({required this.name, required this.phone});

  final String name;
  final String phone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(Icons.chat_outlined, size: 17, color: kGreen),
          const SizedBox(width: 8),
          Text(
            '$name · $phone',
            style: const TextStyle(fontSize: 12.5, color: kInk, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_outline, size: 16, color: kBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 12.5, color: kMuted, height: 1.5)),
          ),
        ],
      ),
    );
  }
}
