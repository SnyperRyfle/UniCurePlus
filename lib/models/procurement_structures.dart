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
  String get status;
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
