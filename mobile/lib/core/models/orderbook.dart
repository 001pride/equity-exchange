import 'dart:math';
import 'package:equatable/equatable.dart';

class OrderbookLevel extends Equatable {
  final int price;
  final int quantity;
  final int orderCount;

  const OrderbookLevel({
    required this.price,
    required this.quantity,
    this.orderCount = 1,
  });

  factory OrderbookLevel.fromJson(Map<String, dynamic> json) {
    int parseBigInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is num) return val.toInt();
      return int.tryParse(val.toString()) ?? 0;
    }

    return OrderbookLevel(
      price: parseBigInt(json['price']),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'price': price.toString(),
      'quantity': quantity,
      'orderCount': orderCount,
    };
  }

  @override
  List<Object?> get props => [price, quantity, orderCount];
}

class Orderbook extends Equatable {
  final String symbol;
  final List<OrderbookLevel> bids;
  final List<OrderbookLevel> asks;
  final DateTime timestamp;

  const Orderbook({
    required this.symbol,
    required this.bids,
    required this.asks,
    required this.timestamp,
  });

  int get maxBidQuantity => bids.isEmpty ? 0 : bids.map((b) => b.quantity).reduce(max);
  int get maxAskQuantity => asks.isEmpty ? 0 : asks.map((a) => a.quantity).reduce(max);
  int get maxQuantity => max(maxBidQuantity, maxAskQuantity);

  int get totalBidVolume => bids.fold(0, (sum, b) => sum + b.quantity);
  int get totalAskVolume => asks.fold(0, (sum, a) => sum + a.quantity);

  factory Orderbook.fromJson(Map<String, dynamic> json) {
    final rawBids = json['bids'] as List<dynamic>? ?? [];
    final rawAsks = json['asks'] as List<dynamic>? ?? [];

    return Orderbook(
      symbol: json['symbol'] as String? ?? '',
      bids: rawBids
          .map((b) => OrderbookLevel.fromJson(b as Map<String, dynamic>))
          .toList(),
      asks: rawAsks
          .map((a) => OrderbookLevel.fromJson(a as Map<String, dynamic>))
          .toList(),
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'bids': bids.map((b) => b.toJson()).toList(),
      'asks': asks.map((a) => a.toJson()).toList(),
      'timestamp': timestamp.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [symbol, bids, asks, timestamp];
}
