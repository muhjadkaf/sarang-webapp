import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../screens/home_shell.dart';
import 'kitabisa_style.dart';
import 'project_plan_editor_screen.dart';

class _FieldSpec {
  const _FieldSpec(this.key, this.label, {this.multiline = false, this.number = false, this.hint = ''});

  final String key;
  final String label;
  final bool multiline;
  final bool number;
  final String hint;
}

/// Kelola konten publik — hanya untuk ratu & admin.
class ManageContentScreen extends StatefulWidget {
  const ManageContentScreen({super.key});

  @override
  State<ManageContentScreen> createState() => _ManageContentScreenState();
}

class _ManageContentScreenState extends State<ManageContentScreen> {
  final List<TextEditingController> _controllers = [];

  bool _started = false;
  bool _loading = true;
  String? _error;
  List<LocalRecord> _programs = const [];
  List<LocalRecord> _articles = const [];
  List<LocalRecord> _galleries = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = AppScope.of(context).api;
      final result = await Future.wait([
        api.projectActivities(),
        api.blogPosts(),
        api.webGalleries(),
      ]);
      if (!mounted) return;
      setState(() {
        _programs = result[0];
        _articles = result[1];
        _galleries = result[2];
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
        _error = 'Gagal memuat konten: $error';
        _loading = false;
      });
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  double _parseAmount(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(digits) ?? 0;
  }

  String _slugify(String raw) {
    final value = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return value.isEmpty ? 'program-${DateTime.now().millisecondsSinceEpoch}' : value;
  }

