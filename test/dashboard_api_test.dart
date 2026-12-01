import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/services/dashboard_api.dart';

void main() {
  test('fetches and parses the supplier dashboard', () async {
    late http.Request capturedRequest;
    final client = MockClient((request) async {
      capturedRequest = request;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'company': {
              'name': 'Pembekal Live Sdn. Bhd.',
              'ssm_no': '201901234567',
            },
            'counts': {
              'active_invitations': 3,
              'submitted_tenders': 2,
              'new_orders': 1,
              'unpaid_invoices': 4,
            },
            'recent_activities': [
              {
                'type': 'order',
                'id': 'PO-LIVE-001',
                'title': 'Bekalan pejabat',
                'status': 'Pesanan baharu',
                'reference': 'PO-LIVE-001',
                'created_at': '2026-12-01 10:30:00',
                'amount': 1250,
                'invitation_id': null,
              },
            ],
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final dashboard =
        await DashboardApi(client: client).fetchDashboardSummary();

    expect(capturedRequest.method, 'GET');
    expect(capturedRequest.url.path, '/uitm_api/dashboard.php');
    expect(dashboard.companyName, 'Pembekal Live Sdn. Bhd.');
    expect(dashboard.ssmNo, '201901234567');
    expect(dashboard.activeInvitations, 3);
    expect(dashboard.submittedTenders, 2);
    expect(dashboard.newOrders, 1);
    expect(dashboard.unpaidInvoices, 4);
    expect(dashboard.recentActivities.single.id, 'PO-LIVE-001');
    expect(dashboard.recentActivities.single.amount, 1250);
  });

  test('surfaces dashboard API errors', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'success': false,
          'message': 'Session expired',
        }),
        401,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    expect(
      () => DashboardApi(client: client).fetchDashboardSummary(),
      throwsA(
        isA<DashboardApiException>().having(
          (error) => error.message,
          'message',
          'Session expired',
        ),
      ),
    );
  });
}
