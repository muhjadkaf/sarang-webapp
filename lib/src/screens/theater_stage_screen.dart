// ignore: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';

class TheaterStageScreen extends StatefulWidget {
  const TheaterStageScreen({super.key, this.initialMode = 'theater'});

  final String initialMode;

  @override
  State<TheaterStageScreen> createState() => _TheaterStageScreenState();
}

class _TheaterStageScreenState extends State<TheaterStageScreen> {
  static int _counter = 0;
  static final Map<String, html.IFrameElement> _frames =
      <String, html.IFrameElement>{};

  late final String _viewType = 'theater-stage-${_counter++}';
  late String _mode = widget.initialMode;
  TheaterLiveSession? _session;
  Timer? _timer;
  List<LocalRecord> _templates = const [];

  @override
  void initState() {
    super.initState();
    _loadTemplates();
    final iframe = html.IFrameElement()
      ..src = _urlFor(_mode)
      ..style.border = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..allow = 'fullscreen; clipboard-read; clipboard-write';
    _frames[_viewType] = iframe;
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => iframe,
    );
    _loadSession();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _loadSession());
  }

  Future<void> _loadTemplates() async {
    try {
      final templates = await AppScope.of(
        context,
      ).loadRecords('theater_editor');
      if (!mounted) return;
      setState(() => _templates = templates);
    } catch (_) {}
  }

  Future<void> _loadSession() async {
    try {
      final result = await AppScope.of(
        context,
      ).api.getJson('/api/theater/sessions/current?channel=live');
      final raw = result['session'];
      if (!mounted) return;
      setState(() {
        _session = raw is Map
            ? TheaterLiveSession.fromJson(Map<String, dynamic>.from(raw))
            : null;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _frames.remove(_viewType);
    super.dispose();
  }

  String _urlFor(String mode) {
    switch (mode) {
      case 'editor':
        return '/theater/?controls=1';
      case 'console':
        return '/theater/console.html';
      case 'theater':
      default:
        return '/theater/';
    }
  }

  void _setMode(String mode) {
    setState(() => _mode = mode);
    _frames[_viewType]?.src = _urlFor(mode);
  }

  Future<void> _openExternal() async {
    final uri = Uri.base.resolve(_urlFor(_mode));
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teater 3D Terintegrasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              final frame = _frames[_viewType];
              final src = frame?.src;
              if (frame != null && src != null) frame.src = src;
            },
          ),
          IconButton(
            tooltip: 'Buka di tab baru',
            icon: const Icon(Icons.open_in_new),
            onPressed: _openExternal,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Text(
              'Sesi: ${_session?.id ?? '-'} · ${_session?.state ?? '-'} · Host: ${_session?.hostStatus ?? '-'} · Produk: ${_session?.currentProduct?['name'] ?? '-'} · Gift: ${_session?.giftCount ?? 0} · Diamond: ${_session?.diamondCount ?? 0}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (_templates.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('Template tersimpan (${_templates.length})'),
                subtitle: Text(
                  _templates.map((record) => record.title).join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                children: [
                  for (final record in _templates)
                    ListTile(
                      dense: true,
                      title: Text(record.title),
                      subtitle: Text(
                        [
                          recordText(record.data, 'description'),
                          statusLabel(recordText(record.data, 'status')),
                        ].join(' · '),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'theater',
                  label: Text('Teater'),
                  icon: Icon(Icons.theater_comedy_outlined),
                ),
                ButtonSegment(
                  value: 'editor',
                  label: Text('Editor'),
                  icon: Icon(Icons.tune),
                ),
                ButtonSegment(
                  value: 'console',
                  label: Text('Console'),
                  icon: Icon(Icons.monitor_heart_outlined),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) _setMode(selection.first);
              },
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: HtmlElementView(viewType: _viewType),
            ),
          ),
        ],
      ),
    );
  }
}
