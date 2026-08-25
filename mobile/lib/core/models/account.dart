import 'package:equatable/equatable.dart';
import 'wallet.dart';

class Account extends Equatable {
  final String id;
  final String accountNumber;
  final String type;
  final String status;
  final String baseCurrency;
  final DateTime? createdAt;
  final List<Wallet> wallets;

  const Account({
    required this.id,
    required this.accountNumber,
    this.type = 'INDIVIDUAL',
    this.status = 'ACTIVE',
    this.baseCurrency = 'XAF',
    this.createdAt,
    this.wallets = const [],
  });

  bool get isActive => status.toUpperCase() == 'ACTIVE';

  Wallet? get baseWallet {
    if (wallets.isEmpty) return null;
    return wallets.firstWhere(
      (w) => w.currency == baseCurrency,
      orElse: () => wallets.first,
    );
  }

  factory Account.fromJson(Map<String, dynamic> json) {
    final rawWallets = json['wallets'] as List<dynamic>? ?? [];

    return Account(
      id: json['id'] as String? ?? '',
      accountNumber: json['accountNumber'] as String? ?? '',
      type: json['type'] as String? ?? 'INDIVIDUAL',
      status: json['status'] as String? ?? 'ACTIVE',
      baseCurrency: json['baseCurrency'] as String? ?? 'XAF',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      wallets: rawWallets
          .map((w) => Wallet.fromJson(w as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'accountNumber': accountNumber,
      'type': type,
      'status': status,
      'baseCurrency': baseCurrency,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      'wallets': wallets.map((w) => w.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        accountNumber,
        type,
        status,
        baseCurrency,
        createdAt,
        wallets,
      ];
}
