import 'package:flutter/material.dart';

import '../app.dart';
import '../api/models.dart';

class TheaterDetailScreen extends StatefulWidget {
  const TheaterDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  State<TheaterDetailScreen> createState() => _TheaterDetailScreenState();
}

class _TheaterDetailScreenState extends State<TheaterDetailScreen> {
  bool _loading = true;
  String? _error;
  Theater? _theater;
  List<dynamic> _scenes = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final client = AppScope.of(context).client;
      final detail = await client.theaterDetail(widget.slug);
      final scenes = await client.theaterScenes(widget.slug);
      if (!mounted) return;
      setState(() {
        _theater = Theater.fromJson(detail);
        _scenes = scenes;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  Future<void> _live(String action) async {
    try {
      await AppScope.of(context).client.theaterLive(widget.slug, {'action': action});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Aksi "$action" dikirim.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theater = _theater;
    return Scaffold(
      appBar: AppBar(title: Text(theater?.name ?? widget.slug)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: const Text('Muat ulang')),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.theater_comedy_outlined),
                        title: Text(theater!.name.isEmpty ? theater.slug : theater.name),
                        subtitle: Text(theater.slug),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('Aksi live', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final action in (theater.actions.isEmpty ? const ['start', 'stop'] : theater.actions))
                          FilledButton(
                            onPressed: () => _live(action),
                            child: Text(action),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Adegan', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (_scenes.isEmpty)
                      const Text('Belum ada adegan.')
                    else
                      for (final scene in _scenes)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.movie_outlined),
                            title: Text('${(scene is Map ? scene['name'] ?? scene['id'] : scene)}'),
                            subtitle: Text('${(scene is Map ? scene['id'] : '')}'),
                          ),
                        ),
                  ],
                ),
    );
  }
}