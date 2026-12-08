import 'dart:collection';
import 'app_models.dart';

import 'package:flutter/foundation.dart';

class TimelineStep {
  final String title;
  final String subtitle;
  final bool done;

  const TimelineStep({
    required this.title,
    required this.subtitle,
    this.done = false,
  });
}

abstract class ProcurementDocument {
  const ProcurementDocument();

  String get id;
  String get title;
  String get statusLabel;
  double get amount;

  String summarySubtitle();

  List<TimelineStep> buildTimelineSteps();
}

class ProcurementQueue<T> {
  final Queue<T> _items = Queue<T>();

  ProcurementQueue([Iterable<T> items = const []]) {
    _items.addAll(items);
  }

  void enqueue(T item) => _items.addLast(item);

  T? dequeue() => _items.isEmpty ? null : _items.removeFirst();

  T? get peek => _items.isEmpty ? null : _items.first;

  int get length => _items.length;

  bool get isEmpty => _items.isEmpty;

  void clear() => _items.clear();
}

class AdminActionRecord {
  final String title;
  final String subtitle;
  final DateTime timestamp;

  const AdminActionRecord({
    required this.title,
    required this.subtitle,
    required this.timestamp,
  });
}

class ActionHistoryStack extends ChangeNotifier {
  ActionHistoryStack._();

  static final ActionHistoryStack instance = ActionHistoryStack._();

  final List<AdminActionRecord> _records = [];

  void push(AdminActionRecord record) {
    _records.add(record);
    notifyListeners();
  }

  AdminActionRecord? pop() {
    if (_records.isEmpty) return null;
    final record = _records.removeLast();
    notifyListeners();
    return record;
  }

  AdminActionRecord? get peek => _records.isEmpty ? null : _records.last;

  List<AdminActionRecord> get items =>
      List.unmodifiable(_records.reversed.toList(growable: false));
}

base class ProcurementStageNode extends LinkedListEntry<ProcurementStageNode> {
  final String title;
  final bool done;

  ProcurementStageNode(this.title, {this.done = false});
}

class ProcurementStageChain {
  ProcurementStageChain({int completedStages = 0}) {
    const titles = ['Tawaran', 'Pesanan', 'Invois', 'Dibayar'];
    for (var index = 0; index < titles.length; index++) {
      _stages.add(
        ProcurementStageNode(titles[index], done: index < completedStages),
      );
    }
  }

  final LinkedList<ProcurementStageNode> _stages =
      LinkedList<ProcurementStageNode>();

  ProcurementStageNode? get first => _stages.isEmpty ? null : _stages.first;

  ProcurementStageNode? get last => _stages.isEmpty ? null : _stages.last;

  int get length => _stages.length;

  Iterable<ProcurementStageNode> get stages => _stages;
}

class _SupplierTreeNode<T> {
  final String key;
  final T value;
  _SupplierTreeNode<T>? left;
  _SupplierTreeNode<T>? right;

  _SupplierTreeNode(this.key, this.value);
}

  //a binary search tree
  class SupplierSearchTree<T> {
    _SupplierTreeNode<T>? _root;
    int _length = 0;

    int get length => _length;
    bool get isEmpty => _root == null;

    void insert(String name, T value) {
    final normalized = name.trim().toLowerCase();
    _root = _insertNode(_root, normalized, value);
  }

  _SupplierTreeNode<T> _insertNode(
    _SupplierTreeNode<T>? node,
    String key,
    T value,
  ) {
    if (node == null) {
      _length++;
      return _SupplierTreeNode<T>(key, value);
    }
    final cmp = key.compareTo(node.key);
    if (cmp < 0) {
      node.left = _insertNode(node.left, key, value);
    } else if (cmp > 0) {
      node.right = _insertNode(node.right, key, value);
    } else {
      return _SupplierTreeNode<T>(key, value)
        ..left = node.left
        ..right = node.right;
    }
    return node;
  }

  //traversal search alphabetically from A-z
  List<T> inOrder({String query = ''}) {
    final results = <T>[];
    final filter = query.trim().toLowerCase();
    _traverseInOrder(_root, filter, results);
    return results;
  }

  void _traverseInOrder(
    _SupplierTreeNode<T>? node,
    String filter,
    List<T> results,
  ) {
    if (node == null) return;
    _traverseInOrder(node.left, filter, results);
    if (filter.isEmpty || node.key.contains(filter)) {
      results.add(node.value);
    }
    _traverseInOrder(node.right, filter, results);
  }
}

