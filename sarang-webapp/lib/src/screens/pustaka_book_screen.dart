import 'package:flutter/material.dart';

import '../api/local_api.dart';
import '../api/models.dart';
import '../app.dart';
import '../format.dart';

class PustakaBookScreen extends StatefulWidget {
  const PustakaBookScreen({super.key});

  @override
  State<PustakaBookScreen> createState() => _PustakaBookScreenState();
}

class _PustakaBookScreenState extends State<PustakaBookScreen> with SingleTickerProviderStateMixin {
  final LocalApi _api = LocalApi();
  late final TabController _tabs = TabController(length: 2, vsync: this);

  bool _loading = true;
  String? _error;
  List<LocalRecord> _books = const [];
  List<LocalRecord> _loans = const [];
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _load();
    _tabs.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    _api.close();
    super.dispose();
  }

  bool get _canManage => const {'pustakawan', 'admin'}.contains(AppScope.of(context).user?.role ?? '');
  bool get _canBorrow => true;

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final books = await _api.pustakaBooks();
      final loans = await _api.pustakaLoans();
      if (!mounted) return;
      setState(() { _books = books; _loans = loans; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = '$e'; _loading = false; });
    }
  }

  Future<void> _createBook() async {
    final data = await _showBookForm(null);
    if (data == null) return;
    try {
      await _api.savePustakaBook(data: data);
      await _load();
    } catch (e) {
      _snack('Gagal menyimpan buku: $e');
    }
  }

  Future<void> _editBook(LocalRecord rec) async {
    final data = await _showBookForm(rec.data);
    if (data == null) return;
    try {
      await _api.savePustakaBook(id: rec.id, data: data);
      await _load();
    } catch (e) {
      _snack('Gagal mengubah buku: $e');
    }
  }

  Future<void> _deleteBook(LocalRecord rec) async {
    if (!await _confirm('Hapus buku "${rec.data['title'] ?? ''}"?')) return;
    try {
      await _api.removePustakaBook(rec.id);
      await _load();
    } catch (e) {
      _snack('Gagal menghapus buku: $e');
    }
  }

  Future<void> _borrowBook(LocalRecord book) async {
    final data = await _showLoanForm(book);
    if (data == null) return;
    try {
      await _api.savePustakaLoan(data: data);
      await _load();
      _snack('Peminjaman dicatat.');
    } catch (e) {
      _snack('Gagal mencatat peminjaman: $e');
    }
  }

  Future<void> _returnLoan(LocalRecord loan) async {
    final data = Map<String, dynamic>.from(loan.data);
    data['status'] = 'dikembalikan';
    data['returned_at'] = DateTime.now().toIso8601String();
    try {
      await _api.savePustakaLoan(id: loan.id, data: data);
      await _load();
    } catch (e) {
      _snack('Gagal mengembalikan: $e');
    }
  }

  Future<Map<String, dynamic>?> _showBookForm(Map<String, dynamic>? initial) async {
    final titleCtrl = TextEditingController(text: (initial?['title'] ?? '').toString());
    final authorCtrl = TextEditingController(text: (initial?['author'] ?? '').toString());
    final categoryCtrl = TextEditingController(text: (initial?['category'] ?? '').toString());
    final isbnCtrl = TextEditingController(text: (initial?['isbn'] ?? '').toString());
    final copiesCtrl = TextEditingController(text: (initial?['total_copies'] ?? '1').toString());
    final libraryCtrl = TextEditingController(text: (initial?['library_id'] ?? '').toString());
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(initial == null ? 'Buku baru' : 'Ubah buku'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul')),
                TextField(controller: authorCtrl, decoration: const InputDecoration(labelText: 'Penulis')),
                TextField(controller: categoryCtrl, decoration: const InputDecoration(labelText: 'Kategori')),
                TextField(controller: isbnCtrl, decoration: const InputDecoration(labelText: 'ISBN')),
                TextField(controller: copiesCtrl, decoration: const InputDecoration(labelText: 'Jumlah eksemplar'), keyboardType: TextInputType.number),
                TextField(controller: libraryCtrl, decoration: const InputDecoration(labelText: 'ID Perpustakaan (opsional)')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, {
              'title': titleCtrl.text.trim(),
              'author': authorCtrl.text.trim(),
              'category': categoryCtrl.text.trim(),
              'isbn': isbnCtrl.text.trim(),
              'total_copies': int.tryParse(copiesCtrl.text.trim()) ?? 1,
              'library_id': libraryCtrl.text.trim(),
              'available_copies': int.tryParse(copiesCtrl.text.trim()) ?? 1,
            }),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    titleCtrl.dispose(); authorCtrl.dispose(); categoryCtrl.dispose(); isbnCtrl.dispose(); copiesCtrl.dispose(); libraryCtrl.dispose();
    return result;
  }

  Future<Map<String, dynamic>?> _showLoanForm(LocalRecord book) async {
    final memberCtrl = TextEditingController();
    final daysCtrl = TextEditingController(text: '7');
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Catat peminjaman'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${book.data['title'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(controller: memberCtrl, decoration: const InputDecoration(labelText: 'Nama anggota')),
              TextField(controller: daysCtrl, decoration: const InputDecoration(labelText: 'Lama pinjam (hari)'), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              final days = int.tryParse(daysCtrl.text.trim()) ?? 7;
              final due = DateTime.now().add(Duration(days: days));
              Navigator.pop(ctx, {
                'book_id': book.id,
                'book_title': book.data['title'],
                'member_name': memberCtrl.text.trim(),
                'borrowed_at': DateTime.now().toIso8601String(),
                'due_at': due.toIso8601String(),
                'status': 'dipinjam',
              });
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    memberCtrl.dispose(); daysCtrl.dispose();
    return result;
  }

  Future<bool> _confirm(String msg) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ya')),
        ],
      ),
    );
    return res == true;
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  List<LocalRecord> get _filteredBooks {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _books;
    return _books.where((b) {
      final hay = [b.data['title'], b.data['author'], b.data['category']].join(' ').toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Row(
            children: [
              Expanded(child: TextField(
                controller: _search,
                decoration: const InputDecoration(labelText: 'Cari buku', prefixIcon: Icon(Icons.search)),
              )),
              const SizedBox(width: 8),
              if (_canManage)
                IconButton(tooltip: 'Buku baru', onPressed: _createBook, icon: const Icon(Icons.add)),
              IconButton(tooltip: 'Muat ulang', onPressed: _load, icon: const Icon(Icons.refresh)),
            ],
          ),
        ),
        TabBar(controller: _tabs, tabs: const [Tab(text: 'Katalog'), Tab(text: 'Peminjaman')]),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [_buildCatalog(), _buildLoans()],
          ),
        ),
        if (_error != null)
          Padding(padding: const EdgeInsets.all(8), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      ],
    );
  }

  Widget _buildCatalog() {
    final books = _filteredBooks;
    if (books.isEmpty) return const Center(child: Text('Belum ada buku.'));
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: books.length,
      itemBuilder: (ctx, i) {
        final b = books[i];
        return Card(
          child: ListTile(
            title: Text('${b.data['title'] ?? '(tanpa judul)'}'),
            subtitle: Text('${b.data['author'] ?? ''} · ${b.data['category'] ?? ''}\nTersedia: ${b.data['available_copies'] ?? b.data['total_copies'] ?? 0}'),
            isThreeLine: true,
            trailing: _canManage
                ? PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit') _editBook(b);
                      if (v == 'delete') _deleteBook(b);
                      if (v == 'borrow') _borrowBook(b);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: Text('Ubah')),
                      const PopupMenuItem(value: 'borrow', child: Text('Catat peminjaman')),
                      const PopupMenuItem(value: 'delete', child: Text('Hapus')),
                    ],
                  )
                : IconButton(icon: const Icon(Icons.bookmark_add_outlined), onPressed: () => _borrowBook(b)),
          ),
        );
      },
    );
  }

  Widget _buildLoans() {
    if (_loans.isEmpty) return const Center(child: Text('Belum ada peminjaman.'));
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _loans.length,
      itemBuilder: (ctx, i) {
        final l = _loans[i];
        final status = '${l.data['status'] ?? ''}';
        return Card(
          child: ListTile(
            title: Text('${l.data['book_title'] ?? l.data['book_id'] ?? ''}'),
            subtitle: Text('${l.data['member_name'] ?? ''} · ${status}\nJatuh tempo: ${l.data['due_at'] ?? ''}'),
            isThreeLine: true,
            trailing: status != 'dikembalikan'
                ? TextButton(onPressed: () => _returnLoan(l), child: const Text('Kembalikan'))
                : const Icon(Icons.check_circle, color: Colors.green),
          ),
        );
      },
    );
  }
}
