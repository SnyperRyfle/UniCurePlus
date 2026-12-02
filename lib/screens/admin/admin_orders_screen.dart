import 'package:flutter/material.dart';

import '../../models/app_models.dart';
import '../../services/orders_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_nav.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';

class AdminOrdersScreen extends StatefulWidget {
  final OrdersApi? ordersApi;

  const AdminOrdersScreen({super.key, this.ordersApi});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  late final OrdersApi _api;
  late Future<List<Order>> _future;

  @override
  void initState() {
    super.initState();
    _api = widget.ordersApi ?? OrdersApi();
    _future = _api.fetchAdminOrders();
  }

  void _reload() {
    setState(() {
      _future = _api.fetchAdminOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 2),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorView(onRetry: _reload);
          }
          final orders = snapshot.data ?? const <Order>[];
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              const Text(
                'Pesanan tempatan',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (orders.isEmpty)
                const Center(child: Text('Tiada pesanan dikeluarkan'))
              else
                ...orders.map(
                  (order) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Card(
                      child: ExpansionTile(
                        title: Text(
                          order.poNumber,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${order.title} · ${order.companyName ?? '-'}',
                        ),
                        trailing: StatusPill(label: order.status),
                        childrenPadding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          DetailRow(
                            label: 'Agensi',
                            value: order.agency,
                          ),
                          DetailRow(
                            label: 'Pembekal',
                            value: order.companyName ?? '-',
                          ),
                          DetailRow(
                            label: 'Kuantiti',
                            value: '${order.quantity} unit',
                          ),
                          DetailRow(
                            label: 'Jumlah',
                            value: 'RM${order.amount.toStringAsFixed(2)}',
                            emphasize: true,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          StatusTimeline(steps: order.buildTimelineSteps()),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Pesanan tidak dapat dimuat.'),
            TextButton(onPressed: onRetry, child: const Text('Cuba lagi')),
          ],
        ),
      );
}
