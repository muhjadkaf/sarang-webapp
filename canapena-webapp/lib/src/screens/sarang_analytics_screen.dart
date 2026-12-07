import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/local_api.dart';
import '../api/session_store.dart';

class SarangAnalyticsScreen extends StatefulWidget {
  const SarangAnalyticsScreen({super.key});

  @override
  State<SarangAnalyticsScreen> createState() => _SarangAnalyticsScreenState();
}

class _SarangAnalyticsScreenState extends State<SarangAnalyticsScreen> {
  final LocalApi _api = LocalApi();
  final SessionStore _store = SessionStore();

  bool _busy = false;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<Map<String, String>> _headers() async {
    final token = await _store.loadToken();
    return {
      'content-type': 'application/json',
      if (token != null) 'authorization': 'Bearer $token',
    };
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final headers = await _headers();
      final response = await http.get(
        Uri.parse('${_api.baseUrl}/api/sarang/analytics'),
        headers: headers,
      );
      final body = jsonDecode(response.body);
      if (response.statusCode >= 400) {
        throw Exception(body is Map
            ? (body['detail'] ?? body['title'] ?? response.body)
            : response.body);
      }
      setState(() {
        _data = body is Map ? Map<String, dynamic>.from(body) : null;
      });
    } catch (e) {
      setState(() {
        _error = '$e';
      });
    } finally {
      setState(() {
        _busy = false;
      });
    }
  }

  Widget _kpi(String label, dynamic value) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 4),
              Text('$value', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colonyCard(Map<String, dynamic> c) {
    final cf = c['cash_flow'] as Map? ?? {};
    final funding = c['funding'] as Map? ?? {};
    final missions = c['missions'] as Map? ?? {};
    final budget = c['budget'] as Map? ?? {};
    final recon = c['reconciliation'] as Map? ?? {};
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c['department_name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(children: [
              _kpi('Inflow', cf['inflow']),
              _kpi('Outflow', cf['outflow']),
              _kpi('Net', cf['net']),
            ]),
            Row(children: [
              _kpi('Burn/mo', c['burn_rate']),
              _kpi('Variance', budget['variance']),
              _kpi('Recon', recon['funding_reconciled'] == true ? 'OK' : 'DIFF'),
            ]),
            const SizedBox(height: 6),
            Text('Funding: ${funding['raised']} / ${funding['target']} (${funding['percent']}%)'),
            Text('Missions: ${missions['done']} / ${missions['total']} (${missions['percent']}%)'),
            Text('Budget: planned ${budget['planned']}, actual ${budget['actual']}'),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final agg = _data?['aggregate'] as Map<String, dynamic>?;
    final colonies = (_data?['colonies'] as List?)?.whereType<Map>().toList() ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Analitik Multi-Koloni')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ElevatedButton(onPressed: _busy ? null : _load, child: const Text('Muat ulang')),
              ],
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          if (agg != null) _colonyCard(agg),
          Expanded(
            child: ListView.builder(
              itemCount: colonies.length,
              itemBuilder: (ctx, i) => _colonyCard(Map<String, dynamic>.from(colonies[i])),
            ),
          ),
        ],
      ),
    );
  }
}
