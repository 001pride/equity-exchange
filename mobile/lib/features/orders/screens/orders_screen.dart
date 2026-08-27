import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_atmosphere.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().fetchOrders();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

Future<void> _confirmCancelOrder(BuildContext context, Order order) async {
  // Capture context-dependent values BEFORE the async gap
  final orderProvider = context.read<OrderProvider>();
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppTheme.surface,
      title: const Text('Cancel Order',
          style: TextStyle(color: AppTheme.onSurface)),
      content: Text(
        'Are you sure you want to cancel your ${order.side.name.toUpperCase()} order for ${order.quantity} ${order.instrument?.symbol ?? 'shares'}?',
        style: const TextStyle(color: AppTheme.muted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Keep Order',
              style: TextStyle(color: AppTheme.muted)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.negative,
            foregroundColor: Colors.white,
            minimumSize: const Size(100, 40),
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Cancel Order'),
        ),
      ],
    ),
  );

  if (confirmed == true && mounted) {
    final success = await orderProvider.cancelOrder(order.id);
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.surface,
        content: Text(
          success ? 'Order cancelled successfully' : 'Failed to cancel order',
          style: TextStyle(
            color: success ? AppTheme.primary : AppTheme.negative,
          ),
        ),
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final openOrders = orderProvider.openOrders;
    final historyOrders = orderProvider.orderHistory;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Orders & Activity'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => orderProvider.fetchOrders(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primary,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.muted,
          tabs: [
            Tab(text: 'Open Orders (${openOrders.length})'),
            Tab(text: 'Order History (${historyOrders.length})'),
          ],
        ),
      ),
      body: AppAtmosphere(
        child: RefreshIndicator(
        color: AppTheme.primary,
        backgroundColor: AppTheme.surface,
        onRefresh: () => orderProvider.fetchOrders(),
        child: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Open Orders
            _buildOrderList(
              orders: openOrders,
              emptyMessage: 'No active or resting orders.',
              isOpenTab: true,
            ),

            // Tab 2: Order History
            _buildOrderList(
              orders: historyOrders,
              emptyMessage: 'No past order executions.',
              isOpenTab: false,
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildOrderList({
    required List<Order> orders,
    required String emptyMessage,
    required bool isOpenTab,
  }) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.receipt_long_outlined,
                  size: 48, color: AppTheme.muted),
              const SizedBox(height: 16),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.muted, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return _buildOrderCard(context, order, isOpenTab);
      },
    );
  }

  Widget _buildOrderCard(BuildContext context, Order order, bool isOpenTab) {
    final isBuy = order.side == OrderSide.buy;
    final symbol = order.instrument?.symbol ?? 'EQUITY';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            context.push('/orders/${order.id}');
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row: Symbol + Side badge + Status Pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        // Side pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isBuy
                                ? AppTheme.positive.withValues(alpha: 0.15)
                                : AppTheme.negative.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            order.side.name.toUpperCase(),
                            style: TextStyle(
                              color: isBuy
                                  ? AppTheme.positive
                                  : AppTheme.negative,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          symbol,
                          style: const TextStyle(
                            color: AppTheme.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '• ${order.type.name.toUpperCase()}',
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),

                    // Status Pill
                    _buildStatusPill(order.status),
                  ],
                ),
                const SizedBox(height: 12),

                // Order details
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Qty Filled',
                            style: TextStyle(
                                color: AppTheme.muted, fontSize: 11)),
                        const SizedBox(height: 2),
                        Text(
                          '${order.filledQuantity} / ${order.quantity} shs',
                          style: const TextStyle(
                            color: AppTheme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Text('Order Price',
                            style: TextStyle(
                                color: AppTheme.muted, fontSize: 11)),
                        const SizedBox(height: 2),
                        Text(
                          order.limitPrice != null
                              ? CurrencyFormatter.formatXAF(order.limitPrice!)
                              : 'Market',
                          style: const TextStyle(
                            color: AppTheme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Placed Time',
                            style: TextStyle(
                                color: AppTheme.muted, fontSize: 11)),
                        const SizedBox(height: 2),
                        Text(
                          DateFormatter.formatShortTime(order.createdAt),
                          style: const TextStyle(
                            color: AppTheme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Cancel button for resting open orders
                if (isOpenTab && order.isOpen) ...[
                  const SizedBox(height: 14),
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.negative,
                        side: const BorderSide(color: AppTheme.negative),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () => _confirmCancelOrder(context, order),
                      child: const Text('Cancel Order',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPill(OrderStatus status) {
    Color color;
    switch (status) {
      case OrderStatus.filled:
        color = AppTheme.positive;
        break;
      case OrderStatus.partiallyFilled:
      case OrderStatus.open:
      case OrderStatus.pending:
        color = Colors.orange;
        break;
      case OrderStatus.cancelled:
        color = AppTheme.muted;
        break;
      case OrderStatus.rejected:
        color = AppTheme.negative;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
