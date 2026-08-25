import 'package:equatable/equatable.dart';

class Position extends Equatable {
  final String id;
  final String? accountId;
  final String instrumentId;
  final String symbol;
  final String name;
  final int quantity;
  final int averageCost;
  final DateTime? updatedAt;

  const Position({
    required this.id,
    this.accountId,
    required this.instrumentId,
    required this.symbol,
    required this.name,
    required this.quantity,
    required this.averageCost,
    this.updatedAt,
  });

  int get totalCost => averageCost * quantity;

  int currentValue(int marketPrice) => marketPrice * quantity;

  int unrealizedPnL(int marketPrice) => currentValue(marketPrice) - totalCost;

  double unrealizedPnLPercent(int marketPrice) {
    if (totalCost == 0) return 0.0;
    return ((currentValue(marketPrice) - totalCost) / totalCost) * 100;
  }

  factory Position.fromJson(Map<String, dynamic> json) {
    int parseBigInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is num) return val.toInt();
      return int.tryParse(val.toString()) ?? 0;
    }

    return Position(
      id: json['id'] as String? ?? '',
      accountId: json['accountId'] as String?,
      instrumentId: json['instrumentId'] as String? ?? '',
      symbol: json['symbol'] as String? ?? '',
      name: json['name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      averageCost: parseBigInt(json['averageCost']),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (accountId != null) 'accountId': accountId,
      'instrumentId': instrumentId,
      'symbol': symbol,
      'name': name,
      'quantity': quantity,
      'averageCost': averageCost.toString(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  Position copyWith({
    String? id,
    String? accountId,
    String? instrumentId,
    String? symbol,
    String? name,
    int? quantity,
    int? averageCost,
    DateTime? updatedAt,
  }) {
    return Position(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      instrumentId: instrumentId ?? this.instrumentId,
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      averageCost: averageCost ?? this.averageCost,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        accountId,
        instrumentId,
        symbol,
        name,
        quantity,
        averageCost,
        updatedAt,
      ];
}
