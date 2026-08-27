import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/wallet_provider.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_atmosphere.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WalletProvider>().fetchWallets();
      context.read<WalletProvider>().fetchTransactions();
    });
  }

  void _showDepositModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _DepositModal(),
    );
  }

  void _showWithdrawModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _WithdrawModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletProvider = context.watch<WalletProvider>();
    final transactions = walletProvider.transactions;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Cash Wallet'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              walletProvider.fetchWallets();
              walletProvider.fetchTransactions();
            },
          ),
        ],
      ),
      body: AppAtmosphere(
        child: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: AppTheme.surface,
          onRefresh: () async {
            await Future.wait([
              walletProvider.fetchWallets(),
              walletProvider.fetchTransactions(),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Balance Card
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.surface,
                        AppTheme.surface.withValues(alpha: 0.85),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Available Trading Cash',
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'XAF',
                              style: TextStyle(
                                color: AppTheme.onSurface,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        CurrencyFormatter.formatXAF(
                            walletProvider.availableBalance),
                        style: const TextStyle(
                          color: AppTheme.onSurface,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: Colors.white10),
                      const SizedBox(height: 12),

                      // Reserved vs Total
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Reserved in Orders',
                                style: TextStyle(
                                    color: AppTheme.muted, fontSize: 11),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                CurrencyFormatter.formatXAF(
                                    walletProvider.reservedBalance),
                                style: const TextStyle(
                                  color: AppTheme.onSurface,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Total Cash Balance',
                                style: TextStyle(
                                    color: AppTheme.muted, fontSize: 11),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                CurrencyFormatter.formatXAF(
                                    walletProvider.totalBalance),
                                style: const TextStyle(
                                  color: AppTheme.onSurface,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Deposit & Withdraw buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Deposit MoMo'),
                        onPressed: () => _showDepositModal(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.onSurface,
                          side: const BorderSide(color: Colors.white24),
                          minimumSize: const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                        label: const Text('Withdraw'),
                        onPressed: () => _showWithdrawModal(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Transaction Ledger Title
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Transaction History',
                      style: TextStyle(
                        color: AppTheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${transactions.length} Records',
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Transaction List
                if (transactions.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: Text(
                        'No transactions recorded yet.',
                        style: TextStyle(color: AppTheme.muted, fontSize: 13),
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: transactions.length,
                    itemBuilder: (context, index) {
                      final tx = transactions[index];
                      return _buildTransactionTile(tx);
                    },
                  ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildTransactionTile(Transaction tx) {
    final isDeposit = tx.type == TransactionType.deposit;
    final isCredit = tx.isCredit;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isCredit
                  ? AppTheme.positive.withValues(alpha: 0.12)
                  : AppTheme.negative.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isDeposit
                  ? Icons.arrow_downward_rounded
                  : isCredit
                      ? Icons.trending_up_rounded
                      : Icons.arrow_upward_rounded,
              color: isCredit ? AppTheme.positive : AppTheme.negative,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),

          // Description & Timestamp
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.typeDisplay,
                  style: const TextStyle(
                    color: AppTheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  DateFormatter.formatDateTime(tx.createdAt),
                  style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                ),
              ],
            ),
          ),

          // Amount
          Text(
            CurrencyFormatter.formatSignedXAF(tx.amount),
            style: TextStyle(
              color: isCredit ? AppTheme.positive : AppTheme.negative,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Mobile Money Deposit Modal ────────────────────────────────────────────────

class _DepositModal extends StatefulWidget {
  const _DepositModal();

  @override
  State<_DepositModal> createState() => _DepositModalState();
}

class _DepositModalState extends State<_DepositModal> {
  final _amountController = TextEditingController(text: '50000');
  final List<int> _quickChips = [10000, 50000, 100000, 500000];

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _handleDeposit() async {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) return;

    final wallet = context.read<WalletProvider>();
    final success = await wallet.depositMoMo(amount: amount);

    if (success && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.surface,
          content: Text(
            'Deposited ${CurrencyFormatter.formatXAF(amount)} via Mobile Money!',
            style: const TextStyle(color: AppTheme.primary),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Mobile Money Deposit',
                style: TextStyle(
                  color: AppTheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: AppTheme.muted),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Instant simulation for MTN MoMo and Orange Money.',
            style: TextStyle(color: AppTheme.muted, fontSize: 13),
          ),
          const SizedBox(height: 20),

          // Quick Chips
          Wrap(
            spacing: 8,
            children: _quickChips.map((val) {
              return ActionChip(
                backgroundColor: AppTheme.background,
                label: Text(
                  CurrencyFormatter.formatXAF(val),
                  style: const TextStyle(
                      color: AppTheme.onSurface, fontSize: 12),
                ),
                onPressed: () {
                  setState(() {
                    _amountController.text = val.toString();
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 18),

          // Custom Input
          TextFormField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: AppTheme.onSurface),
            decoration: const InputDecoration(
              labelText: 'Deposit Amount',
              suffixText: 'XAF',
            ),
          ),
          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: wallet.isTransacting ? null : _handleDeposit,
            child: wallet.isTransacting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Confirm Deposit'),
          ),
        ],
      ),
    );
  }
}

// ── Withdrawal Modal ──────────────────────────────────────────────────────────

class _WithdrawModal extends StatefulWidget {
  const _WithdrawModal();

  @override
  State<_WithdrawModal> createState() => _WithdrawModalState();
}

class _WithdrawModalState extends State<_WithdrawModal> {
  final _amountController = TextEditingController(text: '25000');

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _handleWithdraw() async {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) return;

    final wallet = context.read<WalletProvider>();
    final success = await wallet.withdraw(amount: amount);

    if (success && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.surface,
          content: Text(
            'Withdrawn ${CurrencyFormatter.formatXAF(amount)} to Mobile Money!',
            style: const TextStyle(color: AppTheme.primary),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Withdraw Funds',
                style: TextStyle(
                  color: AppTheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: AppTheme.muted),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Available to withdraw: ${CurrencyFormatter.formatXAF(wallet.availableBalance)}',
            style: const TextStyle(color: AppTheme.muted, fontSize: 13),
          ),
          const SizedBox(height: 20),

          // Input
          TextFormField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: AppTheme.onSurface),
            decoration: const InputDecoration(
              labelText: 'Withdrawal Amount',
              suffixText: 'XAF',
            ),
          ),
          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: wallet.isTransacting ? null : _handleWithdraw,
            child: wallet.isTransacting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Confirm Withdrawal'),
          ),
        ],
      ),
    );
  }
}