//a singly linked list for storing suppliers
class OrderNode {
  Order data;
  OrderNode? next;

  OrderNode(this.data, [this.next]);
}

class OrderLinkedList {
  OrderNode? _head;
  OrderNode? _tail;
  int _length = 0;

  //default constructor
  OrderLinkedList();

  OrderNode? get head => _head;
  int get length => _length;
  bool get isEmpty => _head == null;

  void clear() {
    _head = null;
    _tail = null;
    _length = 0;
  }

  /// Inserts a new node at the tail in O(1) time.
  void insertAtTail(Order order) {
    final node = OrderNode(order);
    if (_head == null) {
      _head = node;
      _tail = node;
    } else {
      _tail!.next = node;
      _tail = node;
    }
    _length++;
  }

  /// Builds a linked list from an iterable of orders.
  factory OrderLinkedList.fromIterable(Iterable<Order> orders) {
    final list = OrderLinkedList();
    for (final order in orders) {
      list.insertAtTail(order);
    }
    return list;
  }

  /// Linear traversal O(n) to replace an updated Order node in-place.
  bool replaceById(Order updated) {
    OrderNode? current = _head;
    while (current != null) {
      if (current.data.id == updated.id) {
        current.data = updated;
        return true;
      }
      current = current.next;
    }
    return false;
  }

  /// Traverses linked nodes and returns matching items for UI rendering.
  List<Order> filter({
    required String statusFilter,
    String supplierQuery = '',
  }) {
    final normalizedQuery = supplierQuery.trim().toLowerCase();
    final result = <Order>[];
    OrderNode? current = _head;

    while (current != null) {
      final order = current.data;
      final statusMatches =
          statusFilter == 'Semua' || order.status == statusFilter;
      final supplierMatches = normalizedQuery.isEmpty ||
          (order.companyName ?? '').toLowerCase().contains(normalizedQuery) ||
          order.poNumber.toLowerCase().contains(normalizedQuery);

      if (statusMatches && supplierMatches) {
        result.add(order);
      }
      current = current.next;
    }
    return result;
  }

  /// Single-pass O(n) tally stored in a fixed-size 4-slot Int32List array:
  /// [0] = Semua, [1] = Pesanan baharu, [2] = Diterima, [3] = Dihantar
  Int32List countByStatus() {
    final counts = Int32List(4);
    OrderNode? current = _head;
    while (current != null) {
      counts[0]++;
      switch (current.data.status) {
        case 'Pesanan baharu':
          counts[1]++;
          break;
        case 'Diterima':
          counts[2]++;
          break;
        case 'Dihantar':
          counts[3]++;
          break;
      }
      current = current.next;
    }
    return counts;
  }
}

// Singly linked list for storing invoices
class InvoiceNode {
  Invoice data;
  InvoiceNode? next;

  InvoiceNode(this.data, [this.next]);
}

class InvoiceLinkedList {
  InvoiceNode? _head;
  InvoiceNode? _tail;
  int _length = 0;

  InvoiceLinkedList();

  InvoiceNode? get head => _head;
  int get length => _length;
  bool get isEmpty => _head == null;

  void insertAtTail(Invoice invoice) {
    final node = InvoiceNode(invoice);
    if (_head == null) {
      _head = node;
      _tail = node;
    } else {
      _tail!.next = node;
      _tail = node;
    }
    _length++;
  }

  factory InvoiceLinkedList.fromIterable(Iterable<Invoice> invoices) {
    final list = InvoiceLinkedList();
    for (final invoice in invoices) {
      list.insertAtTail(invoice);
    }
    return list;
  }

  bool replaceById(Invoice updated) {
    InvoiceNode? current = _head;
    while (current != null) {
      if (current.data.id == updated.id) {
        current.data = updated;
        return true;
      }
      current = current.next;
    }
    return false;
  }

