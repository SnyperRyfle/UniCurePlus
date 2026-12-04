import 'package:flutter/material.dart';

import '../../models/app_models.dart';
import '../../services/orders_api.dart';
import '../../services/tenders_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_nav.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';

class AdminTendersScreen extends StatefulWidget {
  final TendersApi? tendersApi;
  final OrdersApi? ordersApi;

  const AdminTendersScreen({
    super.key,
    this.tendersApi,
    this.ordersApi,
  });

  @override
  State<AdminTendersScreen> createState() => _AdminTendersScreenState();
}

class _AdminTendersScreenState extends State<AdminTendersScreen> {
  //status filter option for the admins tender list
  static const List<String> _filters = [
    'Semua',
    'Dihantar',
    'Berjaya',
    'Tidak berjaya'
  ];

  late final TendersApi _tendersApi;
  late final OrdersApi _ordersApi;
  late Future<List<Tender>> _future;
  bool _working = false;
  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _tendersApi = widget.tendersApi ?? TendersApi();
    _ordersApi = widget.ordersApi ?? OrdersApi();
    _future = _tendersApi.fetchAdminTenders();
  }

  void _reload() {
    setState(() {
      _future = _tendersApi.fetchAdminTenders();
    });
  }

  //refreshing a callback compatible with a RefreshIndicator widget
  Future<void> _refresh() async {
    final next = _tendersApi.fetchAdminTenders();
    setState((){
      _future = next;
    });
    await next;
  }

  ProcurementQueue<Tender> _pendingQueue(List<Tender> tenders) {
    return ProcurementQueue<Tender>(
      tenders.where((tender) => tender.status == 'Dihantar'),
    );
  }

  Future<void> _reviewNext(List<Tender> tenders) async {
    final nextTender = _pendingQueue(tenders).dequeue();
    if (nextTender == null) return;
    await _showEvaluationDialog(nextTender);
  }

  Future<void> _showEvaluationDialog(Tender tender) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Semakan tawaran'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tender.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DetailRow(
                label: 'Pembekal',
                value: tender.companyName ?? '-',
              ),
              DetailRow(
                label: 'No. SSM',
                value: tender.registrationNo ?? '-',
              ),
              DetailRow(
                label: 'Kategori',
                value: tender.category ?? '-',
              ),
              DetailRow(
                label: 'ID Pelawaan',
                value: tender.invitationId ?? '-',
              ),
              DetailRow(
                label: 'Tarikh Hantar',
                value: tender.submittedDate,
              ),
              DetailRow(
                label: 'Jumlah Tawaran',
                value: 'RM${tender.amount.toStringAsFixed(2)}',
                emphasize: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          TextButton(
            onPressed: _working
                ? null
                : () {
                    Navigator.pop(context);
                    _evaluate(tender, 'Tidak berjaya');
                  },
            child: const Text('Tolak'),
          ),
          FilledButton(
            onPressed: _working
                ? null
                : () {
                    Navigator.pop(context);
                    _evaluate(tender, 'Berjaya');
                  },
            child: const Text('Terima'),
          ),
        ],
      ),
    );
  }

  Future<void> _evaluate(Tender tender, String status) async {
    setState(() => _working = true);
    try {
      await _tendersApi.evaluateTender(tenderId: tender.id, status: status);
      ActionHistoryStack.instance.push(
        AdminActionRecord(
          title: 'Keputusan tawaran',
          subtitle: '${tender.title} · $status',
          timestamp: DateTime.now(),
        ),
      );
      if (mounted) _reload();
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _issueOrder(Tender tender) async {
    final quantity = await showDialog<int>(
      context: context,
      builder: (context) => _QuantityDialog(),
    );
    if (quantity == null) return;

    setState(() => _working = true);
    try {
      final order = await _ordersApi.issueOrder(
        tenderId: tender.id,
        quantity: quantity,
      );
      ActionHistoryStack.instance.push(
        AdminActionRecord(
          title: 'Pesanan dikeluarkan',
          subtitle: '${order.title} · ${order.poNumber}',
          timestamp: DateTime.now(),
        ),
      );
      if (mounted) _reload();
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString())),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 1),
      body: FutureBuilder<List<Tender>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _LoadError(onRetry: _reload);
          }
          final tenders = snapshot.data ?? const <Tender>[];
          final queue = _pendingQueue(tenders);
          final visibleTenders = _selectedFilter == 'Semua'
            ? tenders
            : tenders.where((tender) => tender.status == _selectedFilter).toList(growable: false);

