import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/public_content_api.dart';
import '../app.dart';
import '../format.dart';
import '../screens/canapena_community_screen.dart';
import '../screens/login_screen.dart';
import 'kitabisa_style.dart';
import 'live_updates.dart';

/// Tab **Komunitas** situs publik.
///
/// Ruang komunikasi komunitas Canapena:
/// - Chat komunitas (D1 + LiveHub, real-time) untuk ratu/pengurus dan anggota.
/// - Odoo Discuss (iframe /web) saat Odoo menyala, untuk diskusi kerja.
/// - LiveKit untuk panggilan video/audio.
class PublicCommunityScreen extends StatefulWidget {
  const PublicCommunityScreen({super.key});

  @override
  State<PublicCommunityScreen> createState() => _PublicCommunityScreenState();
}

class _PublicCommunityScreenState extends State<PublicCommunityScreen> {
  static const _viewType = 'canapena-community-discuss';

  final PublicContentApi _api = PublicContentApi();
  final TextEditingController _post = TextEditingController();

  LiveUpdates? _live;
  bool _checking = true;
  bool _online = false;
  bool _sending = false;
  bool _showDiscuss = false;
  String? _error;
  List<Map<String, dynamic>> _posts = const [];
  String _livekitUrl = '';
  String _iframeUrl = '';

