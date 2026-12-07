import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:http/http.dart' as http;

import '../api/local_api.dart';

class SarangDonationsScreen extends StatefulWidget {
  const SarangDonationsScreen({super.key});

  @override
  State<SarangDonationsScreen> createState() => _SarangDonationsScreenState();
}

class _SarangDonationsScreenState extends State<SarangDonationsScreen> {
  final LocalApi _api = LocalApi();

  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];
  List<Map<String, dynamic>> _summary = const [];
  String _state = 'submitted';

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; });
    try {
      await _api.sync();
      final response = await http.get(Uri.parse('${_api.baseUrl}/api/records/donasi'));
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) throw Exception(body is Map ? (body['detail'] ?? body['title'] ?? response.body) : response.body);
      final list = body is Map ? (body['items'] ?? []) : (body is List ? body : []);
      final items = (list as List).whereType<Map>().map((e) {
        final m = Map<String, dynamic>.from(e);
        final d = m['data'];
        if (d is Map) {
          final merged = Map<String, dynamic>.from(d);
          merged['id'] = merged['id'] ?? m['id'] ?? m['odoo_id'];
          merged['odoo_id'] = merged['odoo_id'] ?? m['odoo_id'];
          return merged;
        }
        return m;
      }).where((e) => _state == 'all' || '${e['state']}' == _state).toList();
      setState(() { _items = items; });
      try {
        final summary = await _api.sarangDonationSummary();
        if (mounted) setState(() { _summary = summary; });
      } catch (_) {}
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _act(Future<Map<String, dynamic>> Function() action) async {
    setState(() { _busy = true; _error = null; });
    try {
      await action();
      await _load();
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  String _money(dynamic value) {
    final n = (value is num) ? value : num.tryParse('$value') ?? 0;
    return 'Rp ${n.toStringAsFixed(0)}';
  }

  Future<void> _reconcile() async {
    setState(() { _busy = true; _error = null; });
    try {
      final result = await _api.sarangDonationReconcile();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Rekonsiliasi selesai: ${result['updated'] ?? 0} proyek, ${result['verified_move_count'] ?? 0} jurnal posted diverifikasi.'),
        ));
      }
    } catch (e) {
      setState(() { _error = '$e'; });
    } finally {
      setState(() { _busy = false; });
    }
  }

  Future<void> _createManual() async {
    final donorCtrl = TextEditingController();
    final projectCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Donasi manual'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: donorCtrl, decoration: const InputDecoration(labelText: 'Nama donatur')),
            TextField(controller: projectCtrl, decoration: const InputDecoration(labelText: 'Project ID (Odoo)'), keyboardType: TextInputType.number),
            TextField(controller: amountCtrl, decoration: const InputDecoration(labelText: 'Nominal'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final projectId = int.tryParse(projectCtrl.text.trim());
    final amount = double.tryParse(amountCtrl.text.trim());
    if (projectId == null || amount == null || amount <= 0) {
      setState(() { _error = 'Project ID dan nominal wajib valid.'; });
      return;
    }
    await _act(() => _api.createSarangDonation(
      donorName: donorCtrl.text.trim().isEmpty ? 'Donatur' : donorCtrl.text.trim(),
      allocations: [{'project_id': projectId, 'amount': amount}],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              const Icon(Icons.volunteer_activism_outlined),
              const SizedBox(width: 8),
              Expanded(child: Text('Donasi Koloni (Odoo)', style: Theme.of(context).textTheme.titleMedium)),
              IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
              IconButton(onPressed: _busy ? null : _createManual, icon: const Icon(Icons.add)),
              IconButton(onPressed: _busy ? null : _reconcile, icon: const Icon(Icons.sync)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButtonFormField<String>(
            initialValue: _state,
            decoration: const InputDecoration(labelText: 'Status'),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Semua')),
              DropdownMenuItem(value: 'submitted', child: Text('Menunggu verifikasi')),
              DropdownMenuItem(value: 'verified', child: Text('Terverifikasi')),
              DropdownMenuItem(value: 'posted', child: Text('Posted')),
              DropdownMenuItem(value: 'rejected', child: Text('Ditolak')),
              DropdownMenuItem(value: 'reversed', child: Text('Dibalik')),
            ],
            onChanged: (v) { if (v != null) { setState(() => _state = v); _load(); } },
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
        if (_summary.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              spacing: 8,
              children: _summary.map((s) => Chip(label: Text('${s['project_name'] ?? s['project_id']}: ${_money(s['total'])}'))).toList(),
            ),
          ),
        Expanded(
          child: _busy && _items.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: _items.length,
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    final id = '${item['id']}';
                    final state = '${item['state'] ?? ''}';
                    final allocations = (item['allocations'] as List?) ?? const [];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${item['name'] ?? 'Donasi'}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('${item['donor_name'] ?? ''} · ${_money(item['amount'])}'),
                            Text('Status: $state · Bukti: ${item['proof_count'] ?? 0}'),
                            if (allocations.isNotEmpty)
                              Text('Alokasi: ${allocations.map((a) => '${a['project']} (${_money(a['amount'])})').join(', ')}'),
                            if (item['move_name'] != null) Text('Jurnal: ${item['move_name']}'),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                if (state == 'submitted')
                                  ElevatedButton(
                                    onPressed: _busy ? null : () => _act(() => _api.verifySarangDonation(id)),
                                    child: const Text('Verifikasi'),
                                  ),
                                if (state == 'submitted')
                                  OutlinedButton(
                                    onPressed: _busy ? null : () => _act(() => _api.rejectSarangDonation(id, reason: 'Ditolak via app')),
                                    child: const Text('Tolak'),
                                  ),
                                if (state == 'verified')
                                  ElevatedButton(
                                    onPressed: _busy ? null : () => _act(() => _api.postSarangDonation(id)),
                                    child: const Text('Posting Jurnal'),
                                  ),
                                if (state == 'posted')
                                  OutlinedButton(
                                    onPressed: _busy ? null : () => _act(() => _api.reverseSarangDonation(id, reason: 'Dibalik via app')),
                                    child: const Text('Balik'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}