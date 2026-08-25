import 'package:equatable/equatable.dart';

enum WSEventType {
  orderStatusChanged,
  tradeExecuted,
  positionUpdated,
  walletBalanceChanged,
  quoteUpdated,
  orderbookUpdated,
  error,
  unknown,
}

class WSEvent extends Equatable {
  final WSEventType type;
  final String rawEvent;
  final Map<String, dynamic> payload;
  final DateTime timestamp;

  const WSEvent({
    required this.type,
    required this.rawEvent,
    required this.payload,
    required this.timestamp,
  });

  factory WSEvent.fromJson(Map<String, dynamic> json) {
    final rawEvent = json['event'] as String? ?? '';
    final payload = (json['payload'] as Map<String, dynamic>?) ?? {};
    final timestamp = json['timestamp'] != null
        ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
        : DateTime.now();

    WSEventType parseType(String event) {
      switch (event) {
        case 'order.status_changed':
          return WSEventType.orderStatusChanged;
        case 'trade.executed':
          return WSEventType.tradeExecuted;
        case 'position.updated':
          return WSEventType.positionUpdated;
        case 'wallet.balance_changed':
          return WSEventType.walletBalanceChanged;
        case 'quote.updated':
          return WSEventType.quoteUpdated;
        case 'orderbook.updated':
          return WSEventType.orderbookUpdated;
        case 'error':
          return WSEventType.error;
        default:
          return WSEventType.unknown;
      }
    }

    return WSEvent(
      type: parseType(rawEvent),
      rawEvent: rawEvent,
      payload: payload,
      timestamp: timestamp,
    );
  }

  @override
  List<Object?> get props => [type, rawEvent, payload, timestamp];
}
