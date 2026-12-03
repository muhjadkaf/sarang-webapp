import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';

class MissionsScreen extends StatefulWidget {
  const MissionsScreen({super.key});

  @override
  State<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends State<MissionsScreen> {
  static const _filters = <({String value, String label})>[
    (value: '', label: 'Semua'),
    (value: 'assigned', label: 'Ditugaskan'),
    (value: 'in_progress', label: 'Dikerjakan'),
    (value: 'done', label: 'Selesai'),
    (value: 'confirmed', label: 'Dikonfirmasi'),
  ];

  final List<Mission> _items = [];
  String _filter = '';
  String? _cursor;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool keepItems = false}) async {
    final request = ++_request;
    final client = AppScope.of(context).client;
    setState(() {
      _loading = !keepItems;
      _error = null;
    });
    try {
      final page = await client.missions(state: _filter, limit: 50);
      if (!mounted || request != _request) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page.items);
        _cursor = page.nextCursor;
        _loading = false;
      });
    } on ApiProblem catch (problem) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = problem.message;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = 'Gagal memuat misi: $error';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final cursor = _cursor;
    if (cursor == null || _loadingMore) return;
    final client = AppScope.of(context).client;
    setState(() => _loadingMore = true);
    try {
      final page = await client.missions(state: _filter, limit: 50, cursor: cursor);
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _cursor = page.nextCursor;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat halaman berikutnya: $error')));
    }
  }

  void _selectFilter(String value) {
    if (value == _filter) return;
    setState(() => _filter = value);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              for (final filter in _filters)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter.label),
                    selected: _filter == filter.value,
                    onSelected: (_) => _selectFilter(filter.value),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _body() {
    if (_loading) return const LoadingView();
    final error = _error;
    if (error != null) return ErrorView(message: error, onRetry: _load);
    if (_items.isEmpty) {
      return const EmptyView(message: 'Belum ada misi untuk filter ini.', icon: Icons.assignment_outlined);
    }
    return RefreshIndicator(
      onRefresh: () => _load(keepItems: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _items.length + (_cursor == null ? 0 : 1),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= _items.length) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _loadingMore
                    ? const CircularProgressIndicator()
                    : OutlinedButton(onPressed: _loadMore, child: const Text('Muat lagi')),
              ),
            );
          }
          final mission = _items[index];
          return _MissionCard(mission: mission, onTap: () => _openDetail(mission));
        },
      ),
    );
  }

  void _openDetail(Mission mission) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _MissionDetail(mission: mission),
    );
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({required this.mission, required this.onTap});

  final Mission mission;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Icon(mission.proofRequired ? Icons.verified_outlined : Icons.assignment_outlined),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(mission.title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (mission.template != null) mission.template!,
                        if (mission.due != null) 'tenggat ${formatDate(mission.due)}',
                      ].join(' · '),
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(missionStateLabel(mission.state), style: const TextStyle(fontSize: 11)),
                        ),
                        if (mission.proofRequired)
                          const Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text('Wajib bukti', style: TextStyle(fontSize: 11)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

class _MissionDetail extends StatelessWidget {
  const _MissionDetail({required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = <({String label, String value})>[
      (label: 'Status', value: missionStateLabel(mission.state)),
      (label: 'Template', value: mission.template ?? '—'),
      (label: 'Koloni', value: mission.colony ?? '—'),
      (label: 'Ditugaskan ke', value: mission.assignedTo ?? '—'),
      (label: 'Konfirmator', value: mission.confirmer ?? '—'),
      (label: 'Tenggat', value: formatDate(mission.due)),
      (label: 'Diperbarui', value: formatDate(mission.updatedAt)),
      (label: 'Versi', value: '${mission.version}'),
      (label: 'ID protokol', value: mission.id),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(mission.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(missionStateLabel(mission.state), style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600)),
            if (mission.description != null && mission.description!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(mission.description!),
            ],
            const SizedBox(height: 20),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 132,
                      child: Text(row.label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                    ),
                    Expanded(child: SelectableText(row.value, style: const TextStyle(fontSize: 13))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
