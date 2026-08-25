import 'package:equatable/equatable.dart';

class Quote extends Equatable {
  final String symbol;
  final int bid;
  final int ask;
  final int lastPrice;
  final int volume;
  final DateTime timestamp;

  const Quote({
    required this.symbol,
    required this.bid,
    required this.ask,
    required this.lastPrice,
    this.volume = 0,
    required this.timestamp,
  });

  int get spread => ask > bid ? ask - bid : 0;
  int get midPrice => (bid + ask) ~/ 2;

  factory Quote.fromJson(Map<String, dynamic> json) {
    int parseBigInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is num) return val.toInt();
      return int.tryParse(val.toString()) ?? 0;
    }

    return Quote(
      symbol: json['symbol'] as String? ?? '',
      bid: parseBigInt(json['bid']),
      ask: parseBigInt(json['ask']),
      lastPrice: parseBigInt(json['lastPrice']),
      volume: (json['volume'] as num?)?.toInt() ?? 0,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'bid': bid.toString(),
      'ask': ask.toString(),
      'lastPrice': lastPrice.toString(),
      'volume': volume,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  Quote copyWith({
    String? symbol,
    int? bid,
    int? ask,
    int? lastPrice,
    int? volume,
    DateTime? timestamp,
  }) {
    return Quote(
      symbol: symbol ?? this.symbol,
      bid: bid ?? this.bid,
      ask: ask ?? this.ask,
      lastPrice: lastPrice ?? this.lastPrice,
      volume: volume ?? this.volume,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  List<Object?> get props => [symbol, bid, ask, lastPrice, volume, timestamp];
}
