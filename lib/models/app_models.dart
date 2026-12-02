// Simple data models for the eProcurement supplier flow.
// These are plain Dart classes populated with dummy data (no backend).

enum InvitationStatus { baru, aktif, tutup }

extension InvitationStatusLabel on InvitationStatus {
  String get label {
    switch (this) {
      case InvitationStatus.baru:
        return 'Baru';
      case InvitationStatus.aktif:
        return 'Aktif';
      case InvitationStatus.tutup:
        return 'Tutup';
    }
  }
}

class Invitation {
  final String id;
  final String title;
  final String agency;
  final String closingDate;
  final String location;
  final InvitationStatus status;
  final String eligibilityStatus;

  const Invitation({
    required this.id,
    required this.title,
    required this.agency,
    required this.closingDate,
    required this.location,
    required this.status,
    this.eligibilityStatus = 'Layak',
  });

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
    );
  }

}

class Tender {
  final String id;
  final String title;
  final String? invitationId;
  final String submittedDate;
  final double amount;
  final String status; // e.g. "Dihantar", "Draf", "Berjaya"

  const Tender({
    required this.id,
    required this.title,
    this.invitationId,
    required this.submittedDate,
    required this.amount,
    required this.status,
  });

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
    );
  }
}

class Order {
  final String id;
  final String poNumber;
  final String title;
  final String agency;
  final int quantity;
  final double amount;
  final String status; // e.g. "Pesanan baharu", "Diterima", "Dihantar"

  const Order({
    required this.id,
    required this.poNumber,
    required this.title,
    required this.agency,
    required this.quantity,
    required this.amount,
    required this.status,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      poNumber: json['po_number'] as String,
      title: json['title'] as String,
      agency: json['agency'] as String,
      quantity: (json['quantity'] as num).toInt(),
      amount: (json['amount'] as num).toDouble(),
      status: json['status'] as String,
    );
  }
}

class Invoice {
  final String id;
  final String invoiceNo;
  final String orderRef;
  final String date;
  final double amount;
  final String status; // e.g. "Dihantar", "Dibayar", "Draf"

  const Invoice({
    required this.id,
    required this.invoiceNo,
    required this.orderRef,
    required this.date,
    required this.amount,
    required this.status,
  });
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

/// A single step on a vertical status timeline.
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

class CompanyProfile {
  final String name;
  final String registrationNo;
  final String category;
  final String email;
  final String phone;
  final String address;

  const CompanyProfile({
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
      name: optionalField('name'),
      registrationNo: optionalField('registration_no'),
      category: optionalField('category'),
      email: optionalField('email'),
      phone: optionalField('phone'),
      address: optionalField('address'),
    );
}
}
