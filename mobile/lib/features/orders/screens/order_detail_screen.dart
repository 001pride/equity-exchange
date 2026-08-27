import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_atmosphere.dart';

class OrderDetailScreen extends StatelessWidget {
  final String orderId;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
  });

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final order = orderProvider.getOrderById(orderId);

    if (order == null) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Order Details')),
        body: const Center(
          child: Text('Order not found', style: TextStyle(color: AppTheme.muted)),
        ),
      );
    }

    final isBuy = order.side == OrderSide.buy;
    final totalFilledValue = order.averageFillPrice != null
        ? order.averageFillPrice! * order.filledQuantity
        : 0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text('${order.instrument?.symbol ?? 'Order'} Receipt'),
      ),
      body: AppAtmosphere(
        child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Execution status hero
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      order.isFilled
                          ? Icons.check_circle_rounded
                          : order.isCancelled
                              ? Icons.cancel_rounded
                              : Icons.schedule_rounded,
                      size: 48,
                      color: order.isFilled
                          ? AppTheme.positive
                          : order.isCancelled
                              ? AppTheme.muted
                              : Colors.orange,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${order.side.name.toUpperCase()} ${order.instrument?.symbol ?? ''}',
                      style: const TextStyle(
                        color: AppTheme.onSurface,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Status: ${order.status.name.toUpperCase()}',
                      style: TextStyle(
                        color: order.isFilled
                            ? AppTheme.positive
                            : AppTheme.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Order Summary Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Order Specifications',
                      style: TextStyle(
                        color: AppTheme.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildRow('Side', order.side.name.toUpperCase(),
                        color: isBuy ? AppTheme.positive : AppTheme.negative),
                    const Divider(color: Colors.white10, height: 16),
                    _buildRow('Type', order.type.name.toUpperCase()),
                    const Divider(color: Colors.white10, height: 16),
                    _buildRow('Quantity Requested', '${order.quantity} shares'),
                    const Divider(color: Colors.white10, height: 16),
                    _buildRow('Quantity Filled', '${order.filledQuantity} shares'),
                    const Divider(color: Colors.white10, height: 16),
                    _buildRow(
                      'Limit Price',
                      order.limitPrice != null
                          ? CurrencyFormatter.formatXAF(order.limitPrice!)
                          : 'Market',
                    ),
                    const Divider(color: Colors.white10, height: 16),
                    _buildRow(
                      'Average Fill Price',
                      order.averageFillPrice != null
                          ? CurrencyFormatter.formatXAF(order.averageFillPrice!)
                          : '--',
                    ),
                    const Divider(color: Colors.white10, height: 16),
                    _buildRow(
                      'Total Fill Value',
                      totalFilledValue > 0
                          ? CurrencyFormatter.formatXAF(totalFilledValue)
                          : '--',
                    ),
                    const Divider(color: Colors.white10, height: 16),
                    _buildRow('Created At', DateFormatter.formatDateTime(order.createdAt)),
                    const Divider(color: Colors.white10, height: 16),
                    _buildRow('Order ID', order.id.substring(0, 8), isMono: true),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Execution Trades
              if (order.trades.isNotEmpty) ...[
                const Text(
                  'Execution Fills (Trades)',
                  style: TextStyle(
                    color: AppTheme.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: order.trades.length,
                  itemBuilder: (context, index) {
                    final trade = order.trades[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${trade.quantity} shs @ ${CurrencyFormatter.formatXAF(trade.price)}',
                                style: const TextStyle(
                                  color: AppTheme.onSurface,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Fee: ${CurrencyFormatter.formatXAF(trade.fee)}',
                                style: const TextStyle(
                                    color: AppTheme.muted, fontSize: 11),
                              ),
                            ],
                          ),
                          Text(
                            DateFormatter.formatTime(trade.executedAt),
                            style: const TextStyle(
                              color: AppTheme.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value,
      {Color? color, bool isMono = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppTheme.muted, fontSize: 13),
        ),
        Text(
          value,
          style: TextStyle(
            color: color ?? AppTheme.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: isMono ? 'monospace' : null,
          ),
        ),
      ],
    );
  }
}
