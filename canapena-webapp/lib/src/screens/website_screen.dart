import 'dart:convert';

import 'package:flutter/material.dart';

import '../api/local_api.dart';
import '../api/models.dart';
import '../app.dart';
import '../format.dart';

class WebsiteScreen extends StatefulWidget {
  const WebsiteScreen({super.key});

  @override
  State<WebsiteScreen> createState() => _WebsiteScreenState();
}

class _WebsiteScreenState extends State<WebsiteScreen> with SingleTickerProviderStateMixin {
  /// Klien bersama dari [AppState] supaya permintaan `/api/website/*` ikut
  /// membawa token sesi; klien lokal tanpa token selalu dijawab 401.
  LocalApi? _apiRef;
  LocalApi get _api => _apiRef ??= AppScope.of(context).api;
  bool _started = false;
  late final TabController _tabs = TabController(length: 4, vsync: this);

  bool _loading = true;
  String? _error;
  List<LocalRecord> _websites = const [];
  String? _selectedWebsiteId;
  List<LocalRecord> _pages = const [];
  List<LocalRecord> _posts = const [];
  List<LocalRecord> _galleries = const [];
  List<LocalRecord> _projects = const [];

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apiRef = AppScope.of(context).api;
    if (_started) return;
    _started = true;
    _loadWebsites();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  bool get _isAdmin => (AppScope.of(context).user?.role ?? '') == 'admin';
  bool get _canWrite => const {'ratu', 'admin'}.contains(AppScope.of(context).user?.role ?? '');

  LocalRecord? get _selectedWebsite {
    final id = _selectedWebsiteId;
    if (id == null) return null;
    for (final site in _websites) {
      if (site.id == id) return site;
    }
    return null;
  }

