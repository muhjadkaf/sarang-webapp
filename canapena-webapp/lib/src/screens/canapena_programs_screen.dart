import 'package:flutter/material.dart';

import '../api/local_api.dart';
import '../api/models.dart';
import '../app.dart';
import '../format.dart';

/// Layar Program & Campaign Canapena — data live dari worker (artikel, galeri, proyek).
class CanapenaProgramsScreen extends StatefulWidget {
  const CanapenaProgramsScreen({super.key});

  @override
  State<CanapenaProgramsScreen> createState() => _CanapenaProgramsScreenState();
}

class _CanapenaProgramsScreenState extends State<CanapenaProgramsScreen> {
  LocalApi? _apiRef;
  LocalApi get _api => _apiRef ??= AppScope.of(context).api;
  bool _started = false;

  bool _loading = true;
  String? _error;
  List<LocalRecord> _posts = const [];
  List<LocalRecord> _galleries = const [];
  List<LocalRecord> _projects = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apiRef = AppScope.of(context).api;
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final posts = await _api.blogPosts();
      final galleries = await _api.webGalleries();
      final projects = await _api.projectActivities();
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _galleries = galleries;
        _projects = projects;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (_loading) return const Center(child: CircularProgressIndicator());

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Program & Campaign',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Data live dari cermin D1 / Odoo.',
              style: TextStyle(color: scheme.onSurfaceVariant)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: scheme.error)),
            ),
          const SizedBox(height: 12),
          if (_projects.isNotEmpty) ...[
            Text('Proyek & Program',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final p in _projects)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text('${p.data['title'] ?? '(tanpa judul)'}'),
                  subtitle: Text(
                    '${p.data['description'] ?? p.data['summary'] ?? ''}\n'
                    'Status: ${p.data['status'] ?? '-'} · ${p.dirty ? 'belum sinkron' : 'sinkron'}',
                  ),
                  isThreeLine: true,
                ),
              ),
            const SizedBox(height: 12),
          ],
          if (_posts.isNotEmpty) ...[
            Text('Artikel Koloni',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final post in _posts)
              Card(
                child: ListTile(
                  title: Text('${post.data['title'] ?? '(tanpa judul)'}'),
                  subtitle: Text('${post.data['subtitle'] ?? post.data['summary'] ?? ''}'),
                ),
              ),
            const SizedBox(height: 12),
          ],
          if (_galleries.isNotEmpty) ...[
            Text('Dokumentasi',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final g in _galleries)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Center(
                        child: Text('${g.data['title'] ?? g.data['caption'] ?? '-'}',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (_projects.isEmpty && _posts.isEmpty && _galleries.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(child: Text('Belum ada data program. Sinkronkan Odoo dulu.')),
            ),
        ],
      ),
    );
  }
}