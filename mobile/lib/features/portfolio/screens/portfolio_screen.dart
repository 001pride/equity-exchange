import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/portfolio_provider.dart';
import '../../instruments/providers/market_provider.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';

class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PortfolioProvider>().fetchPositions();
      context.read<MarketProvider>().fetchInstruments();
      context.read<WalletProvider>().fetchWallets();
    });
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = context.watch<PortfolioProvider>();
    final market = context.watch<MarketProvider>();
    final wallet = context.watch<WalletProvider>();

    final totalHoldingsValue =
        portfolio.calculateTotalHoldingsValue(market.quotes);
    final totalPnL = portfolio.calculateTotalUnrealizedPnL(market.quotes);
    final totalPnLPercent =
        portfolio.calculateTotalUnrealizedPnLPercent(market.quotes);
    final totalNetWorth = wallet.totalBalance + totalHoldingsValue;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Portfolio'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              portfolio.fetchPositions();
              market.fetchInstruments();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: AppTheme.surface,
          onRefresh: () async {
            await Future.wait([
              portfolio.fetchPositions(),
              market.fetchInstruments(),
              wallet.fetchWallets(),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Total Net Worth Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.surface,
                        AppTheme.surface.withValues(alpha: 0.8),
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
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        'Total Portfolio Net Worth',
                        style: TextStyle(
                          color: AppTheme.muted,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        CurrencyFormatter.formatXAF(totalNetWorth),
                        style: const TextStyle(
                          color: AppTheme.onSurface,
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: Colors.white10),
                      const SizedBox(height: 12),

                      // Holdings vs PnL
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Holdings Valuation',
                                style: TextStyle(
                                    color: AppTheme.muted, fontSize: 11),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                CurrencyFormatter.formatXAF(totalHoldingsValue),
                                style: const TextStyle(
                                  color: AppTheme.onSurface,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Unrealized Return',
                                style: TextStyle(
                                    color: AppTheme.muted, fontSize: 11),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    CurrencyFormatter.formatSignedXAF(totalPnL),
                                    style: TextStyle(
                                      color: totalPnL >= 0
                                          ? AppTheme.positive
                                          : AppTheme.negative,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '(${CurrencyFormatter.formatPercent(totalPnLPercent)})',
                                    style: TextStyle(
                                      color: totalPnL >= 0
                                          ? AppTheme.positive
                                          : AppTheme.negative,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Positions List Title
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Open Holdings',
                      style: TextStyle(
                        color: AppTheme.onSurface,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.filter_list_rounded, size: 18),
                      label: const Text('Filter'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Positions content
                if (portfolio.isLoading && portfolio.positions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    ),
                  )
                else if (portfolio.positions.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.pie_chart_outline_rounded,
                            size: 48, color: AppTheme.muted),
                        const SizedBox(height: 16),
                        const Text(
                          'No stock holdings yet',
                          style: TextStyle(
                            color: AppTheme.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Browse active BVMAC instruments and place your first order.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.muted, fontSize: 13),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () => context.go('/markets'),
                          child: const Text('Browse Markets'),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: portfolio.positions.length,
                    itemBuilder: (context, index) {
                      final pos = portfolio.positions[index];
                      final quote = market.getQuote(pos.symbol);
                      return _buildPositionCard(context, pos, quote);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPositionCard(
      BuildContext context, Position position, Quote? quote) {
    final marketPrice = quote?.lastPrice ?? position.averageCost;
    final curValue = position.currentValue(marketPrice);
    final pnl = position.unrealizedPnL(marketPrice);
    final pnlPercent = position.unrealizedPnLPercent(marketPrice);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            context.push('/instruments/${position.symbol}');
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Top Row: Symbol & Value
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          position.symbol,
                          style: const TextStyle(
                            color: AppTheme.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '• ${position.quantity} shares',
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      CurrencyFormatter.formatXAF(curValue),
                      style: const TextStyle(
                        color: AppTheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Bottom Row: Avg Cost vs Live PnL
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Avg: ${CurrencyFormatter.formatXAF(position.averageCost, showSymbol: false)} | Mkt: ${CurrencyFormatter.formatXAF(marketPrice, showSymbol: false)}',
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          CurrencyFormatter.formatSignedXAF(pnl),
                          style: TextStyle(
                            color: pnl >= 0
                                ? AppTheme.positive
                                : AppTheme.negative,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '(${CurrencyFormatter.formatPercent(pnlPercent)})',
                          style: TextStyle(
                            color: pnl >= 0
                                ? AppTheme.positive
                                : AppTheme.negative,
                            fontSize: 11,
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
        ),
      ),
    );
  }
}
