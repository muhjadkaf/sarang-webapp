import 'dart:convert';

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';

/// Layar daftar dan resolusi konflik sinkronisasi (offline-first).
///
/// Menampilkan konflik terbuka dari `GET /api/conflicts` dan memungkinkan
/// pengguna memilih memakai data lokal atau data remote (Odoo).
class SyncConflictsScreen extends StatefulWidget {
  const SyncConflictsScreen({super.key});

  @override
  State<SyncConflictsScreen> createState() => _SyncConflictsScreenState();
}

class _SyncConflictsScreenState extends State<SyncConflictsScreen> {
  bool _busy = false;
  String? _error;
  List<SyncConflict> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final state = AppScope.of(context);
      final items = await state.loadConflicts();
      if (!mounted) return;
      setState(() => _items = items);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resolve(SyncConflict conflict, String resolution) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final state = AppScope.of(context);
      await state.resolveConflict(conflict.id, resolution);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Konflik ${conflict.id} diselesaikan: $resolution')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _pretty(Map<String, dynamic> value) {
    try {
      const encoder = JsonEncoder.withIndent('  ');
      return encoder.convert(value);
    } catch (_) {
      return value.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konflik sinkronisasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _busy ? null : _load,
            icon: _busy
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _busy && _items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!, textAlign: TextAlign.center)))
              : _items.isEmpty
                  ? const Center(child: Text('Tidak ada konflik terbuka.'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final conflict = _items[index];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.warning_amber_outlined),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${conflict.collection} · ${conflict.recordId}',
                                        style: Theme.of(context).textTheme.titleSmall,
                                      ),
                                    ),
                                    Text(
                                      DateTime.fromMillisecondsSinceEpoch(conflict.createdAt).toLocal().toString(),
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ExpansionTile(
                                  title: const Text('Data lokal'),
                                  children: [
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Text(_pretty(conflict.local), style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                                    ),
                                  ],
                                ),
                                ExpansionTile(
                                  title: const Text('Data remote (Odoo)'),
                                  children: [
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Text(_pretty(conflict.remote), style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    OutlinedButton(
                                      onPressed: _busy ? null : () => _resolve(conflict, 'remote'),
                                      child: const Text('Pakai remote'),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      onPressed: _busy ? null : () => _resolve(conflict, 'local'),
                                      child: const Text('Pakai lokal'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