  Future<Map<String, dynamic>?> _showEditor({
    required String title,
    required List<_FieldSpec> fields,
    Map<String, dynamic> initial = const {},
  }) {
    final controllers = <String, TextEditingController>{};
    for (final field in fields) {
      final controller = TextEditingController(text: '${initial[field.key] ?? ''}');
      controllers[field.key] = controller;
      _controllers.add(controller);
    }
    var published = initial['is_published'] == true;

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final field in fields)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextField(
                        controller: controllers[field.key],
                        minLines: field.multiline ? 3 : 1,
                        maxLines: field.multiline ? 8 : 1,
                        keyboardType: field.number ? TextInputType.number : TextInputType.text,
                        decoration: InputDecoration(
                          labelText: field.label,
                          hintText: field.hint.isEmpty ? null : field.hint,
                        ),
                      ),
                    ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: published,
                    onChanged: (value) => setDialogState(() => published = value),
                    title: const Text('Tampilkan di situs publik'),
                    subtitle: const Text('Pengunjung hanya melihat konten yang dipublikasikan.'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final values = <String, dynamic>{
                  for (final field in fields) field.key: controllers[field.key]!.text,
                  'is_published': published,
                };
                Navigator.of(dialogContext).pop(values);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProgram([LocalRecord? record]) async {
    final fields = const [
      _FieldSpec('title', 'Judul program'),
      _FieldSpec('description', 'Deskripsi program', multiline: true),
      _FieldSpec('project_type', 'Kategori', hint: 'Sosial, Pendidikan, Kesehatan, Keagamaan'),
      _FieldSpec('funding_target', 'Target donasi (Rp)', number: true, hint: 'contoh: 5000000'),
      _FieldSpec('cover_image_url', 'URL gambar sampul', hint: 'https://… (opsional)'),
    ];
    final values = await _showEditor(
      title: record == null ? 'Tambah program' : 'Ubah program',
      fields: fields,
      initial: record?.data ?? const {},
    );
    if (values == null) return;
    final title = '${values['title'] ?? ''}'.trim();
    if (title.isEmpty) {
      _toast('Judul program wajib diisi.');
      return;
    }
    try {
      await AppScope.of(context).api.saveProjectActivity(
        id: record?.id,
        data: {
          if (record != null) ...record.data,
          'title': title,
          'description': '${values['description'] ?? ''}'.trim(),
          'project_type': '${values['project_type'] ?? ''}'.trim(),
          'funding_target': _parseAmount('${values['funding_target'] ?? ''}'),
          'cover_image_url': '${values['cover_image_url'] ?? ''}'.trim(),
          'is_published': values['is_published'] == true,
          'colony_code': '${record?.data['colony_code'] ?? 'CANAPENA'}',
          'slug': '${record?.data['slug'] ?? _slugify(title)}',
        },
      );
      await _load();
      _toast('Program disimpan.');
    } on ApiProblem catch (problem) {
      _toast(problem.message);
    } catch (error) {
      _toast('Gagal menyimpan: $error');
    }
  }

  Future<void> _openPlan(LocalRecord record) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => ProjectPlanEditorScreen(record: record)),
    );
    if (changed == true) await _load();
  }

  Future<void> _saveArticle([LocalRecord? record]) async {
    final fields = const [
      _FieldSpec('title', 'Judul artikel'),
      _FieldSpec('subtitle', 'Ringkasan singkat'),
      _FieldSpec('content', 'Isi artikel', multiline: true),
    ];
    final values = await _showEditor(
      title: record == null ? 'Tambah artikel' : 'Ubah artikel',
      fields: fields,
      initial: record?.data ?? const {},
    );
    if (values == null) return;
    final title = '${values['title'] ?? ''}'.trim();
    if (title.isEmpty) {
      _toast('Judul artikel wajib diisi.');
      return;
    }
    try {
      await AppScope.of(context).api.saveBlogPost(
        id: record?.id,
        data: {
          if (record != null) ...record.data,
          'title': title,
          'subtitle': '${values['subtitle'] ?? ''}'.trim(),
          'content': '${values['content'] ?? ''}'.trim(),
          'is_published': values['is_published'] == true,
        },
      );
      await _load();
      _toast('Artikel disimpan.');
    } on ApiProblem catch (problem) {
      _toast(problem.message);
    } catch (error) {
      _toast('Gagal menyimpan: $error');
    }
  }

  Future<void> _saveGallery([LocalRecord? record]) async {
    final fields = const [
      _FieldSpec('title', 'Judul foto / album'),
      _FieldSpec('description', 'Keterangan', multiline: true),
      _FieldSpec('image_url', 'URL gambar', hint: 'https://…'),
    ];
    final values = await _showEditor(
      title: record == null ? 'Tambah galeri' : 'Ubah galeri',
      fields: fields,
      initial: record?.data ?? const {},
    );
    if (values == null) return;
    final title = '${values['title'] ?? ''}'.trim();
    if (title.isEmpty) {
      _toast('Judul galeri wajib diisi.');
      return;
    }
    try {
      await AppScope.of(context).api.saveWebGallery(
        id: record?.id,
        data: {
          if (record != null) ...record.data,
          'title': title,
          'description': '${values['description'] ?? ''}'.trim(),
          'image_url': '${values['image_url'] ?? ''}'.trim(),
          'is_published': values['is_published'] == true,
        },
      );
      await _load();
      _toast('Galeri disimpan.');
    } on ApiProblem catch (problem) {
      _toast(problem.message);
    } catch (error) {
      _toast('Gagal menyimpan: $error');
    }
  }

  Future<void> _delete({
    required String label,
    required Future<void> Function() action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus $label?'),
        content: Text('$label akan dihapus dari situs. Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC62828)),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await action();
      await _load();
      _toast('$label dihapus.');
    } on ApiProblem catch (problem) {
      _toast(problem.message);
    } catch (error) {
      _toast('Gagal menghapus: $error');
    }
  }

  Future<void> _toggle({
    required LocalRecord record,
    required Future<LocalRecord> Function(String id, bool published) action,
  }) async {
    try {
      final published = record.data['is_published'] == true;
      await action(record.id, !published);
      await _load();
      _toast(published ? 'Konten disembunyikan dari publik.' : 'Konten dipublikasikan.');
    } on ApiProblem catch (problem) {
      _toast(problem.message);
    } catch (error) {
      _toast('Gagal mengubah status: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditor = AppScope.of(context).user?.role == 'ratu' || AppScope.of(context).user?.role == 'admin';
    if (!isEditor) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Menu kelola hanya tersedia untuk ratu koloni dan admin.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kMuted),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: kAmber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.edit_note, color: Color(0xFF9A6700)),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kelola Konten',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kInk),
                          ),
                          Text(
                            'Khusus ratu koloni & admin — perubahan langsung tampil di situs.',
                            style: TextStyle(fontSize: 11.5, color: kMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const HomeShell()),
                      ),
                      icon: const Icon(Icons.dashboard_outlined, size: 18),
                      label: const Text('Ruang Kerja'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Material(
            color: Colors.white,
            child: const TabBar(
              labelColor: kBlue,
              unselectedLabelColor: kMuted,
              indicatorColor: kBlue,
              tabs: [
                Tab(icon: Icon(Icons.campaign_outlined, size: 18), text: 'Program'),
                Tab(icon: Icon(Icons.article_outlined, size: 18), text: 'Artikel'),
                Tab(icon: Icon(Icons.photo_library_outlined, size: 18), text: 'Galeri'),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton.tonal(onPressed: _load, child: const Text('Coba lagi')),
                          ],
                        ),
                      )
                    : TabBarView(
                        children: [
                          _buildPrograms(),
                          _buildArticles(),
                          _buildGalleries(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrograms() {
    return _ContentList(
      emptyMessage: 'Belum ada program. Tambahkan program pertama untuk tampil di beranda publik.',
      addLabel: 'Tambah program',
      onAdd: () => _saveProgram(),
      onRefresh: _load,
      items: _programs,
      onEdit: _saveProgram,
      onPlan: _openPlan,
      onDelete: (record) => _delete(
        label: 'Program',
        action: () => AppScope.of(context).api.removeProjectActivity(record.id),
      ),
      onToggle: (record) => _toggle(
        record: record,
        action: (id, published) => AppScope.of(context).api.setProjectActivityPublished(id, published),
      ),
      subtitleFor: (record) {
        final category = recordText(record.data, 'project_type');
        final target = recordNumber(record.data, 'funding_target');
        return [
          if (category.isNotEmpty) category,
          if (target != null && target > 0) 'Target ${rupiah(target)}',
        ].join(' · ');
      },
      icon: Icons.campaign_outlined,
    );
  }

  Widget _buildArticles() {
    return _ContentList(
      emptyMessage: 'Belum ada artikel. Tulis kabar terbaru program untuk pengunjung.',
      addLabel: 'Tambah artikel',
      onAdd: () => _saveArticle(),
      onRefresh: _load,
      items: _articles,
      onEdit: _saveArticle,
      onDelete: (record) => _delete(
        label: 'Artikel',
        action: () => AppScope.of(context).api.removeBlogPost(record.id),
      ),
      onToggle: (record) => _toggle(
        record: record,
        action: (id, published) => AppScope.of(context).api.setBlogPostPublished(id, published),
      ),
      subtitleFor: (record) => recordText(record.data, 'subtitle'),
      icon: Icons.article_outlined,
    );
  }

  Widget _buildGalleries() {
    return _ContentList(
      emptyMessage: 'Belum ada galeri. Unggah tautan foto dokumentasi kegiatan.',
      addLabel: 'Tambah galeri',
      onAdd: () => _saveGallery(),
      onRefresh: _load,
      items: _galleries,
      onEdit: _saveGallery,
      onDelete: (record) => _delete(
        label: 'Galeri',
        action: () => AppScope.of(context).api.removeWebGallery(record.id),
      ),
      onToggle: (record) => _toggle(
        record: record,
        action: (id, published) => AppScope.of(context).api.setWebGalleryPublished(id, published),
      ),
      subtitleFor: (record) => recordText(record.data, 'description'),
      icon: Icons.photo_library_outlined,
    );
  }
}

class _ContentList extends StatelessWidget {
  const _ContentList({
    required this.emptyMessage,
    required this.addLabel,
    required this.onAdd,
    required this.onRefresh,
    required this.items,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
    required this.subtitleFor,
    required this.icon,
    this.onPlan,
  });

  final String emptyMessage;
  final String addLabel;
  final VoidCallback onAdd;
  final Future<void> Function() onRefresh;
  final List<LocalRecord> items;
  final Future<void> Function(LocalRecord record) onEdit;
  final Future<void> Function(LocalRecord record)? onPlan;
  final Future<void> Function(LocalRecord record) onDelete;
  final Future<void> Function(LocalRecord record) onToggle;
  final String Function(LocalRecord record) subtitleFor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${items.length} konten',
                          style: const TextStyle(fontSize: 12.5, color: kMuted),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: onAdd,
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(addLabel),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (items.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(icon, size: 36, color: kMuted),
                            const SizedBox(height: 10),
                            Text(
                              emptyMessage,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12.5, color: kMuted, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    for (final record in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ContentTile(
                          record: record,
                          subtitle: subtitleFor(record),
                          icon: icon,
                          onEdit: () => onEdit(record),
                          onPlan: onPlan == null ? null : () => onPlan!(record),
                          onDelete: () => onDelete(record),
                          onToggle: () => onToggle(record),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContentTile extends StatelessWidget {
  const _ContentTile({
    required this.record,
    required this.subtitle,
    required this.icon,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
    this.onPlan,
  });

  final LocalRecord record;
  final String subtitle;
  final IconData icon;
  final VoidCallback onEdit;
  final VoidCallback? onPlan;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final published = record.data['is_published'] == true;
    final title = recordText(record.data, 'title').isEmpty
        ? recordText(record.data, 'name')
        : recordText(record.data, 'title');
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: kBlue.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: kBlue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title.isEmpty ? 'Tanpa judul' : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: kInk),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: kMuted),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: published
                              ? kGreen.withValues(alpha: 0.12)
                              : const Color(0xFFF2F4F8),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          published ? 'Tayang' : 'Draf',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: published ? kGreen : kMuted,
                          ),
                        ),
                      ),
                      if (record.dirty) ...[
                        const SizedBox(width: 6),
                        const Text(
                          'Belum sinkron',
                          style: TextStyle(fontSize: 10.5, color: kAmber),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: published ? 'Sembunyikan dari publik' : 'Publikasikan',
              onPressed: onToggle,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                published ? Icons.visibility : Icons.visibility_off,
                size: 19,
                color: published ? kGreen : kMuted,
              ),
            ),
            if (onPlan != null)
              IconButton(
                tooltip: 'Rencana, RAB & milestone',
                onPressed: onPlan,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.account_tree_outlined, size: 19, color: kGreen),
              ),
            IconButton(
              tooltip: 'Ubah',
              onPressed: onEdit,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 19, color: kBlue),
            ),
            IconButton(
              tooltip: 'Hapus',
              onPressed: onDelete,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline, size: 19, color: Color(0xFFC62828)),
            ),
          ],
        ),
      ),
    );
  }
}
