import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

/// Status koneksi live: sedang menyambung, tersambung, atau jatuh ke salinan D1.
enum LiveState { connecting, live, offline }

typedef LiveEventHandler = void Function(Map<String, dynamic> event);
typedef LiveStateHandler = void Function(LiveState state);

/// Klien push WebSocket untuk halaman publik.
///
/// Server mengirim `hello` saat tersambung lalu meneruskan setiap perubahan
/// (program atau kabar komunitas) tanpa perlu polling. Bila koneksi putus,
/// klien menyambung ulang dengan jeda bertingkat dan memberi tahu pemanggil
/// lewat [onState] agar halaman bisa menandai mode D1.
class LiveUpdates {
  LiveUpdates({
    required this.channel,
    required this.onEvent,
    this.onState,
    this.path = '/api/public/live',
  });

  final String channel;
  final LiveEventHandler onEvent;
  final LiveStateHandler? onState;
  final String path;

  html.WebSocket? _socket;
  Timer? _retry;
  int _attempt = 0;
  bool _closed = false;
  LiveState _state = LiveState.connecting;

  LiveState get state => _state;

  static const _backoff = <int>[2, 5, 10, 20, 30];

  void connect() {
    if (_closed) return;
    _retry?.cancel();
    _emit(LiveState.connecting);

    final host = Uri.base.host.isEmpty ? 'canapena.lokal.or.id' : Uri.base.host;
    final uri = Uri(
      scheme: Uri.base.scheme == 'https' ? 'wss' : 'ws',
      host: host,
      path: path,
      queryParameters: {'channel': channel},
    );

    try {
      final socket = html.WebSocket(uri.toString());
      _socket = socket;

      socket.onMessage.listen((event) {
        if (_closed) return;
        final raw = event.data;
        if (raw is! String || raw == 'pong') return;
        Map<String, dynamic>? parsed;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) parsed = Map<String, dynamic>.from(decoded);
        } catch (_) {
          parsed = null;
        }
        if (parsed == null) return;
        if (parsed['type'] == 'hello') {
          _attempt = 0;
          _emit(LiveState.live);
          return;
        }
        onEvent(parsed);
        _emit(LiveState.live);
      });

      socket.onClose.listen((_) {
        _socket = null;
        _emit(LiveState.offline);
        _scheduleRetry();
      });
      socket.onError.listen((_) {
        _emit(LiveState.offline);
      });
    } catch (_) {
      _emit(LiveState.offline);
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    if (_closed) return;
    final seconds = _backoff[_attempt.clamp(0, _backoff.length - 1)];
    _attempt += 1;
    _retry?.cancel();
    _retry = Timer(Duration(seconds: seconds), connect);
  }

  void _emit(LiveState next) {
    if (_state == next) return;
    _state = next;
    onState?.call(next);
  }

  void close() {
    _closed = true;
    _retry?.cancel();
    try {
      _socket?.close();
    } catch (_) {
      /* sudah tertutup */
    }
    _socket = null;
  }
}
