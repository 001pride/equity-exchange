import 'package:flutter/foundation.dart' show kIsWeb;

/// Application configuration and environment resolution.
///
/// Supports runtime override via compile-time variables:
/// `--dart-define=API_BASE_URL=https://your-backend.onrender.com`
/// `--dart-define=WS_URL=wss://your-backend.onrender.com/ws`
class AppConfig {
  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envWsUrl = String.fromEnvironment('WS_URL');

  /// Base URL for HTTP REST API calls.
  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) {
      return _envApiBaseUrl;
    }
    if (kIsWeb) {
      return 'http://localhost:3000';
    }
    // Android emulator alias for host machine's localhost
    return 'http://10.0.2.2:3000';
  }

  /// WebSocket URL for real-time order and market data.
  static String get wsUrl {
    if (_envWsUrl.isNotEmpty) {
      return _envWsUrl;
    }
    final base = apiBaseUrl;
    if (base.startsWith('https://')) {
      return '${base.replaceFirst('https://', 'wss://')}/ws';
    } else if (base.startsWith('http://')) {
      return '${base.replaceFirst('http://', 'ws://')}/ws';
    }
    return kIsWeb ? 'ws://localhost:3000/ws' : 'ws://10.0.2.2:3000/ws';
  }
}
