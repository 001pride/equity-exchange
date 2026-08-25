import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/api/api_client.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/models/models.dart';
import '../../../core/websocket/websocket_service.dart';
import '../../../core/websocket/ws_event.dart';

class OrderProvider extends ChangeNotifier {
  final ApiClient apiClient;
  final WebSocketService wsService;

  List<Order> _orders = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  StreamSubscription<WSEvent>? _orderSubscription;

  OrderProvider({
    required this.apiClient,
    required this.wsService,
  }) {
    _listenToOrderStream();
  }

  // ── Public Getters ──────────────────────────────────────────────────────────

  List<Order> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  List<Order> get openOrders =>
      _orders.where((o) => o.isOpen).toList();

  List<Order> get filledOrders =>
      _orders.where((o) => o.isFilled).toList();

  List<Order> get orderHistory =>
      _orders.where((o) => !o.isOpen).toList();

  Order? getOrderById(String orderId) {
    try {
      return _orders.firstWhere((o) => o.id == orderId);
    } catch (_) {
      return null;
    }
  }

  // ── Data Fetching ───────────────────────────────────────────────────────────

  Future<void> fetchOrders({String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await apiClient.getOrders(status: status);
      _orders = data
          .map((item) => Order.fromJson(item as Map<String, dynamic>))
          .toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load orders: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Place Order ─────────────────────────────────────────────────────────────

  Future<Order?> placeOrder({
    required String instrumentId,
    required String symbol,
    required OrderSide side,
    required OrderType type,
    required int quantity,
    int? limitPrice,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final body = {
        'instrumentId': instrumentId,
        'symbol': symbol.toUpperCase(),
        'side': side == OrderSide.buy ? 'BUY' : 'SELL',
        'type': type == OrderType.market ? 'MARKET' : 'LIMIT',
        'quantity': quantity,
        if (limitPrice != null) 'limitPrice': limitPrice.toString(),
      };

      final res = await apiClient.placeOrder(body);
      final orderId = res['orderId'] as String? ?? '';

      // Create optimistic initial order
      final optimisticOrder = Order(
        id: orderId,
        accountId: '',
        instrumentId: instrumentId,
        side: side,
        type: type,
        quantity: quantity,
        limitPrice: limitPrice,
        status: OrderStatus.pending,
        createdAt: DateTime.now(),
      );

      _orders.insert(0, optimisticOrder);
      _isSubmitting = false;
      notifyListeners();

      // Refresh full order detail asynchronously
      _refreshSingleOrder(orderId);

      return optimisticOrder;
    } on AppError catch (e) {
      _errorMessage = e.message;
      _isSubmitting = false;
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = 'Failed to submit order. Please try again.';
      _isSubmitting = false;
      notifyListeners();
      return null;
    }
  }

  // ── Cancel Order ────────────────────────────────────────────────────────────

  Future<bool> cancelOrder(String orderId) async {
    try {
      await apiClient.cancelOrder(orderId);

      final index = _orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _orders[index] = _orders[index].copyWith(
          status: OrderStatus.cancelled,
          updatedAt: DateTime.now(),
        );
        notifyListeners();
      }
      return true;
    } on AppError catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Failed to cancel order: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> _refreshSingleOrder(String orderId) async {
    try {
      final data = await apiClient.getOrder(orderId);
      final refreshed = Order.fromJson(data);
      final index = _orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _orders[index] = refreshed;
      } else {
        _orders.insert(0, refreshed);
      }
      notifyListeners();
    } catch (_) {}
  }

  // ── WebSocket Stream Listener ───────────────────────────────────────────────

  void _listenToOrderStream() {
    _orderSubscription = wsService.orderEvents.listen((event) {
      final payload = event.payload;
      final orderId = payload['orderId']?.toString();
      if (orderId == null) return;

      if (event.type == WSEventType.orderStatusChanged) {
        final rawStatus = payload['status']?.toString();
        final filledQty = (payload['filledQuantity'] as num?)?.toInt();
        final avgFill = payload['averageFillPrice'] != null
            ? int.tryParse(payload['averageFillPrice'].toString())
            : null;

        OrderStatus parseStatus(String? st) {
          switch (st?.toUpperCase()) {
            case 'OPEN':
              return OrderStatus.open;
            case 'FILLED':
              return OrderStatus.filled;
            case 'PARTIALLY_FILLED':
              return OrderStatus.partiallyFilled;
            case 'CANCELLED':
              return OrderStatus.cancelled;
            case 'REJECTED':
              return OrderStatus.rejected;
            default:
              return OrderStatus.pending;
          }
        }

        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index] = _orders[index].copyWith(
            status: parseStatus(rawStatus),
            filledQuantity: filledQty ?? _orders[index].filledQuantity,
            averageFillPrice: avgFill ?? _orders[index].averageFillPrice,
            updatedAt: DateTime.now(),
          );
        } else {
          _refreshSingleOrder(orderId);
        }
        notifyListeners();
      } else if (event.type == WSEventType.tradeExecuted) {
        final trade = Trade(
          id: payload['id']?.toString() ?? '',
          orderId: orderId,
          quantity: (payload['quantity'] as num?)?.toInt() ?? 0,
          price: int.tryParse(payload['price']?.toString() ?? '0') ?? 0,
          fee: int.tryParse(payload['fee']?.toString() ?? '0') ?? 0,
          executedAt: payload['executedAt'] != null
              ? DateTime.tryParse(payload['executedAt'].toString()) ??
                  DateTime.now()
              : DateTime.now(),
        );

        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          final updatedTrades = List<Trade>.from(_orders[index].trades)
            ..add(trade);
          _orders[index] = _orders[index].copyWith(trades: updatedTrades);
          notifyListeners();
        }
      }
    });
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    super.dispose();
  }
}
