import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/api/api_client.dart';
import '../../../core/models/models.dart';
import '../../../core/websocket/websocket_service.dart';
import '../../../core/websocket/ws_event.dart';

class PortfolioProvider extends ChangeNotifier {
  final ApiClient apiClient;
  final WebSocketService wsService;

  List<Position> _positions = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<WSEvent>? _positionSubscription;

  PortfolioProvider({
    required this.apiClient,
    required this.wsService,
  }) {
    _listenToPositionStream();
  }

  // ── Public Getters ──────────────────────────────────────────────────────────

  List<Position> get positions => List.unmodifiable(_positions);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasPositions => _positions.isNotEmpty;

  Position? getPositionByInstrumentId(String instrumentId) {
    try {
      return _positions.firstWhere((p) => p.instrumentId == instrumentId);
    } catch (_) {
      return null;
    }
  }

  Position? getPositionBySymbol(String symbol) {
    try {
      return _positions.firstWhere(
        (p) => p.symbol.toUpperCase() == symbol.toUpperCase(),
      );
    } catch (_) {
      return null;
    }
  }

  // ── Portfolio Calculations with Live Quotes ─────────────────────────────────

  int calculateTotalHoldingsValue(Map<String, Quote> quotes) {
    int total = 0;
    for (final pos in _positions) {
      final quote = quotes[pos.symbol.toUpperCase()];
      final price = (quote != null && quote.lastPrice > 0)
          ? quote.lastPrice
          : pos.averageCost;
      total += pos.currentValue(price);
    }
    return total;
  }

  int calculateTotalInvestedCost() {
    return _positions.fold(0, (sum, p) => sum + p.totalCost);
  }

  int calculateTotalUnrealizedPnL(Map<String, Quote> quotes) {
    final currentVal = calculateTotalHoldingsValue(quotes);
    final costBasis = calculateTotalInvestedCost();
    return currentVal - costBasis;
  }

  double calculateTotalUnrealizedPnLPercent(Map<String, Quote> quotes) {
    final costBasis = calculateTotalInvestedCost();
    if (costBasis == 0) return 0.0;
    final pnl = calculateTotalUnrealizedPnL(quotes);
    return (pnl / costBasis) * 100;
  }

  // ── Data Fetching ───────────────────────────────────────────────────────────

  Future<void> fetchPositions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await apiClient.getPositions();
      _positions = data
          .map((item) => Position.fromJson(item as Map<String, dynamic>))
          .where((p) => p.quantity > 0)
          .toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load portfolio positions: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── WebSocket Stream Listener ───────────────────────────────────────────────

  void _listenToPositionStream() {
    _positionSubscription = wsService.positionEvents.listen((event) {
      if (event.type == WSEventType.positionUpdated) {
        // Refresh positions to preserve accurate server cost basis
        fetchPositions();
      }
    });
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }
}
