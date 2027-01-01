import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/app_models.dart';
import '../services/orders_api.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_app_bar.dart';
import '../widgets/common_widgets.dart';
import '../widgets/primary_button.dart';

/// V10 - Butiran pesanan (Order detail — e.g. Toner pencetak)
class PesananDetailScreen extends StatefulWidget {
  final String orderId;
  final OrdersApi? ordersApi;

  const PesananDetailScreen({
    super.key,
    required this.orderId,
    this.ordersApi,
  });

  @override
  State<PesananDetailScreen> createState() => _PesananDetailScreenState();
}

class _PesananDetailScreenState extends State<PesananDetailScreen> {
  late final OrdersApi _ordersApi;
  late Future<Order?> _orderFuture;
  bool _isAccepting = false;

  @override
  void initState() {
    super.initState();
    _ordersApi = widget.ordersApi ?? OrdersApi();
    _orderFuture = _loadOrder();
  }

  Future<Order?> _loadOrder() async {
    final orders = await _ordersApi.fetchOrders();
    for (final order in orders) {
      if (order.id == widget.orderId) return order;
    }
    return null;
  }

  void _retry() {
    setState(() {
      _orderFuture = _loadOrder();
    });
  }

  Future<void> _acceptOrder(Order order) async {
    setState(() => _isAccepting = true);
    try {
      final acceptedOrder = await _ordersApi.acceptOrder(order.id);
      if (!mounted) return;
      context.go(
        '/pesanan/${acceptedOrder.id}/diterima',
        extra: acceptedOrder,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is OrdersApiException
                ? error.message
                : 'Unable to accept the order.',
          ),
        ),
      );
      setState(() => _isAccepting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BrandAppBar(
        showBack: true,
        onBack: () => context.go('/pesanan'),
      ),
      body: FutureBuilder<Order?>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _LoadOrderMessage(
              message: 'Order details could not be loaded from the server.',
              onRetry: _retry,
            );
          }

          final order = snapshot.data;
          if (order == null) {
            return _LoadOrderMessage(
              message: 'Order not found.',
              onRetry: () => context.go('/pesanan'),
              retryLabel: 'Back to orders',
            );
          }

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  StatusPill(label: order.statusLabel),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                order.poNumber,
                style: const TextStyle(
                  color: AppColors.grey500,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      DetailRow(label: 'Agency', value: order.agency),
                      const Divider(),
                      DetailRow(
                        label: 'Quantity',
                        value: '${order.quantity} unit',
                      ),
                      const Divider(),
                      DetailRow(
                        label: 'Order amount',
                        value: 'RM${order.amount.toStringAsFixed(2)}',
                        emphasize: true,
                      ),
                      const Divider(),
                      DetailRow(label: 'Status', value: order.statusLabel),
                    ],
                  ),
                ),
              ),
              if (order.status == 'Pesanan baharu') ...[
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: _isAccepting
                      ? 'Accepting order...'
                      : 'Accept order',
                  onPressed: _isAccepting ? null : () => _acceptOrder(order),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              OutlinedButton(
                onPressed: () => context.go('/pesanan'),
                child: const Text('Back to orders'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LoadOrderMessage extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final String retryLabel;

  const _LoadOrderMessage({
    required this.message,
    required this.onRetry,
    this.retryLabel = 'Try again',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: onRetry,
              child: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
