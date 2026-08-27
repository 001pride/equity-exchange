import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/market_provider.dart';
import '../../orders/providers/order_provider.dart';
import '../../portfolio/providers/portfolio_provider.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_atmosphere.dart';

class InstrumentDetailScreen extends StatefulWidget {
  final String symbol;

  const InstrumentDetailScreen({
    super.key,
    required this.symbol,
  });

  @override
  State<InstrumentDetailScreen> createState() => _InstrumentDetailScreenState();
}

class _InstrumentDetailScreenState extends State<InstrumentDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MarketProvider>().selectInstrument(widget.symbol);
    });
  }

  void _openTradeSheet(BuildContext context, OrderSide side) {
    final market = context.read<MarketProvider>();
    final instrument = market.getInstrument(widget.symbol);
    final quote = market.getQuote(widget.symbol);

    if (instrument == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _TradeBottomSheet(
        instrument: instrument,
        initialQuote: quote,
        initialSide: side,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final market = context.watch<MarketProvider>();
    final instrument = market.getInstrument(widget.symbol);
    final quote = market.getQuote(widget.symbol);
    final orderbook = market.getOrderbook(widget.symbol);
    final portfolio = context.watch<PortfolioProvider>();
    final position = instrument != null
        ? portfolio.getPositionByInstrumentId(instrument.id)
        : null;

    if (instrument == null) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: Text(widget.symbol)),
        body: const Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      );
    }

    final lastPrice = quote?.lastPrice ?? 0;
    final bid = quote?.bid ?? 0;
    final ask = quote?.ask ?? 0;
    final spread = quote?.spread ?? 0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text('${instrument.symbol} • BVMAC'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              market.fetchOrderbook(widget.symbol);
            },
          ),
        ],
      ),
      body: AppAtmosphere(
        child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Company Header
              Text(
                instrument.name,
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),

              // Live Price
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    CurrencyFormatter.formatXAF(lastPrice),
                    style: const TextStyle(
                      color: AppTheme.onSurface,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'REALTIME',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Quote Details Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildQuoteMetric('Best Bid', CurrencyFormatter.formatXAF(bid),
                        AppTheme.positive),
                    Container(
                      width: 1,
                      height: 36,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    _buildQuoteMetric('Best Ask', CurrencyFormatter.formatXAF(ask),
                        AppTheme.negative),
                    Container(
                      width: 1,
                      height: 36,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    _buildQuoteMetric(
                        'Spread', CurrencyFormatter.formatXAF(spread), AppTheme.muted),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Position status (if user holds shares)
              if (position != null && position.quantity > 0) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your Position',
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${position.quantity} Shares @ ${CurrencyFormatter.formatXAF(position.averageCost)}',
                            style: const TextStyle(
                              color: AppTheme.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Unrealized PnL',
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            CurrencyFormatter.formatSignedXAF(
                                position.unrealizedPnL(lastPrice)),
                            style: TextStyle(
                              color: position.unrealizedPnL(lastPrice) >= 0
                                  ? AppTheme.positive
                                  : AppTheme.negative,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Orderbook Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Orderbook Depth (L2)',
                    style: TextStyle(
                      color: AppTheme.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Lot Size: ${instrument.lotSize}',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Orderbook Ladder Table
              _buildOrderbookView(orderbook),
              const SizedBox(height: 24),

              // Instrument Specifications
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _buildSpecRow('Symbol', instrument.symbol),
                    const Divider(color: Colors.white10, height: 16),
                    _buildSpecRow('ISIN', instrument.isin ?? '--'),
                    const Divider(color: Colors.white10, height: 16),
                    _buildSpecRow('Sector', instrument.sector ?? '--'),
                    const Divider(color: Colors.white10, height: 16),
                    _buildSpecRow('Exchange', instrument.exchange),
                    const Divider(color: Colors.white10, height: 16),
                    _buildSpecRow('Currency', instrument.currency),
                  ],
                ),
              ),
              const SizedBox(height: 90), // Spacing for bottom buttons
            ],
          ),
        ),
        ),
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.positive,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => _openTradeSheet(context, OrderSide.buy),
                  child: const Text('BUY'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.negative,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _openTradeSheet(context, OrderSide.sell),
                  child: const Text('SELL'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuoteMetric(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppTheme.muted, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppTheme.muted, fontSize: 13),
        ),
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildOrderbookView(Orderbook? orderbook) {
    if (orderbook == null ||
        (orderbook.bids.isEmpty && orderbook.asks.isEmpty)) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(
          child: Text(
            'Waiting for orderbook depth...',
            style: TextStyle(color: AppTheme.muted, fontSize: 13),
          ),
        ),
      );
    }

    final bids = orderbook.bids.take(5).toList();
    final asks = orderbook.asks.take(5).toList();
    final maxQty = orderbook.maxQuantity > 0 ? orderbook.maxQuantity : 1;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          // Table Header
          const Row(
            children: [
              Expanded(
                child: Text(
                  'BID QTY / PRICE',
                  style: TextStyle(color: AppTheme.muted, fontSize: 11),
                ),
              ),
              Expanded(
                child: Text(
                  'ASK PRICE / QTY',
                  textAlign: TextAlign.right,
                  style: TextStyle(color: AppTheme.muted, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Levels rows
          for (int i = 0; i < 5; i++) ...[
            Row(
              children: [
                // Bid Side (Green)
                Expanded(
                  child: i < bids.length
                      ? Stack(
                          children: [
                            FractionallySizedBox(
                              widthFactor:
                                  (bids[i].quantity / maxQty).clamp(0.05, 1.0),
                              child: Container(
                                height: 24,
                                decoration: BoxDecoration(
                                  color: AppTheme.positive
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 3),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${bids[i].quantity}',
                                    style: const TextStyle(
                                      color: AppTheme.onSurface,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    CurrencyFormatter.formatXAF(bids[i].price,
                                        showSymbol: false),
                                    style: const TextStyle(
                                      color: AppTheme.positive,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : const SizedBox(height: 24),
                ),
                const SizedBox(width: 8),

                // Ask Side (Red)
                Expanded(
                  child: i < asks.length
                      ? Stack(
                          alignment: Alignment.centerRight,
                          children: [
                            FractionallySizedBox(
                              widthFactor:
                                  (asks[i].quantity / maxQty).clamp(0.05, 1.0),
                              child: Container(
                                height: 24,
                                decoration: BoxDecoration(
                                  color: AppTheme.negative
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 3),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    CurrencyFormatter.formatXAF(asks[i].price,
                                        showSymbol: false),
                                    style: const TextStyle(
                                      color: AppTheme.negative,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${asks[i].quantity}',
                                    style: const TextStyle(
                                      color: AppTheme.onSurface,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : const SizedBox(height: 24),
                ),
              ],
            ),
            if (i < 4) const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

// ── Trade Order Bottom Sheet ──────────────────────────────────────────────────

class _TradeBottomSheet extends StatefulWidget {
  final Instrument instrument;
  final Quote? initialQuote;
  final OrderSide initialSide;

  const _TradeBottomSheet({
    required this.instrument,
    this.initialQuote,
    required this.initialSide,
  });

  @override
  State<_TradeBottomSheet> createState() => _TradeBottomSheetState();
}

class _TradeBottomSheetState extends State<_TradeBottomSheet> {
  late OrderSide _side;
  OrderType _type = OrderType.limit;
  int _quantity = 1;
  late TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _side = widget.initialSide;
    final defaultPrice = _side == OrderSide.buy
        ? (widget.initialQuote?.ask ?? 50000)
        : (widget.initialQuote?.bid ?? 50000);
    _priceController = TextEditingController(text: defaultPrice.toString());
  }

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    final orderProvider = context.read<OrderProvider>();
    final limitPrice = _type == OrderType.limit
        ? int.tryParse(_priceController.text.trim())
        : null;

    final order = await orderProvider.placeOrder(
      instrumentId: widget.instrument.id,
      symbol: widget.instrument.symbol,
      side: _side,
      type: _type,
      quantity: _quantity,
      limitPrice: limitPrice,
    );

    if (order != null && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.surface,
          content: Text(
            '${_side.name.toUpperCase()} order for $_quantity ${widget.instrument.symbol} placed!',
            style: const TextStyle(color: AppTheme.primary),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final limitPrice = int.tryParse(_priceController.text.trim()) ?? 0;
    final estimatedTotal = limitPrice * _quantity;
    final estimatedFee = (estimatedTotal * 5) ~/ 1000;
    final totalCostWithFee = estimatedTotal + (estimatedFee < 100 ? 100 : estimatedFee);

    final hasSufficientFunds = _side == OrderSide.sell ||
        _type == OrderType.market ||
        wallet.availableBalance >= totalCostWithFee;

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
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Trade ${widget.instrument.symbol}',
                style: const TextStyle(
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
          const SizedBox(height: 14),

          // BUY / SELL toggle
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _side = OrderSide.buy;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _side == OrderSide.buy
                          ? AppTheme.positive
                          : AppTheme.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        'BUY',
                        style: TextStyle(
                          color: _side == OrderSide.buy
                              ? Colors.black
                              : AppTheme.muted,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _side = OrderSide.sell;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _side == OrderSide.sell
                          ? AppTheme.negative
                          : AppTheme.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        'SELL',
                        style: TextStyle(
                          color: _side == OrderSide.sell
                              ? Colors.white
                              : AppTheme.muted,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // MARKET / LIMIT selector
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('Limit Order'),
                  selected: _type == OrderType.limit,
                  selectedColor: AppTheme.primary.withValues(alpha: 0.2),
                  onSelected: (_) {
                    setState(() {
                      _type = OrderType.limit;
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: const Text('Market Order'),
                  selected: _type == OrderType.market,
                  selectedColor: AppTheme.primary.withValues(alpha: 0.2),
                  onSelected: (_) {
                    setState(() {
                      _type = OrderType.market;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Price field (if LIMIT)
          if (_type == OrderType.limit) ...[
            const Text(
              'Limit Price (XAF)',
              style: TextStyle(color: AppTheme.muted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: AppTheme.onSurface),
              decoration: const InputDecoration(
                suffixText: 'XAF',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
          ],

          // Quantity Stepper
          const Text(
            'Quantity (Shares)',
            style: TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              IconButton.outlined(
                icon: const Icon(Icons.remove),
                onPressed: _quantity > widget.instrument.lotSize
                    ? () {
                        setState(() {
                          _quantity -= widget.instrument.lotSize;
                        });
                      }
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      '$_quantity',
                      style: const TextStyle(
                        color: AppTheme.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.outlined(
                icon: const Icon(Icons.add),
                onPressed: () {
                  setState(() {
                    _quantity += widget.instrument.lotSize;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Estimated total breakdown
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Available Cash',
                        style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                    Text(
                      CurrencyFormatter.formatXAF(wallet.availableBalance),
                      style: const TextStyle(
                          color: AppTheme.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Estimated Total + Fee',
                        style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                    Text(
                      _type == OrderType.limit
                          ? CurrencyFormatter.formatXAF(totalCostWithFee)
                          : 'Market Fill',
                      style: const TextStyle(
                          color: AppTheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Error banner
          if (orderProvider.errorMessage != null) ...[
            Text(
              orderProvider.errorMessage!,
              style: const TextStyle(color: AppTheme.negative, fontSize: 12),
            ),
            const SizedBox(height: 12),
          ],

          // Submit button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _side == OrderSide.buy
                  ? AppTheme.positive
                  : AppTheme.negative,
              foregroundColor:
                  _side == OrderSide.buy ? Colors.black : Colors.white,
            ),
            onPressed: (orderProvider.isSubmitting || !hasSufficientFunds)
                ? null
                : _submitOrder,
            child: orderProvider.isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    !hasSufficientFunds
                        ? 'Insufficient Funds'
                        : 'Confirm ${_side.name.toUpperCase()} Order',
                  ),
          ),
        ],
      ),
    );
  }
}
