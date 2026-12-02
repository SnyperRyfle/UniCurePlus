class DashboardSummary {
  final String companyName;
  final String ssmNo;
  final int activeInvitations;
  final int submittedTenders;
  final int newOrders;
  final int unpaidInvoices;
  final int unreadNotifications;
  final NearestInvitation? nearestInvitation;
  final List<RecentActivityItem> recentActivities;

  const DashboardSummary({
    required this.companyName,
    required this.ssmNo,
    required this.activeInvitations,
    required this.submittedTenders,
    required this.newOrders,
    required this.unpaidInvoices,
    this.unreadNotifications = 0,
    this.nearestInvitation,
    required this.recentActivities,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final company = json['company'];
    final counts = json['counts'];
    final activities = json['recent_activities'];
    final rawNearest = json['nearest_invitation'];
    if (company is! Map<String, dynamic> ||
        counts is! Map<String, dynamic> ||
        company['name'] is! String ||
        company['ssm_no'] is! String ||
        activities is! List) {
      throw const FormatException('Dashboard response is incomplete');
    }

    return DashboardSummary(
      companyName: company['name'] as String,
      ssmNo: company['ssm_no'] as String,
      activeInvitations: _parseCount(counts['active_invitations']),
      submittedTenders: _parseCount(counts['submitted_tenders']),
      newOrders: _parseCount(counts['new_orders']),
      unpaidInvoices: _parseCount(counts['unpaid_invoices']),
      unreadNotifications: counts['unread_notifications'] == null
          ? 0
          : _parseCount(counts['unread_notifications']),

      //added: Map nearest_invitation if present
      nearestInvitation: rawNearest is Map<String, dynamic>
          ? NearestInvitation.fromJson(rawNearest)
          : null,
      recentActivities: activities.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid dashboard activity');
        }
        return RecentActivityItem.fromJson(item);
      }).toList(growable: false),
    );
  }

  static int _parseCount(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw const FormatException('Invalid dashboard count');
  }
}

// ADDED: Model for the earliest upcoming open invitation on HomeScreen
class NearestInvitation {
  const NearestInvitation({
    required this.id,
    required this.title,
    required this.closingDate,
    required this.status,
  });

  final String id;
  final String title;
  final String closingDate;
  final String status;

  factory NearestInvitation.fromJson(Map<String, dynamic> json) {
    return NearestInvitation(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      closingDate: (json['closing_date'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
    );
  }
}

class RecentActivityItem {
  final String type;
  final String id;
  final String title;
  final String status;
  final String reference;
  final String createdAt;
  final double amount;
  final String? invitationId;

  const RecentActivityItem({
    required this.type,
    required this.id,
    required this.title,
    required this.status,
    required this.reference,
    required this.createdAt,
    required this.amount,
    this.invitationId,
  });

  factory RecentActivityItem.fromJson(Map<String, dynamic> json) {
    if (json['type'] is! String ||
        json['id'] is! String ||
        json['title'] is! String ||
        json['status'] is! String ||
        json['reference'] is! String ||
        json['created_at'] is! String ||
        json['amount'] is! num ||
        (json['invitation_id'] != null && json['invitation_id'] is! String)) {
      throw const FormatException('Invalid dashboard activity');
    }

    return RecentActivityItem(
      type: json['type'] as String,
      id: json['id'] as String,
      title: json['title'] as String,
      status: json['status'] as String,
      reference: json['reference'] as String,
      createdAt: json['created_at'] as String,
      amount: (json['amount'] as num).toDouble(),
      invitationId: json['invitation_id'] as String?,
    );
  }
}
