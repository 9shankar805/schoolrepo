import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Lightweight Pusher-protocol WebSocket client for NSHLMS Laravel Reverb.
class ReverbService {
  static const String _wsUrl =
      'wss://nshlms.com/app/429838e227aca9565f643521?protocol=7&client=js&version=8.2.0&flash=false';

  WebSocket? _socket;
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  bool _disposed = false;
  bool _connected = false;
  String? _channel;
  void Function(Map<String, dynamic> payload)? _onMessage;

  bool get isConnected => _connected;

  void connect({
    required String channel,
    required void Function(Map<String, dynamic> payload) onMessage,
  }) {
    _disposed = false;
    _channel = channel;
    _onMessage = onMessage;
    _openSocket();
  }

  Future<void> _openSocket() async {
    if (_disposed || _channel == null) return;
    _cleanupSocket();

    try {
      _socket = await WebSocket.connect(_wsUrl).timeout(const Duration(seconds: 8));
      _connected = true;

      _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        if (_socket != null && _connected) {
          try {
            _socket!.add(jsonEncode({'event': 'pusher:ping', 'data': {}}));
          } catch (_) {}
        }
      });

      _socket!.listen(
        (raw) => _handleFrame(raw?.toString() ?? ''),
        onDone: () {
          _connected = false;
          _scheduleReconnect();
        },
        onError: (_) {
          _connected = false;
          _scheduleReconnect();
        },
        cancelOnError: true,
      );
    } catch (_) {
      _connected = false;
      _scheduleReconnect();
    }
  }

  void _handleFrame(String raw) {
    if (raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final event = decoded['event']?.toString() ?? '';

      if (event == 'pusher:connection_established' && _channel != null) {
        _socket?.add(jsonEncode({
          'event': 'pusher:subscribe',
          'data': {'channel': _channel},
        }));
      } else if (event == 'message.sent') {
        final rawData = decoded['data'];
        Map<String, dynamic>? payload;
        if (rawData is String) {
          final parsed = jsonDecode(rawData);
          if (parsed is Map<String, dynamic>) payload = parsed;
        } else if (rawData is Map<String, dynamic>) {
          payload = rawData;
        }
        if (payload != null) {
          _onMessage?.call(payload);
        }
      }
    } catch (_) {}
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 4), _openSocket);
  }

  void _cleanupSocket() {
    _pingTimer?.cancel();
    _pingTimer = null;
    try {
      _socket?.close();
    } catch (_) {}
    _socket = null;
    _connected = false;
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cleanupSocket();
  }
}
