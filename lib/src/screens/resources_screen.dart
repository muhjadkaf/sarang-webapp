import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';

class ResourcesScreen extends StatefulWidget {
  const ResourcesScreen({super.key});

  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  static const _kinds = <({String value, String label})>[
    (value: '', label: 'Semua'),
    (value: 'commodity', label: 'Komoditas'),
    (value: 'bottle', label: 'Botol'),
    (value: 'cap', label: 'Tutup'),
    (value: 'liquid', label: 'Parfum cair'),
    (value: 'sticker', label: 'Stiker'),
    (value: 'packaging', label: 'Kemasan'),
    (value: 'facility', label: 'Fasilitas'),
  ];

  final List<Resource> _items = [];
  String _kind = '';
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
      final page = await client.resources(kind: _kind, limit: 100);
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
        _error = 'Gagal memuat sumber daya: $error';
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
      final page = await client.resources(kind: _kind, limit: 100, cursor: cursor);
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

  void _selectKind(String value) {
    if (value == _kind) return;
    setState(() => _kind = value);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              for (final kind in _kinds)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(kind.label),
                    selected: _kind == kind.value,
                    onSelected: (_) => _selectKind(kind.value),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Text(
                '${_items.length} sumber daya${_cursor == null ? '' : ' (lebih banyak tersedia)'}',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _loading ? null : () => _load(keepItems: true),
                icon: const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),
        ),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _body() {
    if (_loading) return const LoadingView();
    final error = _error;
    if (error != null) return ErrorView(message: error, onRetry: _load);
    if (_items.isEmpty) {
      return const EmptyView(message: 'Belum ada sumber daya untuk jenis ini.', icon: Icons.inventory_2_outlined);
    }
    return RefreshIndicator(
      onRefresh: () => _load(keepItems: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _items.length + (_cursor == null ? 0 : 1),
        separatorBuilder: (_, _) => const SizedBox(height: 8),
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
          final resource = _items[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: scheme.surfaceContainerHighest,
                child: Icon(_iconFor(resource.kind), size: 20),
              ),
              title: Text(resource.name),
              subtitle: Text('${kindLabel(resource.kind)}${resource.unit == null ? '' : ' · ${resource.unit}'}'),
              trailing: resource.active
                  ? null
                  : Text('nonaktif', style: TextStyle(fontSize: 11, color: scheme.outline)),
            ),
          );
        },
      ),
    );
  }

  static IconData _iconFor(String kind) => switch (kind) {
        'commodity' => Icons.grass_outlined,
        'bottle' => Icons.local_drink_outlined,
        'cap' => Icons.circle_outlined,
        'liquid' => Icons.water_drop_outlined,
        'sticker' => Icons.label_outline,
        'packaging' => Icons.inventory_outlined,
        'facility' => Icons.factory_outlined,
        _ => Icons.category_outlined,
      };
}
