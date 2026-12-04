import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../widgets/status_views.dart';
import 'collection_screen.dart';

/// Kasir: produk (koleksi `produk`), keranjang, dan struk (koleksi `kasir`).
/// Struk tersimpan di situs walau Odoo mati lalu ikut sinkron saat hidup.
class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key});

  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen> {
  List<LocalRecord> _products = const [];
  List<LocalRecord> _orders = const [];
  final Map<String, int> _cart = {};
  bool _loading = true;
  bool _checkingOut = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = AppScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        state.loadRecords('produk'),
        state.loadRecords('kasir'),
      ]);
      if (!mounted) return;
      setState(() {
        _products = results[0];
        _orders = results[1];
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
        _error = 'Gagal memuat kasir: $error';
        _loading = false;
      });
    }
  }

  double _price(LocalRecord product) => recordNumber(product.data, 'amount') ?? 0;

  double get _total {
    var total = 0.0;
    for (final product in _products) {
      final quantity = _cart[product.id] ?? 0;
      if (quantity > 0) total += _price(product) * quantity;
    }
    return total;
  }

  int get _cartCount => _cart.values.fold(0, (total, value) => total + value);

  void _changeQuantity(LocalRecord product, int delta) {
    setState(() {
      final next = (_cart[product.id] ?? 0) + delta;
      if (next <= 0) {
        _cart.remove(product.id);
      } else {
        _cart[product.id] = next;
      }
    });
  }

  Future<void> _addProduct() async {
    final data = await showProductDialog(context);
    if (data == null || !mounted) return;
    try {
      await AppScope.of(context).saveRecord('produk', data: data);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan produk: $error')));
    }
  }

  Future<void> _deleteProduct(LocalRecord product) async {
    try {
      await AppScope.of(context).deleteRecord(product.id);
      setState(() => _cart.remove(product.id));
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus produk: $error')));
    }
  }

  Future<void> _checkout() async {
    if (_cartCount == 0 || _checkingOut) return;
    setState(() => _checkingOut = true);
    final lines = <String>[];
    for (final product in _products) {
      final quantity = _cart[product.id] ?? 0;
      if (quantity == 0) continue;
      lines.add('$quantity× ${product.title}');
    }
    final now = DateTime.now();
    final name = 'Struk ${now.millisecondsSinceEpoch ~/ 1000 % 100000}';
    try {
      await AppScope.of(context).saveRecord('kasir', data: {
        'name': name,
        'description': lines.join(', '),
        'amount': _total,
        'status': 'selesai',
        'place': 'Kasir web',
        'items': [
          for (final product in _products)
            if ((_cart[product.id] ?? 0) > 0)
              {
                'product': product.title,
                'quantity': _cart[product.id],
                'price': _price(product),
              },
        ],
      });
      if (!mounted) return;
      setState(() => _cart.clear());
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name tersimpan: ${recordAmountLabel({'amount': _total})}.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal checkout: $error')));
    } finally {
      if (mounted) setState(() => _checkingOut = false);
    }
  }

  void _openOrder(LocalRecord order) {
    showRecordDetail(
      context,
      order,
      onEdit: () async {},
      onDelete: () async {
        try {
          await AppScope.of(context).deleteRecord(order.id);
          await _load();
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus struk: $error')));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Icon(Icons.point_of_sale_outlined, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kasir koloni', style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      '${_products.length} produk · ${_orders.length} struk',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _loading ? null : _addProduct,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Produk'),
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
    if (_products.isEmpty) {
      return const EmptyView(
        message: 'Belum ada produk.\nTambahkan produk untuk mulai berjualan — datanya tetap tersimpan di situs.',
        icon: Icons.point_of_sale_outlined,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 860;
        final products = _ProductList(
          products: _products,
          priceOf: _price,
          quantityOf: (product) => _cart[product.id] ?? 0,
          onChange: _changeQuantity,
          onDelete: _deleteProduct,
        );
        final cart = _CartPanel(
          total: _total,
          count: _cartCount,
          orders: _orders,
          checkingOut: _checkingOut,
          onCheckout: _checkout,
          onOpenOrder: _openOrder,
        );
        if (wide) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: products),
                const SizedBox(width: 16),
                SizedBox(width: 360, child: cart),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            products,
            const SizedBox(height: 16),
            cart,
          ],
        );
      },
    );
  }
}

class _ProductList extends StatelessWidget {
  const _ProductList({
    required this.products,
    required this.priceOf,
    required this.quantityOf,
    required this.onChange,
    required this.onDelete,
  });

  final List<LocalRecord> products;
  final double Function(LocalRecord product) priceOf;
  final int Function(LocalRecord product) quantityOf;
  final void Function(LocalRecord product, int delta) onChange;
  final Future<void> Function(LocalRecord product) onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Text('Produk', style: Theme.of(context).textTheme.titleSmall),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(8),
            itemCount: products.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final product = products[index];
              final quantity = quantityOf(product);
              return ListTile(
                title: Text(product.title),
                subtitle: Text(
                  recordAmountLabel(product.data),
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Kurangi',
                      onPressed: quantity == 0 ? null : () => onChange(product, -1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$quantity', style: Theme.of(context).textTheme.titleSmall),
                    IconButton(
                      tooltip: 'Tambah ke keranjang',
                      onPressed: () => onChange(product, 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    SizedBox(
                      height: 30,
                      width: 30,
                      child: PopupMenuButton<String>(
                        tooltip: 'Hapus produk',
                        iconSize: 18,
                        onSelected: (value) {
                          if (value == 'hapus') onDelete(product);
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'hapus', child: Text('Hapus produk')),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CartPanel extends StatelessWidget {
  const _CartPanel({
    required this.total,
    required this.count,
    required this.orders,
    required this.checkingOut,
    required this.onCheckout,
    required this.onOpenOrder,
  });

  final double total;
  final int count;
  final List<LocalRecord> orders;
  final bool checkingOut;
  final Future<void> Function() onCheckout;
  final void Function(LocalRecord order) onOpenOrder;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Keranjang', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            Text(
              '$count item · ${recordAmountLabel({'amount': total})}',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: count == 0 || checkingOut ? null : onCheckout,
              icon: checkingOut
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('Checkout & simpan struk'),
            ),
            const SizedBox(height: 16),
            Text('Struk terakhir', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            if (orders.isEmpty)
              Text(
                'Belum ada struk.',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              )
            else
              for (final order in orders.take(6))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.receipt_outlined, size: 20, color: scheme.primary),
                  title: Text(order.title),
                  subtitle: Text(
                    '${recordAmountLabel(order.data)} · ${formatRelative(order.updatedAt)}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: order.dirty
                      ? Icon(Icons.cloud_upload_outlined, size: 15, color: scheme.tertiary)
                      : null,
                  onTap: () => onOpenOrder(order),
                ),
          ],
        ),
      ),
    );
  }
}

Future<Map<String, dynamic>?> showProductDialog(BuildContext context) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => const _ProductDialog(),
  );
}

class _ProductDialog extends StatefulWidget {
  const _ProductDialog();

  @override
  State<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<_ProductDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _price = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (name.isEmpty) {
      setState(() => _error = 'Nama produk wajib diisi.');
      return;
    }
    Navigator.of(context).pop(<String, dynamic>{
      'name': name,
      'description': 'Produk kasir',
      'amount': price ?? 0,
      'status': 'aktif',
      'place': 'Kasir web',
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Produk kasir'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nama produk'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Harga (Rp)', prefixIcon: Icon(Icons.payments_outlined)),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}
