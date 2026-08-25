import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/api/api_client.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/models/models.dart';
import '../../../core/websocket/websocket_service.dart';
import '../../../core/websocket/ws_event.dart';

class WalletProvider extends ChangeNotifier {
  final ApiClient apiClient;
  final WebSocketService wsService;

  List<Wallet> _wallets = [];
  List<Transaction> _transactions = [];
  bool _isLoading = false;
  bool _isTransacting = false;
  String? _errorMessage;
  StreamSubscription<WSEvent>? _walletSubscription;

  WalletProvider({
    required this.apiClient,
    required this.wsService,
  }) {
    _listenToWalletStream();
  }

  // ── Public Getters ──────────────────────────────────────────────────────────

  List<Wallet> get wallets => List.unmodifiable(_wallets);
  List<Transaction> get transactions => List.unmodifiable(_transactions);
  bool get isLoading => _isLoading;
  bool get isTransacting => _isTransacting;
  String? get errorMessage => _errorMessage;

  Wallet? get xafWallet {
    if (_wallets.isEmpty) return null;
    return _wallets.firstWhere(
      (w) => w.currency.toUpperCase() == 'XAF',
      orElse: () => _wallets.first,
    );
  }

  int get availableBalance => xafWallet?.availableBalance ?? 0;
  int get reservedBalance => xafWallet?.reservedBalance ?? 0;
  int get totalBalance => xafWallet?.totalBalance ?? 0;

  // ── Data Fetching ───────────────────────────────────────────────────────────

  Future<void> fetchWallets() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await apiClient.getWallets();
      _wallets = data
          .map((item) => Wallet.fromJson(item as Map<String, dynamic>))
          .toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load wallet balances: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchTransactions({int limit = 50}) async {
    try {
      final data = await apiClient.getTransactions(limit: limit);
      _transactions = data
          .map((item) => Transaction.fromJson(item as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load transactions: $e');
    }
  }

  // ── Mobile Money Deposit ───────────────────────────────────────────────────

  Future<bool> depositMoMo({
    required int amount,
    String currency = 'XAF',
  }) async {
    _isTransacting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await apiClient.mockDeposit(amount: amount, currency: currency);
      await fetchWallets();
      await fetchTransactions();

      _isTransacting = false;
      notifyListeners();
      return true;
    } on AppError catch (e) {
      _errorMessage = e.message;
      _isTransacting = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Deposit failed. Please try again.';
      _isTransacting = false;
      notifyListeners();
      return false;
    }
  }

  // ── Withdrawal ──────────────────────────────────────────────────────────────

  Future<bool> withdraw({
    required int amount,
    String currency = 'XAF',
  }) async {
    _isTransacting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await apiClient.mockWithdraw(amount: amount, currency: currency);
      await fetchWallets();
      await fetchTransactions();

      _isTransacting = false;
      notifyListeners();
      return true;
    } on AppError catch (e) {
      _errorMessage = e.message;
      _isTransacting = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Withdrawal failed. Please try again.';
      _isTransacting = false;
      notifyListeners();
      return false;
    }
  }

  // ── WebSocket Stream Listener ───────────────────────────────────────────────

  void _listenToWalletStream() {
    _walletSubscription = wsService.walletEvents.listen((event) {
      final payload = event.payload;
      final currency = payload['currency']?.toString().toUpperCase() ?? 'XAF';

      int parseBigInt(dynamic val) {
        if (val == null) return 0;
        if (val is int) return val;
        if (val is num) return val.toInt();
        return int.tryParse(val.toString()) ?? 0;
      }

      final avail = parseBigInt(payload['availableBalance']);
      final reserved = parseBigInt(payload['reservedBalance']);

      final index = _wallets.indexWhere(
          (w) => w.currency.toUpperCase() == currency);

      if (index != -1) {
        _wallets[index] = _wallets[index].copyWith(
          availableBalance: avail,
          reservedBalance: reserved,
          totalBalance: avail + reserved,
          updatedAt: DateTime.now(),
        );
      } else {
        _wallets.add(Wallet(
          id: '',
          currency: currency,
          availableBalance: avail,
          reservedBalance: reserved,
          totalBalance: avail + reserved,
          updatedAt: DateTime.now(),
        ));
      }

      notifyListeners();
    });
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _walletSubscription?.cancel();
    super.dispose();
  }
}
