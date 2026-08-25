import 'package:equatable/equatable.dart';

class Wallet extends Equatable {
  final String id;
  final String currency;
  final int availableBalance;
  final int reservedBalance;
  final int totalBalance;
  final DateTime? updatedAt;

  const Wallet({
    required this.id,
    this.currency = 'XAF',
    required this.availableBalance,
    this.reservedBalance = 0,
    required this.totalBalance,
    this.updatedAt,
  });

  factory Wallet.fromJson(Map<String, dynamic> json) {
    int parseBigInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is num) return val.toInt();
      return int.tryParse(val.toString()) ?? 0;
    }

    final avail = parseBigInt(json['availableBalance']);
    final reserved = parseBigInt(json['reservedBalance']);
    final total = json['totalBalance'] != null
        ? parseBigInt(json['totalBalance'])
        : avail + reserved;

    return Wallet(
      id: json['id'] as String? ?? '',
      currency: json['currency'] as String? ?? 'XAF',
      availableBalance: avail,
      reservedBalance: reserved,
      totalBalance: total,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'currency': currency,
      'availableBalance': availableBalance.toString(),
      'reservedBalance': reservedBalance.toString(),
      'totalBalance': totalBalance.toString(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  Wallet copyWith({
    String? id,
    String? currency,
    int? availableBalance,
    int? reservedBalance,
    int? totalBalance,
    DateTime? updatedAt,
  }) {
    return Wallet(
      id: id ?? this.id,
      currency: currency ?? this.currency,
      availableBalance: availableBalance ?? this.availableBalance,
      reservedBalance: reservedBalance ?? this.reservedBalance,
      totalBalance: totalBalance ?? this.totalBalance,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        currency,
        availableBalance,
        reservedBalance,
        totalBalance,
        updatedAt,
      ];
}
