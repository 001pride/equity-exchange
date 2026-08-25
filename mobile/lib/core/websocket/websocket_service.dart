import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'ws_event.dart';

class WebSocketService {
  final String _baseWsUrl;
  WebSocketChannel? _channel;
  StreamSubscription? _channelSubscription;

  String? _currentAccountId;
  bool _isConnecting = false;
  bool _isConnected = false;
  bool _disposed = false;

  final Set<String> _activeSubscriptions = <String>{};

  // Reconnection backoff state
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  static const int _maxReconnectDelayMs = 10000;

  // Stream Controllers
  final StreamController<WSEvent> _eventController =
      StreamController<WSEvent>.broadcast();
  final StreamController<bool> _connectionStateController =
      StreamController<bool>.broadcast();

  WebSocketService({String? wsUrl})
      : _baseWsUrl = wsUrl ??
            (kIsWeb ? 'ws://localhost:3000/ws' : 'ws://10.0.2.2:3000/ws');

  // ── Public Getters ──────────────────────────────────────────────────────────

  bool get isConnected => _isConnected;
  Stream<bool> get connectionStateStream => _connectionStateController.stream;

  Stream<WSEvent> get events => _eventController.stream;

  Stream<WSEvent> get orderEvents => _eventController.stream.where((e) =>
      e.type == WSEventType.orderStatusChanged ||
      e.type == WSEventType.tradeExecuted);

  Stream<WSEvent> get walletEvents => _eventController.stream
      .where((e) => e.type == WSEventType.walletBalanceChanged);

  Stream<WSEvent> get positionEvents =>
      _eventController.stream.where((e) => e.type == WSEventType.positionUpdated);

  Stream<WSEvent> get marketEvents => _eventController.stream.where(
      (e) => e.type == WSEventType.quoteUpdated || e.type == WSEventType.orderbookUpdated);

  Stream<WSEvent> quotesForSymbol(String symbol) =>
      _eventController.stream.where((e) =>
          e.type == WSEventType.quoteUpdated &&
          e.payload['symbol']?.toString().toUpperCase() ==
              symbol.toUpperCase());

  Stream<WSEvent> orderbookForSymbol(String symbol) =>
      _eventController.stream.where((e) =>
          e.type == WSEventType.orderbookUpdated &&
          e.payload['symbol']?.toString().toUpperCase() ==
              symbol.toUpperCase());

  // ── Connection Management ──────────────────────────────────────────────────

  void connect(String accountId) {
    if (_disposed) return;
    if (_isConnected && _currentAccountId == accountId) return;

    _currentAccountId = accountId;
    _reconnectAttempts = 0;
    _establishConnection();
  }

  void _establishConnection() {
    if (_disposed || _isConnecting || _currentAccountId == null) return;

    _isConnecting = true;
    _cleanupChannel();

    final uri = Uri.parse('$_baseWsUrl?accountId=$_currentAccountId');
    debugPrint('🔌 Connecting to WebSocket: $uri');

    try {
      _channel = IOWebSocketChannel.connect(
        uri,
        pingInterval: const Duration(seconds: 15),
      );

      _channelSubscription = _channel!.stream.listen(
        _onMessageReceived,
        onDone: _onConnectionClosed,
        onError: _onConnectionError,
        cancelOnError: true,
      );

      _isConnected = true;
      _isConnecting = false;
      _reconnectAttempts = 0;
      _connectionStateController.add(true);
      debugPrint('✅ WebSocket connected for account: $_currentAccountId');

      // Resubscribe to existing active symbol subscriptions
      _resubscribeAll();
    } catch (e) {
      debugPrint('❌ WebSocket connection error: $e');
      _isConnecting = false;
      _setDisconnected();
      _scheduleReconnect();
    }
  }

  void _onMessageReceived(dynamic data) {
    try {
      final raw = jsonDecode(data.toString()) as Map<String, dynamic>;
      final event = WSEvent.fromJson(raw);
      _eventController.add(event);
    } catch (e) {
      debugPrint('⚠️ Error decoding WS message: $e | Raw: $data');
    }
  }

  void _onConnectionClosed() {
    debugPrint('🔌 WebSocket connection closed');
    _setDisconnected();
    _scheduleReconnect();
  }

  void _onConnectionError(dynamic error) {
    debugPrint('❌ WebSocket stream error: $error');
    _setDisconnected();
    _scheduleReconnect();
  }

  void _setDisconnected() {
    _isConnected = false;
    _isConnecting = false;
    _connectionStateController.add(false);
  }

  void _scheduleReconnect() {
    if (_disposed || _currentAccountId == null) return;

    _reconnectTimer?.cancel();
    _reconnectAttempts++;

    final delayMs = (_reconnectAttempts * 1500)
        .clamp(1000, _maxReconnectDelayMs);
    debugPrint(
        '⏳ Scheduling WS reconnect attempt $_reconnectAttempts in ${delayMs}ms');

    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!_isConnected && !_disposed) {
        _establishConnection();
      }
    });
  }

  // ── Channel Subscriptions ──────────────────────────────────────────────────

  void subscribe(String symbol) {
    final sym = symbol.toUpperCase();
    _activeSubscriptions.add(sym);

    if (_isConnected && _channel != null) {
      final message = jsonEncode({
        'action': 'subscribe',
        'symbol': sym,
      });
      _channel!.sink.add(message);
      debugPrint('📡 Subscribed to $sym');
    }
  }

  void unsubscribe(String symbol) {
    final sym = symbol.toUpperCase();
    _activeSubscriptions.remove(sym);

    if (_isConnected && _channel != null) {
      final message = jsonEncode({
        'action': 'unsubscribe',
        'symbol': sym,
      });
      _channel!.sink.add(message);
      debugPrint('🔇 Unsubscribed from $sym');
    }
  }

  void _resubscribeAll() {
    for (final symbol in _activeSubscriptions) {
      final message = jsonEncode({
        'action': 'subscribe',
        'symbol': symbol,
      });
      _channel?.sink.add(message);
    }
  }

  // ── Teardown ───────────────────────────────────────────────────────────────

  void disconnect() {
    _currentAccountId = null;
    _activeSubscriptions.clear();
    _reconnectTimer?.cancel();
    _cleanupChannel();
    _setDisconnected();
  }

  void _cleanupChannel() {
    _channelSubscription?.cancel();
    _channelSubscription = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _disposed = true;
    disconnect();
    _eventController.close();
    _connectionStateController.close();
  }
}
