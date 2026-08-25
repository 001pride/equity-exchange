import 'package:equatable/equatable.dart';

class Trade extends Equatable {
  final String id;
  final String orderId;
  final int quantity;
  final int price;
  final int fee;
  final String feeCurrency;
  final DateTime executedAt;

  const Trade({
    required this.id,
    required this.orderId,
    required this.quantity,
    required this.price,
    this.fee = 0,
    this.feeCurrency = 'XAF',
    required this.executedAt,
  });

  int get totalValue => price * quantity;

  factory Trade.fromJson(Map<String, dynamic> json) {
    int parseBigInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is num) return val.toInt();
      return int.tryParse(val.toString()) ?? 0;
    }

    return Trade(
      id: json['id'] as String? ?? json['providerTradeId'] as String? ?? '',
      orderId: json['orderId'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      price: parseBigInt(json['price']),
      fee: parseBigInt(json['fee']),
      feeCurrency: json['feeCurrency'] as String? ?? 'XAF',
      executedAt: json['executedAt'] != null
          ? DateTime.tryParse(json['executedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'quantity': quantity,
      'price': price.toString(),
      'fee': fee.toString(),
      'feeCurrency': feeCurrency,
      'executedAt': executedAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        orderId,
        quantity,
        price,
        fee,
        feeCurrency,
        executedAt,
      ];
}
