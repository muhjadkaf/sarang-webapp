import 'package:flutter/material.dart';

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
  String _state = 'submitted';

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; });
    try {
      final items = await _api.sarangDonations(state: _state == 'all' ? null : _state);
      setState(() { _items = items; });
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