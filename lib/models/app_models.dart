// Simple data models for the eProcurement supplier flow.
// These are plain Dart classes populated with dummy data (no backend).

import 'procurement_structures.dart';

export 'procurement_structures.dart'
    show
        AdminActionRecord,
        ActionHistoryStack,
        OrderLinkedList,
        OrderNode,
        ProcurementDocument,
        ProcurementQueue,
        ProcurementStageChain,
        ProcurementStageNode,
        SupplierSearchTree,
        TimelineStep;

enum InvitationStatus { baru, aktif, tutup }

String displayStatus(String status) {
  switch (status) {
    case 'Baru':
      return 'New';
    case 'Aktif':
      return 'Active';
    case 'Tutup':
      return 'Closed';
    case 'Draf':
      return 'Draft';
    case 'Dihantar':
      return 'Submitted';
    case 'Berjaya':
      return 'Awarded';
    case 'Tidak berjaya':
      return 'Unsuccessful';
    case 'Pesanan baharu':
      return 'New order';
    case 'Diterima':
      return 'Accepted';
    case 'Dibayar':
      return 'Paid';
    case 'Selesai':
      return 'Completed';
    case 'Menunggu':
      return 'Pending';
    case 'Dalam proses':
      return 'In progress';
    default:
      return status;
  }
}

extension InvitationStatusLabel on InvitationStatus {
  String get label {
    switch (this) {
      case InvitationStatus.baru:
        return 'New';
      case InvitationStatus.aktif:
        return 'Active';
      case InvitationStatus.tutup:
        return 'Closed';
    }
  }
}

class Invitation extends ProcurementDocument {
  @override
  final String id;
  @override
  final String title;
  final String agency;
  final String closingDate;
  final String location;
  final InvitationStatus status;
  final String eligibilityStatus;
  final int invitedCount;
  final int submittedCount;

  const Invitation({
    required this.id,
    required this.title,
    required this.agency,
    required this.closingDate,
    required this.location,
    required this.status,
    this.eligibilityStatus = 'Layak',
    this.invitedCount = 0,
    this.submittedCount = 0,
  }); 

  @override
  String get statusLabel => status.label;

  @override
  double get amount => 0.0;

  @override
  String summarySubtitle() =>
      '$id · $agency · $invitedCount suppliers invited';

  @override
  List<TimelineStep> buildTimelineSteps() {
    final isClosed = status == InvitationStatus.tutup;
    final hasSubmissions = submittedCount > 0;
    return [
      TimelineStep(
        title: 'Invitation published',
        subtitle: '$agency · $location',
        done: true,
      ),
      TimelineStep(
        title: 'Supplier participation',
        subtitle: '$submittedCount / $invitedCount tenders submitted',
        done: hasSubmissions || isClosed,
      ),
      TimelineStep(
        title: 'Invitation closing date',
        subtitle: isClosed ? 'Closed' : closingDate,
        done: isClosed,
      ),
    ];
  }

  static InvitationStatus _parseStatus(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'baru':
        return InvitationStatus.baru;
      case 'aktif':
        return InvitationStatus.aktif;
      case 'tutup':
        return InvitationStatus.tutup;
      default:
        return InvitationStatus.baru;
    }
  }

  //adding rows to be returned by invitation.php
  factory Invitation.fromJson(Map<String, dynamic> json) {
    final rawLocation = json['location'];
    final rawClosing = json['closing_date'];
    final rawEligibility = json['eligibility_status'];

    return Invitation(
      id: json['id'] as String,
      title: json['title'] as String,
      agency: json['agency'] as String,
      closingDate: rawClosing is String && rawClosing.trim().isNotEmpty
          ? rawClosing
          : '-',
      location: rawLocation is String && rawLocation.trim().isNotEmpty
          ? rawLocation
          : '-',
      status: _parseStatus(json['status'] as String?),
      eligibilityStatus:
          rawEligibility is String && rawEligibility.trim().isNotEmpty
              ? rawEligibility
              : 'invited',
      invitedCount: (json['invited_count'] as num?)?.toInt() ?? 0,
      submittedCount: (json['submitted_count'] as num?)?.toInt() ?? 0
    );
  }
}

