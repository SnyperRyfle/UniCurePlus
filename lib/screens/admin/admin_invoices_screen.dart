import 'package:flutter/material.dart';

import '../../models/app_models.dart';
import '../../services/invoices_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_nav.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';

class AdminInvoicesScreen extends StatefulWidget {
  final InvoicesApi? invoicesApi;

  const AdminInvoicesScreen({super.key, this.invoicesApi});

  @override
  State<AdminInvoicesScreen> createState() => _AdminInvoicesScreenState();
}

class _AdminInvoicesScreenState extends State<AdminInvoicesScreen> {
  late final InvoicesApi _api;
  late Future<List<Invoice>> _future;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _api = widget.invoicesApi ?? InvoicesApi();
    _future = _api.fetchAdminInvoices();
  }

  void _reload() {
    setState(() {
      _future = _api.fetchAdminInvoices();
    });
  }

  ProcurementQueue<Invoice> _unpaidQueue(List<Invoice> invoices) {
    return ProcurementQueue<Invoice>(
      invoices.where((invoice) => invoice.status == 'Dihantar'),
    );
  }

  Future<void> _processNext(List<Invoice> invoices) async {
    final invoice = _unpaidQueue(invoices).dequeue();
    if (invoice != null) await _markPaid(invoice);
  }

  Future<void> _markPaid(Invoice invoice) async {
    setState(() => _working = true);
    try {
      final paidInvoice = await _api.markInvoicePaid(invoice.id);
      ActionHistoryStack.instance.push(
        AdminActionRecord(
          title: 'Invois dibayar',
          subtitle:
              '${paidInvoice.invoiceNo} · RM${paidInvoice.amount.toStringAsFixed(2)}',
          timestamp: DateTime.now(),
        ),
      );
      if (mounted) _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 3),
      body: FutureBuilder<List<Invoice>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorView(onRetry: _reload);
          }
          final invoices = snapshot.data ?? const <Invoice>[];
          final queue = _unpaidQueue(invoices);
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              const Text(
                'Penyelesaian invois',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.queue),
                  title: const Text(
                    'Proses Giliran (FIFO)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${queue.length} invois menunggu bayaran'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: queue.isEmpty || _working
                      ? null
                      : () => _processNext(invoices),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (invoices.isEmpty)
                const Center(child: Text('Tiada invois untuk dipaparkan'))
              else
                ...invoices.map(
                  (invoice) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Card(
                      child: ExpansionTile(
                        title: Text(
                          invoice.invoiceNo,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${invoice.orderRef} · ${invoice.companyName ?? '-'}',
                        ),
                        trailing: StatusPill(label: invoice.status),
                        childrenPadding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          DetailRow(
                            label: 'Syarikat',
                            value: invoice.companyName ?? '-',
                          ),
                          DetailRow(
                              label: 'Agensi', value: invoice.agency ?? '-'),
                          DetailRow(label: 'Tarikh', value: invoice.date),
                          DetailRow(
                            label: 'Jumlah',
                            value: 'RM${invoice.amount.toStringAsFixed(2)}',
                            emphasize: true,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          StatusTimeline(steps: invoice.buildTimelineSteps()),
                          if (invoice.status == 'Dihantar') ...[
                            const SizedBox(height: AppSpacing.md),
                            ElevatedButton(
                              onPressed:
                                  _working ? null : () => _markPaid(invoice),
                              child: const Text('Tandakan dibayar'),
                            ),
                          ],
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
            const Text('Invois tidak dapat dimuat.'),
            TextButton(onPressed: onRetry, child: const Text('Cuba lagi')),
          ],
        ),
      );
}