  List<Invoice> filter({
    required String statusFilter,
    String query = '',
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final result = <Invoice>[];
    InvoiceNode? current = _head;

    while (current != null) {
      final invoice = current.data;
      final statusMatches =
          statusFilter == 'Semua' || invoice.status == statusFilter;
      final queryMatches = normalizedQuery.isEmpty ||
          (invoice.companyName ?? '').toLowerCase().contains(normalizedQuery) ||
          invoice.invoiceNo.toLowerCase().contains(normalizedQuery) ||
          invoice.orderRef.toLowerCase().contains(normalizedQuery);

      if (statusMatches && queryMatches) {
        result.add(invoice);
      }
      current = current.next;
    }
    return result;
  }

  /// Single-pass O(n) tally stored in a fixed-size 3-slot Int32List array:
  /// [0] = Semua, [1] = Dihantar, [2] = Dibayar
  Int32List countByStatus() {
    final counts = Int32List(3);
    InvoiceNode? current = _head;
    while (current != null) {
      counts[0]++;
      if (current.data.status == 'Dihantar') {
        counts[1]++;
      } else if (current.data.status == 'Dibayar') {
        counts[2]++;
      }
      current = current.next;
    }
    return counts;
  }
}

/// Singly-linked list node wrapping an [Invitation] in the admin stream.
class InvitationNode {
  InvitationNode(this.invitation, [this.next]);

  Invitation invitation;
  InvitationNode? next;
}

/// Singly-linked list backing `/admin/pelawaan` with O(1) prepend,
/// in-place node replacement on close, and single-pass Int32List status counts.
class InvitationLinkedList extends Iterable<Invitation> {
  InvitationNode? _head;
  InvitationNode? _tail;
  int _length = 0;

  @override
  int get length => _length;

  @override
  bool get isEmpty => _head == null;

  void clear() {
    _head = null;
    _tail = null;
    _length = 0;
  }

  void append(Invitation invitation) {
    final node = InvitationNode(invitation);
    if (_tail == null) {
      _head = node;
      _tail = node;
    } else {
      _tail!.next = node;
      _tail = node;
    }
    _length++;
  }

  void prepend(Invitation invitation) {
    final node = InvitationNode(invitation, _head);
    _head = node;
    _tail ??= node;
    _length++;
  }

  static InvitationLinkedList fromIterable(Iterable<Invitation> invitations) {
    final list = InvitationLinkedList();
    for (final invitation in invitations) {
      list.append(invitation);
    }
    return list;
  }

  /// Replaces a matching invitation node in-place without shifting elements.
  bool replaceById(Invitation updated) {
    var current = _head;
    while (current != null) {
      if (current.invitation.id == updated.id) {
        current.invitation = updated;
        return true;
      }
      current = current.next;
    }
    return false;
  }

  /// Single-pass O(n) tally into a fixed-size 4-slot Int32List:
  /// [0] = Semua, [1] = Baru, [2] = Aktif, [3] = Tutup.
  Int32List countByStatus() {
    final counts = Int32List(4);
    var current = _head;
    while (current != null) {
      counts[0]++;
      switch (current.invitation.status) {
        case InvitationStatus.baru:
          counts[1]++;
        case InvitationStatus.aktif:
          counts[2]++;
        case InvitationStatus.tutup:
          counts[3]++;
      }
      current = current.next;
    }
    return counts;
  }

  /// Traverses nodes and filters by status and/or search keyword.
  List<Invitation> filter({
    InvitationStatus? statusFilter,
    String query = '',
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final results = <Invitation>[];
    var current = _head;
    while (current != null) {
      final inv = current.invitation;
      final matchesStatus =
          statusFilter == null || inv.status == statusFilter;
      final matchesQuery = normalizedQuery.isEmpty ||
          inv.id.toLowerCase().contains(normalizedQuery) ||
          inv.title.toLowerCase().contains(normalizedQuery) ||
          inv.agency.toLowerCase().contains(normalizedQuery) ||
          inv.location.toLowerCase().contains(normalizedQuery);
      if (matchesStatus && matchesQuery) {
        results.add(inv);
      }
      current = current.next;
    }
    return results;
  }

  @override
  Iterator<Invitation> get iterator => _InvitationLinkedListIterator(_head);
}

class _InvitationLinkedListIterator implements Iterator<Invitation> {
  _InvitationLinkedListIterator(this._next);

  InvitationNode? _next;
  Invitation? _current;

  @override
  Invitation get current => _current!;

  @override
  bool moveNext() {
    final node = _next;
    if (node == null) {
      _current = null;
      return false;
    }
    _current = node.invitation;
    _next = node.next;
    return true;
  }
}
