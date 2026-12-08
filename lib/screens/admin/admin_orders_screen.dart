import 'dart:typed_data';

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
  late Future<OrderLinkedList> _future;

  // Fixed-size 4-element static array for status filter tabs
  static final List<String> _statusTabs =
      List<String>.filled(4, '', growable: false)
        ..[0] = 'Semua'
        ..[1] = 'Pesanan baharu'
        ..[2] = 'Diterima'
        ..[3] = 'Dihantar';

  // Diploma Data Structures backing the screen state
  OrderLinkedList _orderList = OrderLinkedList();
  final ProcurementQueue<Order> _pendingDeliveryQueue =
      ProcurementQueue<Order>();
  final ActionHistoryStack _actionStack = ActionHistoryStack.instance;
  SupplierSearchTree<Order> _supplierTree = SupplierSearchTree<Order>();

  int _selectedTabIndex = 0;
  String _searchQuery = '';
  String? _submittingOrderId;

  @override
  void initState() {
    super.initState();
    _api = widget.ordersApi ?? OrdersApi();
    _future = _loadOrders();
  }

  // Fetches orders and populates Singly Linked List, FIFO Queue, and BST
  Future<OrderLinkedList> _loadOrders() async {
    final orders = await _api.fetchAdminOrders();
    final linkedList = OrderLinkedList.fromIterable(orders);
    _rebuildAuxiliaryStructures(linkedList);
    _orderList = linkedList;
    return linkedList;
  }

  void _rebuildAuxiliaryStructures(OrderLinkedList list) {
    _pendingDeliveryQueue.clear();
    final tree = SupplierSearchTree<Order>();

    OrderNode? current = list.head;
    while (current != null) {
      final order = current.data;
      if (order.status == 'Diterima') {
        _pendingDeliveryQueue.enqueue(order);
      }
      final vendor = order.companyName;
      if (vendor != null && vendor.trim().isNotEmpty && vendor != '-') {
        tree.insert('${vendor}_${order.id}', order);
      }
      current = current.next;
    }
    _supplierTree = tree;
  }

  Future<void> _reload() async {
    final future = _loadOrders();
    setState(() {
      _future = future;
    });
    await future;
  }

  // Two-step confirmation dialog before marking PO as delivered
  Future<void> _confirmAndMarkDelivered(Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sahkan penghantaran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tandakan pesanan tempatan ini sebagai telah dihantar oleh pembekal?',
            ),
            const SizedBox(height: AppSpacing.md),
            DetailRow(label: 'No. Pesanan', value: order.poNumber),
            DetailRow(label: 'Pembekal', value: order.companyName ?? '-'),
            DetailRow(label: 'Kuantiti', value: '${order.quantity} unit'),
            DetailRow(
              label: 'Jumlah',
              value: 'RM${order.amount.toStringAsFixed(2)}',
              emphasize: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sahkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _submittingOrderId = order.id);
    try {
      final updated = await _api.markDelivered(order.id);
      if (!mounted) return;

      setState(() {
        // Update node in-place inside Singly Linked List
        _orderList.replaceById(updated);
        _rebuildAuxiliaryStructures(_orderList);
        // Push audit record onto LIFO Stack
        _actionStack.push(
          AdminActionRecord(
            title: 'Penghantaran disahkan (${updated.poNumber})',
            subtitle: updated.title,
            timestamp: DateTime.now(),
          ),
        );
        _submittingOrderId = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${updated.poNumber} ditandakan sebagai Dihantar.'),
        ),
      );
    } on OrdersApiException catch (error) {
      if (!mounted) return;
      setState(() => _submittingOrderId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _submittingOrderId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ralat rangkaian semasa mengesahkan penghantaran.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 2),
      body: FutureBuilder<OrderLinkedList>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              _orderList.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError && _orderList.isEmpty) {
            return _ErrorView(onRetry: _reload);
          }

          // Fixed-size Int32List(4) tally from Singly Linked List traversal
          final Int32List counts = _orderList.countByStatus();
          final selectedStatus = _statusTabs[_selectedTabIndex];

          // Use BST in-order traversal when searching by vendor, otherwise Linked List traversal
          final List<Order> filteredOrders;
          if (_searchQuery.trim().isNotEmpty && !_supplierTree.isEmpty) {
            final bstMatches = _supplierTree.inOrder(query: _searchQuery);
            final listMatches = _orderList.filter(
              statusFilter: selectedStatus,
              supplierQuery: _searchQuery,
            );
            filteredOrders = listMatches.isNotEmpty
                ? listMatches
                : bstMatches
                    .where(
                      (o) =>
                          selectedStatus == 'Semua' ||
                          o.status == selectedStatus,
                    )
                    .toList();
          } else {
            filteredOrders = _orderList.filter(
              statusFilter: selectedStatus,
              supplierQuery: _searchQuery,
            );
          }

          final nextInQueue = _pendingDeliveryQueue.peek;
          final lastStackAction = _actionStack.peek;

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                const Text(
                  'Pesanan tempatan',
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
                          lastStackAction.title,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(lastStackAction.subtitle),
                      ),
                    ),
                  ),

                // FIFO Queue banner highlighting earliest accepted PO awaiting delivery
                if (nextInQueue != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Card(
                      child: ListTile(
                        dense: true,
                        leading:
                            const Icon(Icons.local_shipping_outlined, size: 20),
                        title: Text(
                          'Giliran penghantaran seterusnya: ${nextInQueue.poNumber}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${nextInQueue.companyName ?? '-'} · ${nextInQueue.title}',
                        ),
                      ),
                    ),
                  ),

                // Supplier / PO search field backed by BST & Linked List traversal
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cari pembekal atau no. pesanan...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                // Status filter chips backed by fixed-size 4-element arrays
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List<Widget>.generate(_statusTabs.length, (index) {
                      final label = _statusTabs[index];
                      final count = counts[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: ChoiceChip(
                          label: Text('$label ($count)'),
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

                if (filteredOrders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Center(child: Text('Tiada pesanan ditemui')),
                  )
                else
                  ...filteredOrders.map(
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
                            if (order.registrationNo != null &&
                                order.registrationNo != '-')
                              DetailRow(
                                label: 'No. Pendaftaran SSM',
                                value: order.registrationNo!,
                              ),
                            if (order.tenderId != null)
                              DetailRow(
                                label: 'Rujukan Tawaran',
                                value: order.tenderId!,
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
                            if (order.status == 'Diterima') ...[
                              const SizedBox(height: AppSpacing.md),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: _submittingOrderId == order.id
                                      ? null
                                      : () => _confirmAndMarkDelivered(order),
                                  icon: _submittingOrderId == order.id
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.check_circle_outline),
                                  label: const Text('Sahkan penghantaran'),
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
            const Text('Pesanan tidak dapat dimuat.'),
            TextButton(onPressed: onRetry, child: const Text('Cuba lagi')),
          ],
        ),
      );
}