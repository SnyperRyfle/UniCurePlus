import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/screens/home_screen.dart';
import 'package:findprocurement/services/dashboard_api.dart';

void main() {
  testWidgets('shows live dashboard counts and recent activity',
      (tester) async {
    final client = MockClient((_) async => _dashboardResponse());
    final router = _createRouter(DashboardApi(client: client));
    addTearDown(() {
      router.dispose();
      client.close();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Pembekal Live Sdn. Bhd.'), findsOneWidget);
    expect(find.text('SSM: 201901234567'), findsOneWidget);
    expect(find.text('Pelawaan terbuka'), findsOneWidget);
    expect(find.text('Tawaran aktif'), findsOneWidget);
    expect(find.text('Pesanan baharu'), findsWidgets);
    expect(find.text('Invois belum dibayar'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Bekalan pejabat'), 300);
    expect(find.text('Bekalan pejabat'), findsOneWidget);
    expect(find.text('PO-LIVE-001 · 01/12/2026'), findsOneWidget);

    await tester.tap(find.text('Bekalan pejabat'));
    await tester.pumpAndSettle();
    expect(find.text('Order detail: PO-LIVE-001'), findsOneWidget);
  });

  testWidgets('shows retry after dashboard failure', (tester) async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      if (requests == 1) {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Server unavailable'}),
          500,
          headers: {'content-type': 'application/json'},
        );
      }
      return _dashboardResponse();
    });
    final router = _createRouter(DashboardApi(client: client));
    addTearDown(() {
      router.dispose();
      client.close();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Server unavailable'), findsOneWidget);
    expect(find.text('Cuba lagi'), findsOneWidget);

    await tester.tap(find.text('Cuba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Pembekal Live Sdn. Bhd.'), findsOneWidget);
    expect(requests, 2);
  });
}

GoRouter _createRouter(DashboardApi dashboardApi) {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, __) => HomeScreen(dashboardApi: dashboardApi),
      ),
      GoRoute(
        path: '/pesanan/:id',
        builder: (_, state) => Scaffold(
          body: Center(
            child: Text('Order detail: ${state.pathParameters['id']}'),
          ),
        ),
      ),
      GoRoute(
        path: '/pelawaan',
        builder: (_, __) => const Scaffold(body: Text('Invitations')),
      ),
      GoRoute(
        path: '/tawaran-saya',
        builder: (_, __) => const Scaffold(body: Text('Tenders')),
      ),
      GoRoute(
        path: '/invois',
        builder: (_, __) => const Scaffold(body: Text('Invoices')),
      ),
      GoRoute(
        path: '/notifikasi',
        builder: (_, __) => const Scaffold(body: Text('Notifications')),
      ),
      GoRoute(
        path: '/pelawaan/:id',
        builder: (_, state) => Scaffold(
          body: Text('Invitation detail: ${state.pathParameters['id']}'),
        ),
      ),
      GoRoute(
        path: '/tawaran/rekod',
        builder: (_, __) => const Scaffold(body: Text('Tender record')),
      ),
    ],
  );
}

http.Response _dashboardResponse() {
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
}
