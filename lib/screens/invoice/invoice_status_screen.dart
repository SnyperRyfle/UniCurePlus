import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/invoice_store.dart';
import '../../models/app_models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';

/// V13 - Status invois (Invoice status)
class InvoiceStatusScreen extends StatefulWidget {
  final String invoiceId;

  const InvoiceStatusScreen({super.key, required this.invoiceId});

  @override
  State<InvoiceStatusScreen> createState() => _InvoiceStatusScreenState();
}

class _InvoiceStatusScreenState extends State<InvoiceStatusScreen> {
  bool _checkedRemote = false;

  Invoice? _findInvoice(Object? routeInvoice) {
    if (routeInvoice is Invoice && routeInvoice.id == widget.invoiceId) {
      return routeInvoice;
    }
    if (routeInvoice is Invoice) {
      return routeInvoice;
    }
    for (final invoice in InvoiceStore.instance.invoices) {
      if (invoice.id == widget.invoiceId) {
        return invoice;
      }
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedRemote) return;
    _checkedRemote = true;

    final routeInvoice = GoRouterState.of(context).extra;
    if (_findInvoice(routeInvoice) == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          InvoiceStore.instance.loadInvoices();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final routeInvoice = GoRouterState.of(context).extra;

    return Scaffold(
      appBar: BrandAppBar(showBack: true, onBack: () => context.go('/invois')),
      body: AnimatedBuilder(
        animation: InvoiceStore.instance,
        builder: (context, _) {
          final inv = _findInvoice(routeInvoice);

          if (inv == null) {
            if (InvoiceStore.instance.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Invois tidak dijumpai.',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    if (InvoiceStore.instance.loadError != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        InvoiceStore.instance.loadError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    SecondaryButton(
                      label: 'Kembali ke invois',
                      onPressed: () => context.go('/invois'),
                    ),
                  ],
                ),
              ),
            );
          }

          final isDraft = inv.status == 'Draf';
          final isPaid = inv.status == 'Dibayar';
          final isSubmitted = !isDraft;
          final timeline = [
            TimelineStep(
              title: 'Invois disediakan',
              subtitle: inv.date,
              done: true,
            ),
            TimelineStep(
              title: 'Invois dihantar',
              subtitle: isSubmitted ? inv.date : 'Belum dihantar',
              done: isSubmitted,
            ),
            TimelineStep(
              title: 'Semakan kewangan',
              subtitle: isPaid
                  ? 'Selesai'
                  : isDraft
                  ? 'Menunggu penghantaran'
                  : 'Dalam proses',
              done: isPaid,
            ),
            TimelineStep(
              title: 'Pembayaran',
              subtitle: isPaid
                  ? 'Dibayar'
                  : isDraft
                  ? 'Menunggu penghantaran'
                  : 'Menunggu',
              done: isPaid,
            ),
          ];

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Status invois',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                  ),
                  StatusPill(label: inv.status),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(inv.invoiceNo,
                  style:
                  const TextStyle(color: AppColors.grey500, fontSize: 12)),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      DetailRow(label: 'Rujukan pesanan', value: inv.orderRef),
                      const Divider(),
                      DetailRow(label: 'Tarikh invois', value: inv.date),
                      const Divider(),
                      DetailRow(
                        label: 'Jumlah invois',
                        value: 'RM${inv.amount.toStringAsFixed(2)}',
                        emphasize: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionLabel('Status pembayaran'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: StatusTimeline(steps: timeline),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              SecondaryButton(
                label: 'Kembali ke invois',
                onPressed: () => context.go('/invois'),
              ),
            ],
          );
        },
      ),
    );
  }
}