  Future<void> _loadWebsites() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await _api.websites();
      if (!mounted) return;
      setState(() {
        _websites = list;
        if (_selectedWebsiteId == null && list.isNotEmpty) _selectedWebsiteId = list.first.id;
        _loading = false;
      });
      await _loadChildren();
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = '$e'; _loading = false; });
    }
  }

  Future<void> _loadChildren() async {
    final id = _selectedWebsiteId;
    try {
      final pages = await _api.webPages(websiteId: id);
      final posts = await _api.blogPosts(websiteId: id);
      final galleries = await _api.webGalleries(websiteId: id);
      final projects = await _api.projectActivities(websiteId: id);
      if (!mounted) return;
      setState(() { _pages = pages; _posts = posts; _galleries = galleries; _projects = projects; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = '$e'; });
    }
  }

  Future<void> _createWebsite() async {
    final data = await _showWebsiteForm(null);
    if (data == null) return;
    try {
      final rec = await _api.saveWebsite(data: data);
      await _loadWebsites();
      setState(() { _selectedWebsiteId = rec.id; });
    } catch (e) {
      _snack('Gagal membuat website: $e');
    }
  }

  Future<void> _editWebsite(LocalRecord rec) async {
    final data = await _showWebsiteForm(rec.data);
    if (data == null) return;
    try {
      await _api.saveWebsite(id: rec.id, data: data);
      await _loadWebsites();
    } catch (e) {
      _snack('Gagal mengubah website: $e');
    }
  }

  Future<void> _deleteWebsite(LocalRecord rec) async {
    final ok = await _confirm('Hapus website "${rec.data['name'] ?? ''}"?');
    if (!ok) return;
    try {
      await _api.removeWebsite(rec.id);
      if (_selectedWebsiteId == rec.id) _selectedWebsiteId = null;
      await _loadWebsites();
    } catch (e) {
      _snack('Gagal menghapus website: $e');
    }
  }

  Future<Map<String, dynamic>?> _showWebsiteForm(Map<String, dynamic>? initial) async {
    final nameCtrl = TextEditingController(text: (initial?['name'] ?? '').toString());
    final domainCtrl = TextEditingController(text: (initial?['domain'] ?? '').toString());
    final langCtrl = TextEditingController(text: (initial?['default_lang'] ?? 'id_ID').toString());
    final colonyCtrl = TextEditingController(text: (initial?['colony_code'] ?? '').toString());
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(initial == null ? 'Website baru' : 'Ubah website'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama website')),
              TextField(controller: domainCtrl, decoration: const InputDecoration(labelText: 'Domain (opsional)')),
              TextField(controller: langCtrl, decoration: const InputDecoration(labelText: 'Bahasa default (mis. id_ID)')),
              TextField(controller: colonyCtrl, decoration: const InputDecoration(labelText: 'Kode koloni pemilik (mis. canapena)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, {
              'name': nameCtrl.text.trim(),
              'domain': domainCtrl.text.trim(),
              'default_lang': langCtrl.text.trim().isEmpty ? 'id_ID' : langCtrl.text.trim(),
              'colony_code': colonyCtrl.text.trim().toLowerCase(),
              'public_url': domainCtrl.text.trim().isEmpty ? '' : 'https://${domainCtrl.text.trim()}',
            }),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameCtrl.dispose(); domainCtrl.dispose(); langCtrl.dispose(); colonyCtrl.dispose();
    return result;
  }

  Future<void> _createPage() async {
    if (_selectedWebsiteId == null) { _snack('Pilih website dulu.'); return; }
    final data = await _showPageForm(null);
    if (data == null) return;
    data['website_id'] = _selectedWebsiteId;
    try {
      await _api.saveWebPage(data: data);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal membuat halaman: $e');
    }
  }

  Future<void> _editPage(LocalRecord rec) async {
    final data = await _showPageForm(rec.data);
    if (data == null) return;
    data['website_id'] = rec.data['website_id'] ?? _selectedWebsiteId;
    try {
      await _api.saveWebPage(id: rec.id, data: data);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal mengubah halaman: $e');
    }
  }

  Future<void> _togglePage(LocalRecord rec) async {
    final published = rec.data['is_published'] == true;
    try {
      await _api.setWebPagePublished(rec.id, !published);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal mengubah publikasi: $e');
    }
  }

  Future<void> _deletePage(LocalRecord rec) async {
    if (!await _confirm('Hapus halaman "${rec.data['title'] ?? ''}"?')) return;
    try {
      await _api.removeWebPage(rec.id);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal menghapus halaman: $e');
    }
  }

  Future<Map<String, dynamic>?> _showPageForm(Map<String, dynamic>? initial) async {
    final titleCtrl = TextEditingController(text: (initial?['title'] ?? '').toString());
    final slugCtrl = TextEditingController(text: (initial?['slug'] ?? '').toString());
    final summaryCtrl = TextEditingController(text: (initial?['summary'] ?? '').toString());
    final bodyCtrl = TextEditingController(text: (initial?['body_html'] ?? '').toString());
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(initial == null ? 'Halaman baru' : 'Ubah halaman'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul')),
                TextField(controller: slugCtrl, decoration: const InputDecoration(labelText: 'Slug (opsional)')),
                TextField(controller: summaryCtrl, decoration: const InputDecoration(labelText: 'Ringkasan')),
                TextField(controller: bodyCtrl, decoration: const InputDecoration(labelText: 'Isi (HTML sederhana)'), maxLines: 6),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, {
              'title': titleCtrl.text.trim(),
              'slug': slugCtrl.text.trim(),
              'summary': summaryCtrl.text.trim(),
              'body_html': bodyCtrl.text,
              'is_published': initial?['is_published'] == true,
            }),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    titleCtrl.dispose(); slugCtrl.dispose(); summaryCtrl.dispose(); bodyCtrl.dispose();
    return result;
  }

  Future<void> _createPost() async {
    if (_selectedWebsiteId == null) { _snack('Pilih website dulu.'); return; }
    final data = await _showPostForm(null);
    if (data == null) return;
    data['website_id'] = _selectedWebsiteId;
    try {
      await _api.saveBlogPost(data: data);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal membuat artikel: $e');
    }
  }

  Future<void> _editPost(LocalRecord rec) async {
    final data = await _showPostForm(rec.data);
    if (data == null) return;
    data['website_id'] = rec.data['website_id'] ?? _selectedWebsiteId;
    try {
      await _api.saveBlogPost(id: rec.id, data: data);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal mengubah artikel: $e');
    }
  }

  Future<void> _togglePost(LocalRecord rec) async {
    final published = rec.data['is_published'] == true;
    try {
      await _api.setBlogPostPublished(rec.id, !published);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal mengubah publikasi: $e');
    }
  }

  Future<void> _deletePost(LocalRecord rec) async {
    if (!await _confirm('Hapus artikel "${rec.data['title'] ?? ''}"?')) return;
    try {
      await _api.removeBlogPost(rec.id);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal menghapus artikel: $e');
    }
  }

  Future<void> _createGallery() async {
    if (_selectedWebsiteId == null) { _snack('Pilih website dulu.'); return; }
    final data = await _showGalleryForm(null);
    if (data == null) return;
    data['website_id'] = _selectedWebsiteId;
    try {
      await _api.saveWebGallery(data: data);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal membuat galeri: $e');
    }
  }

  Future<void> _editGallery(LocalRecord rec) async {
    final data = await _showGalleryForm(rec.data);
    if (data == null) return;
    data['website_id'] = rec.data['website_id'] ?? _selectedWebsiteId;
    try {
      await _api.saveWebGallery(id: rec.id, data: data);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal mengubah galeri: $e');
    }
  }

  Future<void> _toggleGallery(LocalRecord rec) async {
    final published = rec.data['is_published'] == true;
    try {
      await _api.setWebGalleryPublished(rec.id, !published);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal mengubah publikasi: $e');
    }
  }

  Future<void> _deleteGallery(LocalRecord rec) async {
    if (!await _confirm('Hapus galeri "${rec.data['title'] ?? ''}"?')) return;
    try {
      await _api.removeWebGallery(rec.id);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal menghapus galeri: $e');
    }
  }

  Future<void> _createProject() async {
    if (_selectedWebsiteId == null) { _snack('Pilih website dulu.'); return; }
    final data = await _showProjectForm(null);
    if (data == null) return;
    data['website_id'] = _selectedWebsiteId;
    try {
      await _api.saveProjectActivity(data: data);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal membuat proyek: $e');
    }
  }

  Future<void> _editProject(LocalRecord rec) async {
    final data = await _showProjectForm(rec.data);
    if (data == null) return;
    data['website_id'] = rec.data['website_id'] ?? _selectedWebsiteId;
    try {
      await _api.saveProjectActivity(id: rec.id, data: data);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal mengubah proyek: $e');
    }
  }

  Future<void> _toggleProject(LocalRecord rec) async {
    final published = rec.data['is_published'] == true;
    try {
      await _api.setProjectActivityPublished(rec.id, !published);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal mengubah publikasi: $e');
    }
  }

  Future<void> _deleteProject(LocalRecord rec) async {
    if (!await _confirm('Hapus proyek "${rec.data['title'] ?? ''}"?')) return;
    try {
      await _api.removeProjectActivity(rec.id);
      await _loadChildren();
    } catch (e) {
      _snack('Gagal menghapus proyek: $e');
    }
  }

  Future<Map<String, dynamic>?> _showProjectForm(Map<String, dynamic>? initial) async {
    final titleCtrl = TextEditingController(text: (initial?['title'] ?? '').toString());
    final descCtrl = TextEditingController(text: (initial?['description'] ?? '').toString());
    final typeCtrl = TextEditingController(text: (initial?['project_type'] ?? 'santunan').toString());
    final colonyCtrl = TextEditingController(text: (initial?['colony_code'] ?? 'canapena').toString());
    final targetCtrl = TextEditingController(text: (initial?['funding_target'] ?? '0').toString());
    final raisedCtrl = TextEditingController(text: (initial?['funding_raised'] ?? '0').toString());
    final analyticCtrl = TextEditingController(text: (initial?['analytic_account'] ?? '').toString());
    final budgetRefCtrl = TextEditingController(text: (initial?['budget_reference'] ?? '').toString());
    final rabCtrl = TextEditingController(text: (initial?['rab_json'] ?? '[]').toString());
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(initial == null ? 'Proyek baru' : 'Ubah proyek'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul proyek')),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Deskripsi'), maxLines: 3),
                TextField(controller: typeCtrl, decoration: const InputDecoration(labelText: 'Jenis (santunan/tpq/lainnya)')),
                TextField(controller: colonyCtrl, decoration: const InputDecoration(labelText: 'Kode koloni')),
                TextField(controller: targetCtrl, decoration: const InputDecoration(labelText: 'Target dana (crowdfunding)')),
                TextField(controller: raisedCtrl, decoration: const InputDecoration(labelText: 'Dana terkumpul')),
                TextField(controller: analyticCtrl, decoration: const InputDecoration(labelText: 'Analytic account (Odoo)')),
                TextField(controller: budgetRefCtrl, decoration: const InputDecoration(labelText: 'Referensi budget (account_budget)')),
                TextField(controller: rabCtrl, decoration: const InputDecoration(labelText: 'RAB (JSON array: [{name,qty,unit_cost}]'), maxLines: 4),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              double parse(String s) => double.tryParse(s.trim()) ?? 0;
              List<dynamic> rab = const [];
              try { rab = jsonDecode(rabCtrl.text.trim().isEmpty ? '[]' : rabCtrl.text.trim()) as List<dynamic>; } catch (_) { rab = const []; }
              // compute budget total
              double total = 0;
              for (final e in rab) {
                  if (e is Map) {
                    final q = (e['qty'] is num) ? (e['qty'] as num).toDouble() : double.tryParse('${e['qty']}') ?? 0;
                    final u = (e['unit_cost'] is num) ? (e['unit_cost'] as num).toDouble() : double.tryParse('${e['unit_cost']}') ?? 0;
                    total += q * u;
                  }
              }
              Navigator.pop(ctx, {
                'title': titleCtrl.text.trim(),
                'description': descCtrl.text.trim(),
                'project_type': typeCtrl.text.trim(),
                'colony_code': colonyCtrl.text.trim(),
                'funding_target': parse(targetCtrl.text),
                'funding_raised': parse(raisedCtrl.text),
                'analytic_account': analyticCtrl.text.trim(),
                'budget_reference': budgetRefCtrl.text.trim(),
                'rab_json': rabCtrl.text.trim(),
                'budget_total': total,
                'status': initial?['status'] ?? 'draft',
                'is_published': initial?['is_published'] == true,
              });
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    titleCtrl.dispose(); descCtrl.dispose(); typeCtrl.dispose(); colonyCtrl.dispose();
    targetCtrl.dispose(); raisedCtrl.dispose(); analyticCtrl.dispose(); budgetRefCtrl.dispose(); rabCtrl.dispose();
    return result;
  }

  Future<Map<String, dynamic>?> _showGalleryForm(Map<String, dynamic>? initial) async {
    final titleCtrl = TextEditingController(text: (initial?['title'] ?? '').toString());
    final imageCtrl = TextEditingController(text: (initial?['image_url'] ?? '').toString());
    final captionCtrl = TextEditingController(text: (initial?['caption'] ?? '').toString());
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(initial == null ? 'Galeri baru' : 'Ubah galeri'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul')),
                TextField(controller: imageCtrl, decoration: const InputDecoration(labelText: 'URL gambar')),
                TextField(controller: captionCtrl, decoration: const InputDecoration(labelText: 'Keterangan'), maxLines: 3),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, {
              'title': titleCtrl.text.trim(),
              'image_url': imageCtrl.text.trim(),
              'caption': captionCtrl.text.trim(),
              'is_published': initial?['is_published'] == true,
            }),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    titleCtrl.dispose(); imageCtrl.dispose(); captionCtrl.dispose();
    return result;
  }

  Future<Map<String, dynamic>?> _showPostForm(Map<String, dynamic>? initial) async {
    final titleCtrl = TextEditingController(text: (initial?['title'] ?? '').toString());
    final subtitleCtrl = TextEditingController(text: (initial?['subtitle'] ?? '').toString());
    final bodyCtrl = TextEditingController(text: (initial?['body_html'] ?? '').toString());
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(initial == null ? 'Artikel baru' : 'Ubah artikel'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul')),
                TextField(controller: subtitleCtrl, decoration: const InputDecoration(labelText: 'Subtitle')),
                TextField(controller: bodyCtrl, decoration: const InputDecoration(labelText: 'Isi (HTML sederhana)'), maxLines: 8),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, {
              'title': titleCtrl.text.trim(),
              'subtitle': subtitleCtrl.text.trim(),
              'body_html': bodyCtrl.text,
              'is_published': initial?['is_published'] == true,
            }),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    titleCtrl.dispose(); subtitleCtrl.dispose(); bodyCtrl.dispose();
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

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedWebsiteId,
                  decoration: const InputDecoration(labelText: 'Website'),
                  items: _websites
                      .map((w) => DropdownMenuItem(value: w.id, child: Text('${w.data['name'] ?? w.id}')))
                      .toList(),
                  onChanged: (v) async {
                    setState(() { _selectedWebsiteId = v; });
                    await _loadChildren();
                  },
                ),
              ),
              const SizedBox(width: 8),
              if (_isAdmin)
                IconButton(
                  tooltip: 'Website baru',
                  onPressed: _createWebsite,
                  icon: const Icon(Icons.add),
                ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _loadWebsites,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        if (_selectedWebsiteId != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (_canWrite && _websites.any((w) => w.id == _selectedWebsiteId))
                  TextButton.icon(
                    onPressed: () => _editWebsite(_websites.firstWhere((w) => w.id == _selectedWebsiteId)),
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Ubah'),
                  ),
                if (_isAdmin && _websites.any((w) => w.id == _selectedWebsiteId))
                  TextButton.icon(
                    onPressed: () => _deleteWebsite(_websites.firstWhere((w) => w.id == _selectedWebsiteId)),
                    icon: const Icon(Icons.delete, size: 16),
                    label: const Text('Hapus'),
                  ),
                const Spacer(),
                Text(user == null ? '' : roleLabel(user.role), style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        if (_selectedWebsite != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Row(
              children: [
                Icon(Icons.public, size: 14, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Koloni ${_selectedWebsite!.data['colony_code'] ?? '-'} · '
                    '${_selectedWebsite!.data['public_url'] ?? _selectedWebsite!.data['domain'] ?? ''}',
                    style: const TextStyle(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        TabBar(controller: _tabs, tabs: const [Tab(text: 'Halaman'), Tab(text: 'Artikel'), Tab(text: 'Galeri'), Tab(text: 'Proyek')]),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _buildList(_pages, _createPage, _editPage, _togglePage, _deletePage, 'Halaman'),
              _buildList(_posts, _createPost, _editPost, _togglePost, _deletePost, 'Artikel'),
              _buildList(_galleries, _createGallery, _editGallery, _toggleGallery, _deleteGallery, 'Galeri'),
              _buildList(_projects, _createProject, _editProject, _toggleProject, _deleteProject, 'Proyek'),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
      ],
    );
  }

  Widget _buildList(
    List<LocalRecord> items,
    Future<void> Function() onCreate,
    Future<void> Function(LocalRecord) onEdit,
    Future<void> Function(LocalRecord) onToggle,
    Future<void> Function(LocalRecord) onDelete,
    String label,
  ) {
    return Stack(
      children: [
        if (items.isEmpty)
          Center(child: Text('Belum ada $label.'))
        else
          ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (ctx, i) {
              final rec = items[i];
              final published = rec.data['is_published'] == true;
              return Card(
                child: ListTile(
                  title: Text('${rec.data['title'] ?? '(tanpa judul)'}'),
                  subtitle: Text(
                    '${rec.data['summary'] ?? rec.data['subtitle'] ?? ''}\nStatus: ${published ? 'Terbit' : 'Draf'} · ${rec.dirty ? 'belum sinkron' : 'sinkron'}',
                  ),
                  isThreeLine: true,
                  trailing: _canWrite
                      ? PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') onEdit(rec);
                            if (v == 'toggle') onToggle(rec);
                            if (v == 'delete') onDelete(rec);
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'edit', child: Text('Ubah')),
                            PopupMenuItem(value: 'toggle', child: Text(published ? 'Batalkan publikasi' : 'Terbitkan')),
                            const PopupMenuItem(value: 'delete', child: Text('Hapus')),
                          ],
                        )
                      : null,
                ),
              );
            },
          ),
        if (_canWrite && _selectedWebsiteId != null)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              onPressed: onCreate,
              child: const Icon(Icons.add),
            ),
          ),
      ],
    );
  }
}