  @override
  void initState() {
    super.initState();
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = html.IFrameElement()
        ..src = _iframeUrl
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%';
      iframe.setAttribute('allow', 'camera; microphone; autoplay; clipboard-write; fullscreen');
      iframe.setAttribute('allowfullscreen', 'true');
      return iframe;
    });
    _live = LiveUpdates(
      channel: 'community',
      path: '/api/community/live',
      onEvent: _onLiveEvent,
      onState: _onLiveState,
    )..connect();
    _loadPrefs();
    _loadStatus();
  }

  @override
  void dispose() {
    _live?.close();
    _api.close();
    _post.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = (prefs.getString('canapena.livekit.url') ?? '').trim();
    if (!mounted || saved.isEmpty) return;
    setState(() => _livekitUrl = saved);
  }

  void _onLiveEvent(Map<String, dynamic> event) {
    if (event['type'] != 'community') return;
    final raw = event['posts'];
    if (raw is! List) return;
    final posts = raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
    if (!mounted) return;
    setState(() => _posts = posts);
  }

  void _onLiveState(LiveState state) {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _loadStatus() async {
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final body = await _api.communityStatus();
      if (!mounted) return;
      final raw = body['posts'];
      final posts = raw is List
          ? raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
          : <Map<String, dynamic>>[];
      final online = body['odoo_online'] == true;
      final serverLivekit = '${body['livekit_url'] ?? ''}'.trim();
      setState(() {
        _online = online;
        _posts = posts;
        if (serverLivekit.isNotEmpty) _livekitUrl = serverLivekit;
        _iframeUrl = online ? '${html.window.location.origin}/web#action=mail.action_discuss' : '';
        _checking = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memeriksa server komunitas: $error';
        _checking = false;
      });
    }
  }

  String _roleLabel(String? role) {
    switch ((role ?? '').toLowerCase()) {
      case 'ratu':
        return 'Ratu';
      case 'admin':
      case 'pengurus':
        return 'Pengurus';
      case 'steward':
        return 'Pengurus';
      case 'member':
      case 'anggota':
        return 'Anggota';
      default:
        return '';
    }
  }

  Color _roleColor(String? role) {
    switch ((role ?? '').toLowerCase()) {
      case 'ratu':
        return const Color(0xFF8A5A00);
      case 'admin':
      case 'pengurus':
      case 'steward':
        return kBlue;
      case 'member':
      case 'anggota':
        return kGreen;
      default:
        return kMuted;
    }
  }

  Future<void> _send() async {
    final text = _post.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (text.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Tulis pesan dulu.')));
      return;
    }
    final user = AppScope.of(context).user;
    final author = user?.displayName ?? '';
    final role = user?.role ?? 'member';
    setState(() => _sending = true);
    try {
      await AppScope.of(context).saveRecord('komunitas', data: {
        'name': text.length > 60 ? '${text.substring(0, 60)}...' : text,
        'description': text,
        'author': author,
        'role': role,
        'author_role': role,
        'status': 'baru',
        'updated': DateTime.now().toIso8601String(),
      });
      _post.clear();
      await _loadStatus();
      messenger.showSnackBar(const SnackBar(content: Text('Pesan terkirim ke komunitas.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengirim pesan: $error')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openLogin() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openLiveKit() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final data = await _api.livekitToken();
      final serverUrl = '${data['server_url'] ?? _livekitUrl}'.trim();
      final token = '${data['token'] ?? ''}'.trim();
      if (serverUrl.isEmpty || token.isEmpty) {
        throw Exception('Token LiveKit tidak diterbitkan server.');
      }
      final meetUrl = Uri.https('meet.livekit.io', '/custom', {
        'liveKitUrl': serverUrl,
        'token': token,
      });
      html.window.open(meetUrl.toString(), '_blank');
      return;
    } catch (error) {
      final fallback = _livekitUrl.trim();
      if (fallback.isNotEmpty) {
        html.window.open(fallback, '_blank');
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text('Ruang video belum siap: $error')),
      );
    }
  }

  void _openDiscussTab() {
    html.window.open('${html.window.location.origin}/web#action=mail.action_discuss', '_blank');
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).user;
    final signedIn = user != null;
    final role = (user?.role ?? '').toLowerCase();
    final canUseDiscuss = _online && (role == 'ratu' || role == 'admin' || role == 'pengurus' || role == 'steward');
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Komunitas Canapena',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kInk),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ruang komunikasi ratu, pengurus, dan anggota. Gunakan chat komunitas untuk pesan harian, '
                    'Odoo Discuss untuk diskusi kerja, dan LiveKit untuk telepon/video.',
                    style: TextStyle(fontSize: 13, color: kMuted, height: 1.6),
                  ),
                  const SizedBox(height: 16),
                  _statusCard(),
                  const SizedBox(height: 16),
                  if (_checking)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    if (_error != null) ...[
                      _errorCard(),
                      const SizedBox(height: 16),
                    ],
                    _chatCard(signedIn),
                    const SizedBox(height: 16),
                    _actionsCard(signedIn, canUseDiscuss),
                    if (_online && _showDiscuss && signedIn) ...[
                      const SizedBox(height: 16),
                      _discussCard(),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusCard() {
    final live = _live?.state == LiveState.live;
    final color = _online ? kGreen : kAmber;
    final label = _checking
        ? 'Memeriksa server...'
        : _online
            ? 'Odoo aktif — Discuss & sinkron tersedia'
            : 'Odoo tidak aktif — chat tetap jalan (salinan D1)';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
                const SizedBox(height: 2),
                Text(
                  live
                      ? 'Kanal live tersambung. Pesan baru tampil tanpa muat ulang.'
                      : 'Menyambung kanal live... pesan tetap tampil dari salinan terakhir.',
                  style: const TextStyle(fontSize: 11.5, color: kMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: _checking ? null : _loadStatus,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Periksa'),
          ),
        ],
      ),
    );
  }

  Widget _errorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kAmber.withValues(alpha: 0.5)),
      ),
      child: Text(_error!, style: const TextStyle(fontSize: 12.5, color: kInk, height: 1.5)),
    );
  }

  Widget _chatCard(bool signedIn) {
    return _panel(
      title: 'Chat komunitas',
      body: 'Ratu/pengurus dan anggota bisa saling bertukar pesan di sini. Pesan tersimpan dan tampil real-time.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (signedIn) ...[
            TextField(
              controller: _post,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Tulis pesan untuk komunitas...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send, size: 16),
                label: const Text('Kirim pesan'),
              ),
            ),
            const SizedBox(height: 16),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kBorder),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Masuk untuk ikut chat dengan ratu/pengurus dan anggota lain.',
                      style: TextStyle(fontSize: 12, color: kMuted),
                    ),
                  ),
                  TextButton(onPressed: _openLogin, child: const Text('Masuk')),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_posts.isEmpty)
            const Text(
              'Belum ada pesan. Mulai percakapan komunitas.',
              style: TextStyle(fontSize: 12.5, color: kMuted, height: 1.5),
            )
          else
            for (final post in _posts) _postTile(post),
        ],
      ),
    );
  }

  Widget _postTile(Map<String, dynamic> post) {
    final updated = DateTime.tryParse('${post['updated'] ?? ''}');
    final author = '${post['author'] ?? ''}'.trim();
    final title = '${post['title'] ?? ''}'.trim();
    final body = '${post['body'] ?? ''}'.trim();
    final role = '${post['role'] ?? ''}'.trim();
    final roleLabel = _roleLabel(role);
    final roleColor = _roleColor(role);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: roleColor.withValues(alpha: 0.12),
                foregroundColor: roleColor,
                child: Text(
                  author.isEmpty ? '?' : author.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      author.isEmpty ? 'Anggota komunitas' : author,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    if (roleLabel.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: roleColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: roleColor.withValues(alpha: 0.25)),
                        ),
                        child: Text(roleLabel, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: roleColor)),
                      ),
                  ],
                ),
              ),
              Text(formatRelative(updated), style: const TextStyle(fontSize: 10.5, color: kMuted)),
            ],
          ),
          if (title.isNotEmpty && title != body) ...[
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
          ],
          if (body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(body, style: const TextStyle(fontSize: 12.5, color: kMuted, height: 1.55)),
          ],
        ],
      ),
    );
  }

  Widget _actionsCard(bool signedIn, bool canUseDiscuss) {
    return _panel(
      title: 'Discuss & Telepon',
      body: 'Odoo Discuss dipakai untuk diskusi kerja ratu/pengurus. LiveKit dipakai untuk telepon/video komunitas.',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          FilledButton.icon(
            onPressed: _openLiveKit,
            icon: const Icon(Icons.videocam_outlined, size: 18),
            label: const Text('Telepon / Video (LiveKit)'),
          ),
          if (_online)
            OutlinedButton.icon(
              onPressed: signedIn
                  ? () => setState(() => _showDiscuss = !_showDiscuss)
                  : _openLogin,
              icon: const Icon(Icons.forum_outlined, size: 18),
              label: Text(_showDiscuss ? 'Sembunyikan Discuss' : 'Buka Odoo Discuss'),
            ),
          if (_online)
            OutlinedButton.icon(
              onPressed: _openDiscussTab,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Discuss di tab baru'),
            ),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CanapenaCommunityScreen()),
            ),
            icon: const Icon(Icons.groups_outlined, size: 18),
            label: const Text('Komunitas lengkap'),
          ),
          if (!signedIn)
            TextButton(onPressed: _openLogin, child: const Text('Masuk')),
        ],
      ),
    );
  }

  Widget _discussCard() {
    return _panel(
      title: 'Odoo Discuss',
      body: 'Panel Discuss Sarang Semut. Ratu/pengurus dapat memakai ini untuk diskusi internal dan koordinasi.',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 620,
          child: HtmlElementView(viewType: _viewType, key: ValueKey(_iframeUrl)),
        ),
      ),
    );
  }

  Widget _panel({required String title, required String body, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 12, color: kMuted, height: 1.55)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
