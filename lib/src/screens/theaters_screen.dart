import 'package:flutter/material.dart';

import '../app.dart';
import '../api/models.dart';
import 'live_console_screen.dart';
import 'theater_detail_screen.dart';
import 'theater_stage_screen.dart';

class TheatersScreen extends StatefulWidget {
  const TheatersScreen({super.key});

  @override
  State<TheatersScreen> createState() => _TheatersScreenState();
}

class _TheatersScreenState extends State<TheatersScreen> {
  bool _loading = true;
  String? _error;
  List<Theater> _items = const [];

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
      final items = await AppScope.of(context).client.theaters();
      if (!mounted) return;
      setState(() {
        _items = items;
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

  Future<void> _live(Theater theater, String action) async {
    try {
      await AppScope.of(context).client.theaterLive(theater.slug, {'action': action});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Aksi "$action" dikirim ke ${theater.name}.')),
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
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Muat ulang')),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(child: Text('Belum ada teater di koloni ini.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LiveConsoleScreen()),
            ),
            icon: const Icon(Icons.monitor_heart_outlined),
            label: const Text('Buka Live Console (host monitoring)'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TheaterStageScreen()),
            ),
            icon: const Icon(Icons.view_in_ar_outlined),
            label: const Text('Buka Teater 3D Terintegrasi'),
          ),
          const SizedBox(height: 12),
          ..._items.map((theater) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.theater_comedy_outlined),
                    title: Text(theater.name.isEmpty ? theater.slug : theater.name),
                    subtitle: Text(theater.slug),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TheaterDetailScreen(slug: theater.slug),
                      ),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) => _live(theater, value),
                      itemBuilder: (context) => [
                        for (final action in (theater.actions.isEmpty ? const ['start', 'stop'] : theater.actions))
                          PopupMenuItem(value: action, child: Text(action)),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}