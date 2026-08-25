import 'package:equatable/equatable.dart';

enum TransactionType {
  deposit,
  withdrawal,
  tradeSettlement,
  fee,
}

enum TransactionStatus {
  pending,
  completed,
  failed,
}

class Transaction extends Equatable {
  final String id;
  final String? walletId;
  final TransactionType type;
  final int amount;
  final String currency;
  final TransactionStatus status;
  final String? reference;
  final String? provider;
  final DateTime? createdAt;

  const Transaction({
    required this.id,
    this.walletId,
    required this.type,
    required this.amount,
    this.currency = 'XAF',
    this.status = TransactionStatus.completed,
    this.reference,
    this.provider,
    this.createdAt,
  });

  bool get isCredit => amount > 0;
  bool get isDebit => amount < 0;

  String get typeDisplay {
    switch (type) {
      case TransactionType.deposit:
        return 'Deposit';
      case TransactionType.withdrawal:
        return 'Withdrawal';
      case TransactionType.tradeSettlement:
        return amount > 0 ? 'Trade Proceeds' : 'Trade Settlement';
      case TransactionType.fee:
        return 'Brokerage Fee';
    }
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    int parseBigInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is num) return val.toInt();
      return int.tryParse(val.toString()) ?? 0;
    }

    TransactionType parseType(String? t) {
      switch (t?.toUpperCase()) {
        case 'DEPOSIT':
          return TransactionType.deposit;
        case 'WITHDRAWAL':
          return TransactionType.withdrawal;
        case 'FEE':
          return TransactionType.fee;
        default:
          return TransactionType.tradeSettlement;
      }
    }

    TransactionStatus parseStatus(String? st) {
      switch (st?.toUpperCase()) {
        case 'PENDING':
          return TransactionStatus.pending;
        case 'FAILED':
          return TransactionStatus.failed;
        default:
          return TransactionStatus.completed;
      }
    }

    return Transaction(
      id: json['id'] as String? ?? '',
      walletId: json['walletId'] as String?,
      type: parseType(json['type'] as String?),
      amount: parseBigInt(json['amount']),
      currency: json['currency'] as String? ?? 'XAF',
      status: parseStatus(json['status'] as String?),
      reference: json['reference'] as String?,
      provider: json['provider'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (walletId != null) 'walletId': walletId,
      'type': type.name.toUpperCase(),
      'amount': amount.toString(),
      'currency': currency,
      'status': status.name.toUpperCase(),
      if (reference != null) 'reference': reference,
      if (provider != null) 'provider': provider,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        walletId,
        type,
        amount,
        currency,
        status,
        reference,
        provider,
        createdAt,
      ];
}