class Tender extends ProcurementDocument {
  @override
  final String id;
  @override
  final String title;
  final String? invitationId;
  final String submittedDate;
  @override
  final double amount;
  final String status; // e.g. "Dihantar", "Draf", "Berjaya"
  final int? companyId;
  final String? companyName;
  final String? registrationNo;
  final String? category;
  final String? agency;
  final bool hasOrder;

  const Tender({
    required this.id,
    required this.title,
    this.invitationId,
    required this.submittedDate,
    required this.amount,
    required this.status,
    this.companyId,
    this.companyName,
    this.registrationNo,
    this.category,
    this.agency,
    this.hasOrder = false,
  });

  @override
  String get statusLabel {
    switch (status) {
      case 'Draf':
        return 'Draft';
      case 'Dihantar':
        return 'Submitted';
      case 'Berjaya':
        return 'Awarded';
      case 'Tidak berjaya':
        return 'Unsuccessful';
      default:
        return status;
    }
  }

  @override
  String summarySubtitle() =>
      '${companyName ?? 'Supplier'} · ${agency ?? invitationId ?? id}';

  @override
  List<TimelineStep> buildTimelineSteps() {
    final submitted = status != 'Draf';
    final evaluated = status == 'Berjaya' || status == 'Tidak berjaya';
    return [
      TimelineStep(
        title: 'Tender submitted',
        subtitle: submitted ? submittedDate : 'Not submitted',
        done: submitted,
      ),
      TimelineStep(
        title: 'Tender evaluation',
        subtitle: evaluated ? statusLabel : 'Pending evaluation',
        done: evaluated,
      ),
      TimelineStep(
        title: 'Local order',
        subtitle: hasOrder ? 'Issued' : 'Pending decision',
        done: hasOrder,
      ),
    ];
  }

  factory Tender.fromJson(Map<String, dynamic> json) {
    final rawDate = json['submitted_date'];
    return Tender(
      id: json['id'] as String,
      title: json['title'] as String,
      invitationId: json['invitation_id'] as String?,
      submittedDate:
          rawDate is String && rawDate.trim().isNotEmpty ? rawDate : '-',
      amount: (json['amount'] as num).toDouble(),
      status: json['status'] as String,
      companyId: (json['company_id'] as num?)?.toInt(),
      companyName: json['company_name'] as String?,
      registrationNo: json['registration_number'] as String?,
      category: json['category'] as String?,
      agency: json['agency'] as String?,
      hasOrder: json['has_order'] == true || json['has_order'] == 1,
    );
  }
}

class Order extends ProcurementDocument {
  @override
  final String id;
  final String poNumber;
  @override
  final String title;
  final String agency;
  final int quantity;
  @override
  final double amount;
  final String status; // e.g. "Pesanan baharu", "Diterima", "Dihantar"
  final String? tenderId;
  final int? companyId;
  final String? companyName;
  final String? registrationNo;
  final String? category;
  final String? createdDate;

  const Order({
    required this.id,
    required this.poNumber,
    required this.title,
    required this.agency,
    required this.quantity,
    required this.amount,
    required this.status,
    this.tenderId,
    this.companyId,
    this.companyName,
    this.registrationNo,
    this.category,
    this.createdDate,
  });

  @override
  String get statusLabel {
    switch (status) {
      case 'Pesanan baharu':
        return 'New order';
      case 'Diterima':
        return 'Accepted';
      case 'Dihantar':
        return 'Dispatched';
      default:
        return status;
    }
  }

  @override
  String summarySubtitle() =>
      '$poNumber · ${companyName ?? agency} · $quantity unit';

