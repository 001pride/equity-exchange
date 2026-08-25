import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/api/api_client.dart';
import '../../../core/models/models.dart';
import '../../../core/websocket/websocket_service.dart';
import '../../../core/websocket/ws_event.dart';

class MarketProvider extends ChangeNotifier {
  final ApiClient apiClient;
  final WebSocketService wsService;

  List<Instrument> _instruments = [];
  final Map<String, Quote> _quotes = {};
  final Map<String, Orderbook> _orderbooks = {};
  String? _selectedSymbol;

  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<WSEvent>? _marketSubscription;

  MarketProvider({
    required this.apiClient,
    required this.wsService,
  }) {
    _listenToMarketStream();
  }

  // ── Public Getters ──────────────────────────────────────────────────────────

  List<Instrument> get instruments => List.unmodifiable(_instruments);
  Map<String, Quote> get quotes => Map.unmodifiable(_quotes);
  Map<String, Orderbook> get orderbooks => Map.unmodifiable(_orderbooks);
  String? get selectedSymbol => _selectedSymbol;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Instrument? get selectedInstrument {
    if (_selectedSymbol == null) return null;
    return getInstrument(_selectedSymbol!);
  }

  Quote? get selectedQuote {
    if (_selectedSymbol == null) return null;
    return getQuote(_selectedSymbol!);
  }

  Orderbook? get selectedOrderbook {
    if (_selectedSymbol == null) return null;
    return getOrderbook(_selectedSymbol!);
  }

  Instrument? getInstrument(String symbol) {
    try {
      return _instruments.firstWhere(
        (i) => i.symbol.toUpperCase() == symbol.toUpperCase(),
      );
    } catch (_) {
      return null;
    }
  }

  Quote? getQuote(String symbol) {
    return _quotes[symbol.toUpperCase()];
  }

  Orderbook? getOrderbook(String symbol) {
    return _orderbooks[symbol.toUpperCase()];
  }

  // ── Data Fetching ───────────────────────────────────────────────────────────

  Future<void> fetchInstruments() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await apiClient.getInstruments();
      _instruments = data
          .map((item) => Instrument.fromJson(item as Map<String, dynamic>))
          .toList();

      // Fetch initial quotes and subscribe on WebSocket for all active instruments
      for (final instrument in _instruments) {
        wsService.subscribe(instrument.symbol);
        _fetchInitialQuote(instrument.symbol);
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load market instruments: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchInitialQuote(String symbol) async {
    try {
      final data = await apiClient.getQuote(symbol);
      final quote = Quote.fromJson(data);
      _quotes[quote.symbol.toUpperCase()] = quote;
      notifyListeners();
    } catch (e) {
      debugPrint('Could not fetch initial quote for $symbol: $e');
    }
  }

  Future<void> selectInstrument(String symbol) async {
    _selectedSymbol = symbol.toUpperCase();
    wsService.subscribe(_selectedSymbol!);
    notifyListeners();
    await fetchOrderbook(_selectedSymbol!);
  }

  Future<void> fetchOrderbook(String symbol) async {
    try {
      final data = await apiClient.getOrderbook(symbol);
      final orderbook = Orderbook.fromJson(data);
      _orderbooks[orderbook.symbol.toUpperCase()] = orderbook;
      notifyListeners();
    } catch (e) {
      debugPrint('Could not fetch orderbook for $symbol: $e');
    }
  }

  // ── WebSocket Stream Listener ───────────────────────────────────────────────

  void _listenToMarketStream() {
    _marketSubscription = wsService.marketEvents.listen((event) {
      if (event.type == WSEventType.quoteUpdated) {
        final quote = Quote.fromJson(event.payload);
        _quotes[quote.symbol.toUpperCase()] = quote;
        notifyListeners();
      } else if (event.type == WSEventType.orderbookUpdated) {
        final orderbook = Orderbook.fromJson(event.payload);
        _orderbooks[orderbook.symbol.toUpperCase()] = orderbook;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _marketSubscription?.cancel();
    super.dispose();
  }
}
