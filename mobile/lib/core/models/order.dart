import 'package:equatable/equatable.dart';
import 'instrument.dart';
import 'trade.dart';

enum OrderSide { buy, sell }

enum OrderType { market, limit }

enum OrderStatus {
  pending,
  open,
  partiallyFilled,
  filled,
  cancelled,
  rejected,
}

class Order extends Equatable {
  final String id;
  final String accountId;
  final String instrumentId;
  final OrderSide side;
  final OrderType type;
  final int quantity;
  final int? limitPrice;
  final int filledQuantity;
  final int? averageFillPrice;
  final OrderStatus status;
  final String provider;
  final String? providerOrderId;
  final String? idempotencyKey;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final Instrument? instrument;
  final List<Trade> trades;

  const Order({
    required this.id,
    required this.accountId,
    required this.instrumentId,
    required this.side,
    required this.type,
    required this.quantity,
    this.limitPrice,
    this.filledQuantity = 0,
    this.averageFillPrice,
    required this.status,
    this.provider = 'mock',
    this.providerOrderId,
    this.idempotencyKey,
    this.createdAt,
    this.updatedAt,
    this.instrument,
    this.trades = const [],
  });

  bool get isOpen =>
      status == OrderStatus.open ||
      status == OrderStatus.pending ||
      status == OrderStatus.partiallyFilled;

  bool get isFilled => status == OrderStatus.filled;
  bool get isCancelled => status == OrderStatus.cancelled;
  bool get isRejected => status == OrderStatus.rejected;

  int get remainingQuantity => quantity - filledQuantity;
  double get fillPercentage =>
      quantity > 0 ? (filledQuantity / quantity) * 100 : 0.0;

  factory Order.fromJson(Map<String, dynamic> json) {
    int? parseNullableBigInt(dynamic val) {
      if (val == null) return null;
      if (val is int) return val;
      if (val is num) return val.toInt();
      return int.tryParse(val.toString());
    }

    OrderSide parseSide(String? s) {
      return s?.toUpperCase() == 'SELL' ? OrderSide.sell : OrderSide.buy;
    }

    OrderType parseType(String? t) {
      return t?.toUpperCase() == 'MARKET' ? OrderType.market : OrderType.limit;
    }

    OrderStatus parseStatus(String? st) {
      switch (st?.toUpperCase()) {
        case 'OPEN':
          return OrderStatus.open;
        case 'PARTIALLY_FILLED':
          return OrderStatus.partiallyFilled;
        case 'FILLED':
          return OrderStatus.filled;
        case 'CANCELLED':
          return OrderStatus.cancelled;
        case 'REJECTED':
          return OrderStatus.rejected;
        default:
          return OrderStatus.pending;
      }
    }

    final rawTrades = json['trades'] as List<dynamic>? ?? [];

    return Order(
      id: json['id'] as String? ?? json['orderId'] as String? ?? '',
      accountId: json['accountId'] as String? ?? '',
      instrumentId: json['instrumentId'] as String? ?? '',
      side: parseSide(json['side'] as String?),
      type: parseType(json['type'] as String?),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      limitPrice: parseNullableBigInt(json['limitPrice']),
      filledQuantity: (json['filledQuantity'] as num?)?.toInt() ?? 0,
      averageFillPrice: parseNullableBigInt(json['averageFillPrice']),
      status: parseStatus(json['status'] as String?),
      provider: json['provider'] as String? ?? 'mock',
      providerOrderId: json['providerOrderId'] as String?,
      idempotencyKey: json['idempotencyKey'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
      instrument: json['instrument'] != null
          ? Instrument.fromJson(json['instrument'] as Map<String, dynamic>)
          : null,
      trades: rawTrades
          .map((t) => Trade.fromJson(t as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'accountId': accountId,
      'instrumentId': instrumentId,
      'side': side == OrderSide.buy ? 'BUY' : 'SELL',
      'type': type == OrderType.market ? 'MARKET' : 'LIMIT',
      'quantity': quantity,
      if (limitPrice != null) 'limitPrice': limitPrice.toString(),
      'filledQuantity': filledQuantity,
      if (averageFillPrice != null)
        'averageFillPrice': averageFillPrice.toString(),
      'status': status.name.toUpperCase(),
      'provider': provider,
      if (providerOrderId != null) 'providerOrderId': providerOrderId,
      if (idempotencyKey != null) 'idempotencyKey': idempotencyKey,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      if (instrument != null) 'instrument': instrument!.toJson(),
      'trades': trades.map((t) => t.toJson()).toList(),
    };
  }

  Order copyWith({
    String? id,
    String? accountId,
    String? instrumentId,
    OrderSide? side,
    OrderType? type,
    int? quantity,
    int? limitPrice,
    int? filledQuantity,
    int? averageFillPrice,
    OrderStatus? status,
    String? provider,
    String? providerOrderId,
    String? idempotencyKey,
    DateTime? createdAt,
    DateTime? updatedAt,
    Instrument? instrument,
    List<Trade>? trades,
  }) {
    return Order(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      instrumentId: instrumentId ?? this.instrumentId,
      side: side ?? this.side,
      type: type ?? this.type,
      quantity: quantity ?? this.quantity,
      limitPrice: limitPrice ?? this.limitPrice,
      filledQuantity: filledQuantity ?? this.filledQuantity,
      averageFillPrice: averageFillPrice ?? this.averageFillPrice,
      status: status ?? this.status,
      provider: provider ?? this.provider,
      providerOrderId: providerOrderId ?? this.providerOrderId,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      instrument: instrument ?? this.instrument,
      trades: trades ?? this.trades,
    );
  }

  @override
  List<Object?> get props => [
        id,
        accountId,
        instrumentId,
        side,
        type,
        quantity,
        limitPrice,
        filledQuantity,
        averageFillPrice,
        status,
        provider,
        providerOrderId,
        idempotencyKey,
        createdAt,
        updatedAt,
        instrument,
        trades,
      ];
}
