import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/models/app_models.dart';
import 'package:findprocurement/router/app_router.dart';
import 'package:findprocurement/screens/admin/admin_invoices_screen.dart';
import 'package:findprocurement/screens/admin/admin_tenders_screen.dart';
import 'package:findprocurement/services/auth_api.dart';
import 'package:findprocurement/services/auth_session.dart';
import 'package:findprocurement/services/dashboard_api.dart';
import 'package:findprocurement/services/invoices_api.dart';
import 'package:findprocurement/services/orders_api.dart';
import 'package:findprocurement/services/tenders_api.dart';
import 'package:findprocurement/screens/admin/admin_invitations_screen.dart';
import 'package:findprocurement/services/company_profile_api.dart';
import 'package:findprocurement/services/invitations_api.dart';
import 'package:findprocurement/screens/admin/admin_orders_screen.dart';

void main() {
  group('procurement fundamentals', () {
    test('procurement documents provide polymorphic summaries and timelines',
        () {
      final List<ProcurementDocument> documents = [
        const Tender(
          id: 'TWR-1',
          title: 'Bekalan kertas',
          submittedDate: '01 Dec 2026',
          amount: 100,
          status: 'Dihantar',
          companyName: 'Pembekal A',
          agency: 'UiTM Shah Alam',
        ),
        const Order(
          id: 'PO-1',
          poNumber: 'PO-1',
          title: 'Bekalan kertas',
          agency: 'UiTM Shah Alam',
          quantity: 10,
          amount: 100,
          status: 'Pesanan baharu',
          companyName: 'Pembekal A',
        ),
        const Invoice(
          id: 'INV-1',
          invoiceNo: 'INV-1',
          orderRef: 'PO-1',
          date: '2026-12-01',
          amount: 100,
          status: 'Dihantar',
        ),
      ];

      expect(documents.map((item) => item.title), [
        'Bekalan kertas',
        'Bekalan kertas',
        'INV-1',
      ]);
      expect(
          documents.every((item) => item.summarySubtitle().isNotEmpty), isTrue);
      expect(documents.every((item) => item.buildTimelineSteps().isNotEmpty),
          isTrue);
    });

    test('procurement queue processes items FIFO', () {
      final queue = ProcurementQueue<String>();
      queue.enqueue('first');
      queue.enqueue('second');

      expect(queue.peek, 'first');
      expect(queue.dequeue(), 'first');
      expect(queue.dequeue(), 'second');
      expect(queue.dequeue(), isNull);
      expect(queue.isEmpty, isTrue);
    });

    test('action history processes items LIFO, newest first', () {
      final stack = ActionHistoryStack.instance;
      while (stack.pop() != null) {}
      final first = AdminActionRecord(
        title: 'First',
        subtitle: 'A',
        timestamp: DateTime(2026),
      );
      final second = AdminActionRecord(
        title: 'Second',
        subtitle: 'B',
        timestamp: DateTime(2026, 12),
      );
      stack.push(first);
      stack.push(second);

      expect(stack.peek, same(second));
      expect(stack.items, [second, first]);
      expect(stack.pop(), same(second));
      expect(stack.pop(), same(first));
      expect(stack.pop(), isNull);
    });

    test('procurement stages traverse forward and backward', () {
      final chain = ProcurementStageChain(completedStages: 2);
      final tender = chain.first!;
      final order = tender.next!;
      final invoice = order.next!;
      final paid = invoice.next!;

      expect(chain.length, 4);
      expect(
        [tender.title, order.title, invoice.title, paid.title],
        ['Tawaran', 'Pesanan', 'Invois', 'Dibayar'],
      );
      expect(paid.previous, same(invoice));
      expect(invoice.previous, same(order));
      expect(tender.done, isTrue);
      expect(order.done, isTrue);
      expect(invoice.done, isFalse);
    });

    test('supplier search tree traverses A-Z in-order and filters by query', () {
      final tree = SupplierSearchTree<String>();
      tree.insert('Zebra Supply', 'Zebra Supply');
      tree.insert('Alpha Trading', 'Alpha Trading');
      tree.insert('Maju Teknologi', 'Maju Teknologi');

      expect(tree.length, 3);
      expect(
        tree.inOrder(),
        ['Alpha Trading', 'Maju Teknologi', 'Zebra Supply'],
      );
      expect(tree.inOrder(query: 'maju'), ['Maju Teknologi']);
    });
  });

  testWidgets('admin and supplier sessions redirect to their home screens',
      (tester) async {
    for (final role in ['admin', 'supplier']) {
      final authClient = MockClient((_) async => http.Response(
            jsonEncode(_loginBody(role)),
            200,
            headers: {'content-type': 'application/json'},
          ));
      final session = AuthSession(api: AuthApi(client: authClient));
      final dashboardClient = MockClient((_) async => _dashboardResponse(role));
      final dashboardApi = DashboardApi(
        client: dashboardClient,
        session: session,
      );
      final router = AppRouter.createRouter(
        authSession: session,
        dashboardApi: dashboardApi,
        tendersApi: TendersApi(session: session),
        ordersApi: OrdersApi(session: session),
        invoicesApi: InvoicesApi(session: session),
      );
      addTearDown(() {
        router.dispose();
        session.dispose();
        authClient.close();
        dashboardClient.close();
      });

      await session.login(username: role, password: 'pass');
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        role == 'admin' ? '/admin/home' : '/home',
      );
      expect(
        find.text(role == 'admin' ? 'Dashboard pentadbir' : 'Selamat datang'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('admin can evaluate a tender and issue a purchase order',
      (tester) async {
    var status = 'Dihantar';
    var hasOrder = false;
    final requests = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return _tenderListResponse(status, hasOrder);
      }

      final body = jsonDecode(request.body) as Map<String, dynamic>;
      requests.add(body);
      if (body['action'] == 'evaluate') {
        status = body['status'] as String;
        return _tenderResponse(status, hasOrder);
      }
      if (body['action'] == 'issue') {
        hasOrder = true;
        return _orderResponse();
      }
      return http.Response('{}', 400);
    });
    final tendersApi = TendersApi(client: client);
    final ordersApi = OrdersApi(client: client);
    final seedTenders = await tendersApi.fetchAdminTenders();
    expect(seedTenders.single.companyName, 'Pembekal Mantap');
    addTearDown(() {
      client.close();
      while (ActionHistoryStack.instance.pop() != null) {}
    });

    await tester.pumpWidget(
      MaterialApp(
        home: AdminTendersScreen(
          tendersApi: tendersApi,
          ordersApi: ordersApi,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Pembekal Mantap'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('Terima'));
    await tester.pumpAndSettle();
    expect(find.text('Semakan tawaran'), findsOneWidget);
    await tester.tap(find.text('Terima').last);
    await tester.pumpAndSettle();

    expect(status, 'Berjaya');
    expect(find.text('Keluarkan pesanan'), findsOneWidget);

    await tester.ensureVisible(find.text('Keluarkan pesanan'));
    await tester.tap(find.text('Keluarkan pesanan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teruskan'));
    await tester.pumpAndSettle();

    expect(hasOrder, isTrue);
    expect(requests, [
      {'action': 'evaluate', 'tender_id': 'TWR-1', 'status': 'Berjaya'},
      {'action': 'issue', 'tender_id': 'TWR-1', 'quantity': 1},
    ]);
    expect(ActionHistoryStack.instance.items, hasLength(2));
    expect(
        ActionHistoryStack.instance.items.first.title, 'Pesanan dikeluarkan');
  });

  testWidgets('admin can settle an invoice through the FIFO queue',
      (tester) async {
    var paid = false;
    late Map<String, dynamic> submittedBody;
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return _invoiceListResponse(paid);
      }
      submittedBody = jsonDecode(request.body) as Map<String, dynamic>;
      paid = true;
      return _invoiceResponse('Dibayar');
    });
    addTearDown(() {
      client.close();
      while (ActionHistoryStack.instance.pop() != null) {}
    });

    await tester.pumpWidget(
      MaterialApp(
        home: AdminInvoicesScreen(invoicesApi: InvoicesApi(client: client)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Proses Giliran (FIFO)'), findsOneWidget);
    await tester.tap(find.text('Proses Giliran (FIFO)'));
    await tester.pumpAndSettle();

    expect(paid, isTrue);
    expect(submittedBody, {'action': 'mark_paid', 'invoice_id': 'INV-1'});
    expect(find.text('Dibayar'), findsOneWidget);
    expect(ActionHistoryStack.instance.peek?.title, 'Invois dibayar');
  });

  testWidgets('admin can publish and close an invitation', (tester) async {
    final List invitations = [
      {
        'id': 'INV-1',
        'title': 'Bekalan kertas A4',
        'agency': 'UiTM Shah Alam',
        'closing_date': '18 Dec 2026 · 12:00',
        'location': 'Shah Alam, Selangor',
        'status': 'aktif',
        'invited_count': 1,
        'submitted_count': 0,
      },
    ];
    final client = MockClient((request) async {
      if (request.url.path.endsWith('company_profile.php')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 1,
                'name': 'Pembekal Mantap Sdn. Bhd.',
                'registration_no': '1234567-A',
                'category': 'Bekalan',
                'email': 'a@contoh.com',
                'phone': '03-12345678',
                'address': 'Shah Alam',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({'success': true, 'data': invitations}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['action'] == 'create') {
        final created = {
          'id': 'INV-2',
          'title': body['title'],
          'agency': body['agency'],
          'closing_date': '25 Dec 2026 · 17:00',
          'location': body['location'],
          'status': 'baru',
          'invited_count': (body['company_ids'] as List).length,
          'submitted_count': 0,
        };
        invitations.add(created);
        return http.Response(
          jsonEncode({'success': true, 'data': created}),
          201,
          headers: {'content-type': 'application/json'},
        );
      }
      if (body['action'] == 'close') {
        final target = invitations.firstWhere(
          (item) => item['id'] == body['invitation_id'],
        );
        target['status'] = 'tutup';
        return http.Response(
          jsonEncode({'success': true, 'data': target}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 400);
    });
    addTearDown(() {
      client.close();
      while (ActionHistoryStack.instance.pop() != null) {}
    });

    await tester.pumpWidget(
      MaterialApp(
        home: AdminInvitationsScreen(
          invitationsApi: InvitationsApi(client: client),
          companyProfileApi: CompanyProfileApi(client: client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bekalan kertas A4'), findsOneWidget);

    await tester.tap(find.text('Pelawaan Baharu'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tajuk Pelawaan'),
      'Toner Pencetak',
    );
    await tester.tap(find.text('Pembekal Mantap Sdn. Bhd. (1234567-A)'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Terbitkan Pelawaan'));
    await tester.tap(find.text('Terbitkan Pelawaan'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Toner Pencetak'), findsOneWidget);
    
    await tester.drag(find.byType(ListView), const Offset(0, 160));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tutup Pelawaan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tutup Pelawaan').last);
    await tester.pumpAndSettle();

    expect(find.text('Tutup'), findsOneWidget);
  });

test('order linked list tallies status counts and updates nodes in-place', () {
    final list = OrderLinkedList.fromIterable([
      const Order(
        id: 'PO-1',
        poNumber: 'PO-1',
        title: 'Kertas A4',
        agency: 'UiTM Shah Alam',
        quantity: 5,
        amount: 250,
        status: 'Diterima',
        companyName: 'Pembekal Mantap',
      ),
      const Order(
        id: 'PO-2',
        poNumber: 'PO-2',
        title: 'Toner',
        agency: 'UiTM Shah Alam',
        quantity: 2,
        amount: 400,
        status: 'Pesanan baharu',
        companyName: 'Maju Teknologi',
      ),
    ]);

    expect(list.countByStatus(), [2, 1, 1, 0]);
    expect(list.filter(statusFilter: 'Diterima').single.poNumber, 'PO-1');

    final updated = list.replaceById(
      const Order(
        id: 'PO-1',
        poNumber: 'PO-1',
        title: 'Kertas A4',
        agency: 'UiTM Shah Alam',
        quantity: 5,
        amount: 250,
        status: 'Dihantar',
        companyName: 'Pembekal Mantap',
      ),
    );

    expect(updated, isTrue);
    expect(list.countByStatus(), [2, 1, 0, 1]);
  });

  testWidgets('admin can confirm delivery of an accepted purchase order',
      (tester) async {
    var delivered = false;
    late Map<String, dynamic> submittedBody;
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'PO-1',
                'po_number': 'PO-1',
                'tender_id': 'TWR-1',
                'company_id': 1,
                'company_name': 'Pembekal Mantap',
                'registration_no': '1234567-A',
                'title': 'Bekalan kertas',
                'agency': 'UiTM Shah Alam',
                'quantity': 1,
                'amount': 100,
                'status': delivered ? 'Dihantar' : 'Diterima',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      submittedBody = jsonDecode(request.body) as Map<String, dynamic>;
      delivered = true;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'id': 'PO-1',
            'po_number': 'PO-1',
            'tender_id': 'TWR-1',
            'company_id': 1,
            'company_name': 'Pembekal Mantap',
            'registration_no': '1234567-A',
            'title': 'Bekalan kertas',
            'agency': 'UiTM Shah Alam',
            'quantity': 1,
            'amount': 100,
            'status': 'Dihantar',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(() {
      client.close();
      while (ActionHistoryStack.instance.pop() != null) {}
    });

    await tester.pumpWidget(
      MaterialApp(
        home: AdminOrdersScreen(ordersApi: OrdersApi(client: client)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Giliran penghantaran seterusnya: PO-1'), findsOneWidget);

    await tester.tap(find.text('PO-1'));
    await tester.pumpAndSettle();

// Scroll ListView up so the button is above the bottom navigation bar
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sahkan penghantaran'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sahkan'));
    await tester.pumpAndSettle();

    expect(delivered, isTrue);
    expect(submittedBody, {'action': 'deliver', 'order_id': 'PO-1'});
    expect(find.text('Dihantar'), findsOneWidget);
    expect(
      ActionHistoryStack.instance.peek?.title,
      'Penghantaran disahkan (PO-1)',
    );
  });

}

Map<String, dynamic> _loginBody(String role) => {
      'success': true,
      'data': {
        'token': 'a' * 64,
        'user': {
          'id': 1,
          'username': role,
          'role': role,
          'company_id': role == 'admin' ? null : 1,
          'company_name':
              role == 'admin' ? 'Pentadbir UiTM' : 'Pembekal Mantap',
        },
      },
    };

http.Response _dashboardResponse(String role) => http.Response(
      jsonEncode({
        'success': true,
        'data': {
          'company': {
            'name': role == 'admin' ? 'Pentadbir UiTM' : 'Pembekal Mantap',
            'ssm_no': role == 'admin' ? 'ADMIN-UITM' : '123',
          },
          'counts': {
            'active_invitations': 1,
            'submitted_tenders': 1,
            'new_orders': 1,
            'unpaid_invoices': 1,
            'unread_notifications': 0,
          },
          'nearest_invitation': null,
          'recent_activities': [],
        },
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

http.Response _tenderListResponse(String status, bool hasOrder) =>
    http.Response(
      jsonEncode({
        'success': true,
        'data': [
          {
            'id': 'TWR-1',
            'title': 'Bekalan kertas',
            'invitation_id': 'INV-1',
            'company_id': 1,
            'company_name': 'Pembekal Mantap',
            'agency': 'UiTM Shah Alam',
            'submitted_date': '01 Dec 2026',
            'amount': 100,
            'status': status,
            'has_order': hasOrder,
          },
        ],
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

http.Response _tenderResponse(String status, bool hasOrder) => http.Response(
      jsonEncode({
        'success': true,
        'data': {
          'id': 'TWR-1',
          'title': 'Bekalan kertas',
          'invitation_id': 'INV-1',
          'company_id': 1,
          'company_name': 'Pembekal Mantap',
          'agency': 'UiTM Shah Alam',
          'submitted_date': '01 Dec 2026',
          'amount': 100,
          'status': status,
          'has_order': hasOrder,
        },
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

http.Response _orderResponse() => http.Response(
      jsonEncode({
        'success': true,
        'data': {
          'id': 'PO-1',
          'po_number': 'PO-1',
          'tender_id': 'TWR-1',
          'company_id': 1,
          'company_name': 'Pembekal Mantap',
          'title': 'Bekalan kertas',
          'agency': 'UiTM Shah Alam',
          'quantity': 1,
          'amount': 100,
          'status': 'Pesanan baharu',
        },
      }),
      201,
      headers: {'content-type': 'application/json'},
    );

http.Response _invoiceListResponse(bool paid) => http.Response(
      jsonEncode({
        'success': true,
        'data': [
          {
            'id': 'INV-1',
            'invoice_no': 'INV-2026-1',
            'order_ref': 'PO-1',
            'company_id': 1,
            'company_name': 'Pembekal Mantap',
            'agency': 'UiTM Shah Alam',
            'date': '2026-12-01',
            'amount': 100,
            'status': paid ? 'Dibayar' : 'Dihantar',
          },
        ],
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

http.Response _invoiceResponse(String status) => http.Response(
      jsonEncode({
        'success': true,
        'data': {
          'id': 'INV-1',
          'invoice_no': 'INV-2026-1',
          'order_ref': 'PO-1',
          'company_id': 1,
          'company_name': 'Pembekal Mantap',
          'agency': 'UiTM Shah Alam',
          'date': '2026-12-01',
          'amount': 100,
          'status': status,
        },
      }),
      200,
      headers: {'content-type': 'application/json'},
    );