return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                const Text(
                  'Penilaian tawaran',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.queue),
                    title: const Text(
                      'Semak Giliran (FIFO)',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${queue.length} tawaran menunggu penilaian'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: queue.isEmpty || _working
                        ? null
                        : () => _reviewNext(tenders),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // ADDED: Horizontal filter chips ('Semua', 'Dihantar', 'Berjaya', 'Tidak berjaya')
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filters.map((filter) {
                      final selected = _selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _selectedFilter = filter);
                          },
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                // CHANGED: Use visibleTenders so the active status chip filters the list
                if (visibleTenders.isEmpty)
                  const Center(child: Text('Tiada tawaran untuk dipaparkan'))
                else
                  ...visibleTenders.map(
                    (tender) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _TenderCard(
                        tender: tender,
                        working: _working,
                        // CHANGED: Route card actions through _showEvaluationDialog
                        onReview: () => _showEvaluationDialog(tender),
                        onIssueOrder: () => _issueOrder(tender),
                      ),
                    ),
                  ),
              ],
            ),
          ); 
        },
      ),
    );
  }
}

class _TenderCard extends StatelessWidget {
  final Tender tender;
  final bool working;
  final VoidCallback onReview;
  final VoidCallback onIssueOrder;

  const _TenderCard({
    required this.tender,
    required this.working,
    required this.onReview,
    required this.onIssueOrder,
  });

  @override
  Widget build(BuildContext context) {
    final chain = ProcurementStageChain(
      completedStages: tender.hasOrder
          ? 3
          : tender.status == 'Berjaya' || tender.status == 'Tidak berjaya'
              ? 2
              : tender.status == 'Dihantar'
                  ? 1
                  : 0,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tender.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                StatusPill(label: tender.status),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${tender.companyName ?? '-'} · ${tender.agency ?? '-'}',
              style: const TextStyle(color: AppColors.grey500, fontSize: 12),
            ),
            if (tender.registrationNo != null || tender.category != null)
              Text(
                'SSM: ${tender.registrationNo ?? '-'} · ${tender.category ?? '-'}',
                style: const TextStyle(color: AppColors.grey500, fontSize: 12),
              ),
            Text(tender.summarySubtitle(),
                style: const TextStyle(color: AppColors.grey500, fontSize: 12)),
            const SizedBox(height: AppSpacing.sm),
            Text('RM${tender.amount.toStringAsFixed(2)}'),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Lihat perjalanan perolehan'),
              children: [
                StatusTimeline(steps: tender.buildTimelineSteps()),
                const SizedBox(height: AppSpacing.md),
                _StageChainView(chain: chain),
              ],
            ),
            if (tender.status == 'Dihantar') ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                      working ? null : onReview,
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: working ? null : onReview,
                      child: const Text('Terima'),
                    ),
                  ),
                ],
              ),
            ],
            if (tender.status == 'Berjaya' && !tender.hasOrder) ...[
              const SizedBox(height: AppSpacing.sm),
              ElevatedButton.icon(
                onPressed: working ? null : onIssueOrder,
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Keluarkan pesanan'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StageChainView extends StatelessWidget {
  final ProcurementStageChain chain;

  const _StageChainView({required this.chain});

  @override
  Widget build(BuildContext context) {
    final stageWidgets = <Widget>[];
    var stage = chain.first;
    while (stage != null) {
      if (stageWidgets.isNotEmpty) {
        stageWidgets.add(const Icon(Icons.chevron_right, size: 18));
      }
      stageWidgets.add(
        Chip(
          label: Text(stage.title),
          avatar: stage.done ? const Icon(Icons.check, size: 16) : null,
        ),
      );
      stage = stage.next;
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: stageWidgets,
    );
  }
}

class _QuantityDialog extends StatefulWidget {
  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  final _controller = TextEditingController(text: '1');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Keluarkan pesanan'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Kuantiti'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final quantity = int.tryParse(_controller.text.trim());
            if (quantity != null && quantity > 0) {
              Navigator.pop(context, quantity);
            }
          },
          child: const Text('Teruskan'),
        ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _LoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Tawaran tidak dapat dimuat.'),
          TextButton(onPressed: onRetry, child: const Text('Cuba lagi')),
        ],
      ),
    );
  }
}
