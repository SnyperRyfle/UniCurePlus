import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/app_models.dart';
import '../../models/procurement_structures.dart';
import '../../services/invoices_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/admin_drawer.dart';

class AdminInvoicesScreen extends StatefulWidget {
  final InvoicesApi? invoicesApi;

  const AdminInvoicesScreen({super.key, this.invoicesApi});

  @override
  State<AdminInvoicesScreen> createState() => _AdminInvoicesScreenState();
}

class _AdminInvoicesScreenState extends State<AdminInvoicesScreen> {
  late final InvoicesApi _api;
  late Future<InvoiceLinkedList> _future;

  // Fixed-size 3-element static array for status filter tabs
  static final List<String> _statusTabs =
      List<String>.filled(3, '', growable: false)
        ..[0] = 'Semua'
        ..[1] = 'Dihantar'
        ..[2] = 'Dibayar';

  // Diploma Data Structures backing the screen state
  InvoiceLinkedList _invoiceList = InvoiceLinkedList();
  final ProcurementQueue<Invoice> _unpaidQueue = ProcurementQueue<Invoice>();
  final ActionHistoryStack _actionStack = ActionHistoryStack.instance;
  SupplierSearchTree<Invoice> _supplierTree = SupplierSearchTree<Invoice>();

  int _selectedTabIndex = 0;
  String _searchQuery = '';
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _api = widget.invoicesApi ?? InvoicesApi();
    _future = _loadInvoices();
  }

  Future<InvoiceLinkedList> _loadInvoices() async {
    final invoices = await _api.fetchAdminInvoices();
    final linkedList = InvoiceLinkedList.fromIterable(invoices);
    _rebuildAuxiliaryStructures(linkedList);
    _invoiceList = linkedList;
    return linkedList;
  }

  void _rebuildAuxiliaryStructures(InvoiceLinkedList list) {
    _unpaidQueue.clear();
    final tree = SupplierSearchTree<Invoice>();

    InvoiceNode? current = list.head;
    while (current != null) {
      final invoice = current.data;
      if (invoice.status == 'Dihantar') {
        _unpaidQueue.enqueue(invoice);
      }
      final vendor = invoice.companyName;
      if (vendor != null && vendor.trim().isNotEmpty && vendor != '-') {
        tree.insert('${vendor}_${invoice.id}', invoice);
      }
      current = current.next;
    }
    _supplierTree = tree;
  }

  Future<void> _reload() async {
    final future = _loadInvoices();
    setState(() {
      _future = future;
    });
    await future;
  }

  Future<void> _processNextInQueue() async {
    final nextInvoice = _unpaidQueue.peek;
    if (nextInvoice != null) {
      await _markPaid(nextInvoice);
    }
  }

  Future<void> _confirmAndMarkPaid(Invoice invoice) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Confirm full payment for this supplier invoice?',
            ),
            const SizedBox(height: AppSpacing.md),
            DetailRow(label: 'Invoice No.', value: invoice.invoiceNo),
            DetailRow(label: 'PO Reference', value: invoice.orderRef),
            DetailRow(label: 'Supplier', value: invoice.companyName ?? '-'),
            DetailRow(
              label: 'Amount',
              value: 'RM${invoice.amount.toStringAsFixed(2)}',
              emphasize: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _markPaid(invoice);
    }
  }

  Future<void> _markPaid(Invoice invoice) async {
    setState(() => _working = true);
    try {
      final paidInvoice = await _api.markInvoicePaid(invoice.id);
      if (!mounted) return;

      setState(() {
        _invoiceList.replaceById(paidInvoice);
        _rebuildAuxiliaryStructures(_invoiceList);
        _actionStack.push(
          AdminActionRecord(
            title: 'Invoice paid',
            subtitle:
                '${paidInvoice.invoiceNo} · RM${paidInvoice.amount.toStringAsFixed(2)}',
            timestamp: DateTime.now(),
          ),
        );
        _working = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${paidInvoice.invoiceNo} marked as Paid.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _working = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(),
      drawer: const AdminDrawer(currentRoute: '/admin/invois'),
      body: FutureBuilder<InvoiceLinkedList>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              _invoiceList.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError && _invoiceList.isEmpty) {
            return _ErrorView(onRetry: _reload);
          }

          // Fixed-size Int32List(3) tally from Singly Linked List traversal
          final Int32List counts = _invoiceList.countByStatus();
          final selectedStatus = _statusTabs[_selectedTabIndex];

          final List<Invoice> filteredInvoices;
          if (_searchQuery.trim().isNotEmpty && !_supplierTree.isEmpty) {
            final bstMatches = _supplierTree.inOrder(query: _searchQuery);
            final listMatches = _invoiceList.filter(
              statusFilter: selectedStatus,
              query: _searchQuery,
            );
            filteredInvoices = listMatches.isNotEmpty
                ? listMatches
                : bstMatches
                    .where(
                      (inv) =>
                          selectedStatus == 'Semua' ||
                          inv.status == selectedStatus,
                    )
                    .toList();
          } else {
            filteredInvoices = _invoiceList.filter(
              statusFilter: selectedStatus,
              query: _searchQuery,
            );
          }

          final lastStackAction = _actionStack.peek;
          final nextUnpaid = _unpaidQueue.peek;

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                const Text(
                  'Invoice settlement',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: AppSpacing.md),

                // LIFO Stack banner showing latest admin action
                if (lastStackAction != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Card(
                      color: AppColors.purple100,
                      child: ListTile(
                        dense: true,
                        leading: const Icon(Icons.history, size: 20),
                        title: Text(
                          '${lastStackAction.title}: ${lastStackAction.subtitle}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),

                // FIFO Queue action card
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.queue),
                    title: const Text(
                      'Proses Giliran (FIFO)',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      nextUnpaid == null
                          ? '0 invoices pending payment'
                          : '${_unpaidQueue.length} invoices pending payment · Next: ${nextUnpaid.invoiceNo}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _unpaidQueue.isEmpty || _working
                        ? null
                        : _processNextInQueue,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Search bar backed by BST & Linked List traversal
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search supplier, invoice no. or PO no...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                // Status filter chips backed by fixed-size 3-element arrays
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List<Widget>.generate(_statusTabs.length, (index) {
                      final label = _statusTabs[index];
                      final count = counts[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: ChoiceChip(
                          label: Text('${displayStatus(label)} ($count)'),
                          selected: _selectedTabIndex == index,
                          onSelected: (_) {
                            setState(() => _selectedTabIndex = index);
                          },
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                if (filteredInvoices.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Center(child: Text('No invoices to display')),
                  )
                else
                  ...filteredInvoices.map(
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
                          trailing: StatusPill(label: invoice.statusLabel),
                          childrenPadding: const EdgeInsets.all(AppSpacing.lg),
                          children: [
                            DetailRow(
                              label: 'Company',
                              value: invoice.companyName ?? '-',
                            ),
                            if (invoice.registrationNo != null &&
                                invoice.registrationNo != '-')
                              DetailRow(
                                label: 'No. Pendaftaran SSM',
                                value: invoice.registrationNo!,
                              ),
                            DetailRow(
                              label: 'Order reference',
                              value: invoice.orderRef,
                            ),
                            DetailRow(
                              label: 'Agency',
                              value: invoice.agency ?? '-',
                            ),
                            DetailRow(label: 'Date', value: invoice.date),
                            DetailRow(
                              label: 'Amount',
                              value: 'RM${invoice.amount.toStringAsFixed(2)}',
                              emphasize: true,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            StatusTimeline(steps: invoice.buildTimelineSteps()),
                            if (invoice.status == 'Dihantar') ...[
                              const SizedBox(height: AppSpacing.md),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: _working
                                      ? null
                                      : () => _confirmAndMarkPaid(invoice),
                                  icon: const Icon(Icons.payments_outlined),
                                  label: const Text('Mark as paid'),
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        ),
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

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Unable to load invoices.'),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
}