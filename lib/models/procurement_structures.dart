import 'dart:collection';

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
