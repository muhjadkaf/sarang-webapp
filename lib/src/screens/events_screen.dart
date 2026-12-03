import 'dart:convert';

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final List<SarangEvent> _items = [];
  bool _loading = true;
  String? _error;
  int _after = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool append = false}) async {
    final client = AppScope.of(context).client;
    setState(() {
      _loading = !append;
      _error = null;
    });
    try {
      final page = await client.events(after: append ? _after : 0, limit: 100);
      if (!mounted) return;
      setState(() {
        final fresh = [...page.items]..sort((a, b) => b.seq.compareTo(a.seq));
        if (append) {
          final known = _items.map((event) => event.id).toSet();
          _items.addAll(fresh.where((event) => !known.contains(event.id)));
        } else {
          _items
            ..clear()
            ..addAll(fresh);
        }
        if (_items.isNotEmpty && _items.first.seq > _after) _after = _items.first.seq;
        _loading = false;
      });
    } on ApiProblem catch (problem) {
      if (!mounted) return;
      setState(() {
        _error = problem.message;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat event: $error';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView();
    final error = _error;
    if (error != null) return ErrorView(message: error, onRetry: _load);
    if (_items.isEmpty) {
      return const EmptyView(message: 'Belum ada event setelah urutan ini.', icon: Icons.bolt_outlined);
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return Center(
              child: OutlinedButton.icon(
                onPressed: () => _load(append: true),
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Muat event baru'),
              ),
            );
          }
          return _EventCard(event: _items[index]);
        },
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final SarangEvent event;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasData = event.data.isNotEmpty;
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        leading: CircleAvatar(
          backgroundColor: scheme.secondaryContainer,
          foregroundColor: scheme.onSecondaryContainer,
          radius: 18,
          child: const Icon(Icons.bolt, size: 18),
        ),
        title: Text(event.type, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${event.subject} · ${formatDate(event.at)}${event.actor == null ? '' : ' · ${event.actor}'}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Text('#${event.seq}', style: TextStyle(fontSize: 11, color: scheme.outline)),
        children: hasData
            ? [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    const JsonEncoder.withIndent('  ').convert(event.data),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11, height: 1.4),
                  ),
                ),
              ]
            : const [SizedBox.shrink()],
      ),
    );
  }
}
