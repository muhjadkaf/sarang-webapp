import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../widgets/status_views.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchController = TextEditingController();
  final List<Product> _items = [];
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool keepItems = false}) async {
    final request = ++_request;
    final client = AppScope.of(context).client;
    setState(() {
      _loading = !keepItems;
      _error = null;
    });
    try {
      final page = await client.products(
        query: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
        limit: 50,
      );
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
        _error = 'Gagal memuat produk: $error';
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
      final page = await client.products(
        query: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
        limit: 50,
        cursor: cursor,
      );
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Cari produk',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  _load();
                },
              ),
            ),
            onSubmitted: (_) => _load(),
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
      return const EmptyView(message: 'Belum ada produk.', icon: Icons.shopping_bag_outlined);
    }
    return RefreshIndicator(
      onRefresh: () => _load(keepItems: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _items.length + (_cursor == null ? 0 : 1),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index >= _items.length) {
            return Center(
              child: _loadingMore
                  ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())
                  : OutlinedButton(onPressed: _loadMore, child: const Text('Muat lagi')),
            );
          }
          final product = _items[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                child: const Icon(Icons.shopping_bag_outlined, size: 20),
              ),
              title: Text(product.name),
              subtitle: Text([
                if (product.code != null && product.code!.isNotEmpty) product.code!,
                if (product.category != null) product.category!,
                if (product.price != null) _formatPrice(product),
              ].join(' · ')),
              trailing: IconButton(
                tooltip: 'Kirim ke teater live',
                icon: const Icon(Icons.theater_comedy_outlined),
                onPressed: () => _sendToTheater(product),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _sendToTheater(Product product) async {
    try {
      String? sessionId;
      try {
        final current = await AppScope.of(context).client.theaterSessionCurrent(channel: 'live');
        final raw = current['session'];
        if (raw is Map) sessionId = '${raw['id']}';
      } catch (_) {}
      if (sessionId != null && sessionId.isNotEmpty) {
        await AppScope.of(context).client.theaterSessionPushProduct(
          sessionId,
          product: {
            'id': product.id,
            'name': product.name,
            'price': product.price,
            'description': product.description,
            'category': product.category,
          },
        );
      }
      await AppScope.of(context).client.theaterControlPush(
        command: 'product',
        payload: {
          'name': product.name,
          'price': product.price,
          'detail': product.description,
          'family': product.category,
          'cta': 'QUOTE',
          if (sessionId != null) 'sessionId': sessionId,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${product.name}" dikirim ke teater live.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal kirim ke teater: $error')),
      );
    }
  }

  String _formatPrice(Product p) {
    final price = p.price!;
    final currency = p.currency ?? '';
    return '$currency ${price.toStringAsFixed(0)}'.trim();
  }
}
