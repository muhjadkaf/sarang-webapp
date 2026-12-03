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
  static const _indent = JsonEncoder.withIndent('  ');

  final List<SarangEvent> _items = [];
  int _after = 0;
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
      final page = await client.events(after: 0, limit: 100);
      if (!mounted || request != _request) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page.items.reversed);
        _after = page.items.isEmpty ? 0 : page.items.last.seq;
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
        _error = 'Gagal memuat event: $error';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    final client = AppScope.of(context).client;
    setState(() => _loadingMore = true);
    try {
      final page = await client.events(after: _after, limit: 100);
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items.reversed);
        if (page.items.isNotEmpty) _after = page.items.last.seq;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat event berikutnya: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView();
    final error = _error;
    if (error != null) return ErrorView(message: error, onRetry: _load);
    if (_items.isEmpty) {
      return const EmptyView(message: 'Belum ada event di koloni ini.', icon: Icons.bolt_outlined);
    }
    return RefreshIndicator(
      onRefresh: () => _load(keepItems: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: 1 + _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${_items.length} event · seq terakhir $_after',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
              ),
            );
          }
          if (index == _items.length) {
            return Center(
              child: _loadingMore
                  ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())
                  : OutlinedButton.icon(
                      onPressed: _loadMore,
                      icon: const Icon(Icons.expand_more),
                      label: const Text('Muat event berikutnya'),
                    ),
            );
          }
          final event = _items[index - 1];
          return Card(
            child: ExpansionTile(
              shape: const Border(),
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
                foregroundColor: Theme.of(context).colorScheme.onTertiaryContainer,
                child: Text('${event.seq}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
              ),
              title: Text(event.type, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
              subtitle: Text(
                [event.subject, formatDate(event.at)].where((part) => part.isNotEmpty).join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if (event.actor != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('aktor: ${event.actor}', style: const TextStyle(fontSize: 11)),
                  ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    _indent.convert(event.data),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
