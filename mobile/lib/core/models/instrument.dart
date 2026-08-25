import 'package:equatable/equatable.dart';

class Instrument extends Equatable {
  final String id;
  final String symbol;
  final String name;
  final String exchange;
  final String currency;
  final String? isin;
  final String? sector;
  final bool isActive;
  final int lotSize;
  final DateTime? createdAt;

  const Instrument({
    required this.id,
    required this.symbol,
    required this.name,
    this.exchange = 'BVMAC',
    this.currency = 'XAF',
    this.isin,
    this.sector,
    this.isActive = true,
    this.lotSize = 1,
    this.createdAt,
  });

  factory Instrument.fromJson(Map<String, dynamic> json) {
    return Instrument(
      id: json['id'] as String? ?? '',
      symbol: json['symbol'] as String? ?? '',
      name: json['name'] as String? ?? '',
      exchange: json['exchange'] as String? ?? 'BVMAC',
      currency: json['currency'] as String? ?? 'XAF',
      isin: json['isin'] as String?,
      sector: json['sector'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      lotSize: (json['lotSize'] as num?)?.toInt() ?? 1,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'symbol': symbol,
      'name': name,
      'exchange': exchange,
      'currency': currency,
      if (isin != null) 'isin': isin,
      if (sector != null) 'sector': sector,
      'isActive': isActive,
      'lotSize': lotSize,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        symbol,
        name,
        exchange,
        currency,
        isin,
        sector,
        isActive,
        lotSize,
        createdAt,
      ];
}
