import 'dart:html' as html;

import 'package:flutter/material.dart';

import '../api/local_api.dart';
import '../api/models.dart';
import '../app.dart';
import '../format.dart';

/// Layar Sedekah & Donasi Canapena — info bank + catatan donasi live dari worker.
class CanapenaDonationScreen extends StatefulWidget {
  const CanapenaDonationScreen({super.key});

  @override
  State<CanapenaDonationScreen> createState() => _CanapenaDonationScreenState();
}

class _CanapenaDonationScreenState extends State<CanapenaDonationScreen> {
  static const _bankNumber = '0151809294100';
  static const _bankDisplay = '0151.8092.94100';

  LocalApi? _apiRef;
  LocalApi get _api => _apiRef ??= AppScope.of(context).api;
  bool _started = false;

  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];
  List<Map<String, dynamic>> _summary = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apiRef = AppScope.of(context).api;
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _api.sync();
      final items = await _api.sarangDonations();
      if (!mounted) return;
      setState(() {
        _items = items;
      });
      try {
        final summary = await _api.sarangDonationSummary();
        if (mounted) setState(() => _summary = summary);
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _money(dynamic value) {
    final n = (value is num) ? value : num.tryParse('$value') ?? 0;
    return 'Rp ${n.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\\d)(?=(\\d{3})+$)'), (m) => '${m[1]}.')}';
  }

  void _open(String url) => html.window.open(url, '_blank');

  void _copy(BuildContext context, String value) {
    html.window.navigator.clipboard?.writeText(value);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Disalin: $value')));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Sedekah & Santunan',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Mari berbagi keberkahan. Data donasi live dari Odoo.',
              style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          // Bank card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(6)),
                        child: Text('BJB', style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 8),
                      Chip(label: const Text('Rekening Resmi'), visualDensity: VisualDensity.compact),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Nomor Rekening', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                  Text(_bankDisplay, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () => _copy(context, _bankNumber),
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Salin nomor rekening'),
                  ),
                  const SizedBox(height: 4),
                  Text('a.n. YASCANAPENA', style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // QRIS
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: scheme.tertiary, borderRadius: BorderRadius.circular(6)),
                        child: Text('QRIS', style: TextStyle(color: scheme.onTertiary, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 8),
                      Chip(label: const Text('Scan & Bayar'), visualDensity: VisualDensity.compact),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('YAYASAN CANAPENA', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('NMID: ID1026497570667 · A01', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _open('https://canapena-9d1d9m.freebuff.site/assets/qris.jpg'),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Buka ukuran penuh'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_summary.isNotEmpty) ...[
            Text('Ringkasan Donasi per Proyek',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _summary
                  .map((s) => Chip(label: Text('${s['project_name'] ?? s['project_id']}: ${_money(s['total'])}')))
                  .toList(),
            ),
            const SizedBox(height: 12),
          ],
          Text('Catatan Donasi',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_busy && _items.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
          else if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: Text('Belum ada catatan donasi. Sinkronkan Odoo dulu.')),
            )
          else
            for (final item in _items)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${item['name'] ?? 'Donasi'}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('${item['donor_name'] ?? ''} · ${_money(item['amount'])}'),
                      Text('Status: ${item['state'] ?? '-'} · Bukti: ${item['proof_count'] ?? 0}'),
                      if (item['move_name'] != null) Text('Jurnal: ${item['move_name']}'),
                    ],
                  ),
                ),
              ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: scheme.error)),
            ),
          const SizedBox(height: 12),
          Text('Konfirmasi Donasi (WhatsApp)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _WaButton(name: 'Dewi', phone: '0878.8637.7779', url: 'https://wa.me/6287886377779'),
              _WaButton(name: 'Putra', phone: '0897.7777.881', url: 'https://wa.me/628977777881'),
              _WaButton(name: 'Alternatif', phone: '0877.3110.897', url: 'https://wa.me/628773110897'),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaButton extends StatelessWidget {
  const _WaButton({required this.name, required this.phone, required this.url});
  final String name;
  final String phone;
  final String url;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () => html.window.open(url, '_blank'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(phone, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}