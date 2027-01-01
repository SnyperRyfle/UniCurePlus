import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/app_models.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_app_bar.dart';
import '../widgets/common_widgets.dart';
import '../widgets/primary_button.dart';

/// V19 - Pesanan diterima pembekal (Order accepted by supplier)
class PesananAcceptedScreen extends StatelessWidget {
  final String orderId;
  final Order? order;

  const PesananAcceptedScreen({
    super.key,
    required this.orderId,
    this.order,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BrandAppBar(
        showBack: true,
        onBack: () => context.go('/pesanan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.brandPurple, width: 2),
              ),
              child: const Icon(Icons.check, size: 36),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Center(
            child: Text('Order accepted',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: Text(orderId,
                style: const TextStyle(color: AppColors.grey500, fontSize: 12)),
          ),
          const SizedBox(height: AppSpacing.xl),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  DetailRow(
                    label: 'Item',
                    value: order?.title ?? '-',
                  ),
                  const Divider(),
                  DetailRow(
                    label: 'Quantity',
                    value: order == null ? '-' : '${order!.quantity} unit',
                  ),
                  const Divider(),
                  DetailRow(
                      label: 'Order amount',
                      value: order == null
                          ? '-'
                          : 'RM${order!.amount.toStringAsFixed(2)}',
                      emphasize: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Next steps'),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: StatusTimeline(
                steps: [
                  TimelineStep(
                    title: 'Order accepted',
                    subtitle: 'Completed',
                    done: true,
                  ),
                  TimelineStep(
                    title: 'Goods delivery',
                    subtitle: 'Prepare delivery',
                    done: false,
                  ),
                  TimelineStep(
                    title: 'Invoice preparation',
                    subtitle: 'After delivery',
                    done: false,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Prepare invoice',
            onPressed: () => context.go('/invois/baru'),
          ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: 'Back to home',
            onPressed: () => context.go('/home'),
          ),
        ],
      ),
    );
  }
}