  @override
  List<TimelineStep> buildTimelineSteps() {
    final accepted = status == 'Diterima' || status == 'Dihantar';
    final delivered = status == 'Dihantar';
    return [
      TimelineStep(
        title: 'Order issued',
        subtitle: createdDate ?? 'Local order',
        done: true,
      ),
      TimelineStep(
        title: 'Order accepted',
        subtitle: accepted ? 'Completed' : 'Pending supplier confirmation',
        done: accepted,
      ),
      TimelineStep(
        title: 'Goods delivery',
        subtitle: delivered ? 'Completed' : 'Pending delivery',
        done: delivered,
      ),
    ];
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      poNumber: json['po_number'] as String,
      title: json['title'] as String,
      agency: json['agency'] as String,
      quantity: (json['quantity'] as num).toInt(),
      amount: (json['amount'] as num).toDouble(),
      status: json['status'] as String,
      tenderId: json['tender_id'] as String?,
      companyId: (json['company_id'] as num?)?.toInt(),
      companyName: json['company_name'] as String?,
      registrationNo: json['registration_number'] as String?,
      category: json['category'] as String?,
      createdDate: json['created_date'] as String?
    );
  }
}

class Invoice extends ProcurementDocument {
  @override
  final String id;
  @override
  String get title => invoiceNo;
  final String invoiceNo;
  final String orderRef;
  final String date;
  @override
  final double amount;
  final String status; // e.g. "Dihantar", "Dibayar", "Draf"
  final int? companyId;
  final String? companyName;
  final String? registrationNo;
  final String? category;
  final String? agency;

  const Invoice({
    required this.id,
    required this.invoiceNo,
    required this.orderRef,
    required this.date,
    required this.amount,
    required this.status,
    this.companyId,
    this.companyName,
    this.registrationNo,
    this.category,
    this.agency,
  });

  @override
  String get statusLabel {
    switch (status) {
      case 'Draf':
        return 'Draft';
      case 'Dihantar':
        return 'Submitted';
      case 'Dibayar':
        return 'Paid';
      default:
        return status;
    }
  }

  @override
  String summarySubtitle() =>
      '$invoiceNo · $orderRef · ${companyName ?? 'Supplier'}';

  @override
  List<TimelineStep> buildTimelineSteps() {
    final submitted = status != 'Draf';
    final paid = status == 'Dibayar';
    return [
      TimelineStep(
        title: 'Invoice submitted',
        subtitle: submitted ? date : 'Not submitted',
        done: submitted,
      ),
      TimelineStep(
        title: 'Payment processing',
        subtitle: paid ? 'Paid' : 'Pending payment',
        done: paid,
      ),
    ];
  }

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: json['id'] as String,
      invoiceNo: json['invoice_no'] as String,
      orderRef: json['order_ref'] as String,
      date: json['date'] as String,
      amount: (json['amount'] as num).toDouble(),
      status: json['status'] as String,
      companyId: (json['company_id'] as num?)?.toInt(),
      companyName: json['company_name'] as String?,
      agency: json['agency'] as String?,
    );
  }
}

class AppNotification {
  final int? id;
  final String title;
  final String body;
  final String time;
  final bool unread;

  const AppNotification({
    this.id,
    required this.title,
    required this.body,
    required this.time,
    this.unread = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawUnread = json['unread'];
    final isUnread = rawUnread is bool
        ? rawUnread
        : rawUnread is num
            ? rawUnread != 0
            : false;

    return AppNotification(
      id: (json['id'] as num?)?.toInt(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
      unread: isUnread,
    );
  }
}

class CompanyProfile {
  final int? id;
  final String name;
  final String registrationNo;
  final String category;
  final String email;
  final String phone;
  final String address;

  const CompanyProfile({
    this.id,
    required this.name,
    required this.registrationNo,
    required this.category,
    required this.email,
    required this.phone,
    required this.address,
  });

  factory CompanyProfile.fromJson(Map<String, dynamic> json) {
    String optionalField(String key) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) {
        return value;
      }
      return '-';
    }

    return CompanyProfile(
      id: (json['id'] as num?)?.toInt(),
      name: optionalField('name'),
      registrationNo: optionalField('registration_no'),
      category: optionalField('category'),
      email: optionalField('email'),
      phone: optionalField('phone'),
      address: optionalField('address'),
    );
  }
}
