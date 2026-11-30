import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/services/orders_api.dart';

void main() {
  test('posts the order ID and parses the accepted order', () async {
    late http.Request capturedRequest;
    final client = MockClient((request) async {
      capturedRequest = request;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'id': 'PO-CONTOH-018',
            'po_number': 'PO-CONTOH-018',
            'title': 'Toner pencetak',
            'agency': 'UiTM Puncak Alam',
            'quantity': 6,
            'amount': 1800,
            'status': 'Diterima',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final order = await OrdersApi(client: client).acceptOrder(
      '  PO-CONTOH-018  ',
    );

    expect(capturedRequest.method, 'POST');
    expect(jsonDecode(capturedRequest.body), {'order_id': 'PO-CONTOH-018'});
    expect(capturedRequest.headers['content-type'], 'application/json');
    expect(order.id, 'PO-CONTOH-018');
    expect(order.status, 'Diterima');
  });

  test('surfaces an order acceptance API error', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'success': false,
          'message': 'Order not found',
        }),
        404,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    expect(
      () => OrdersApi(client: client).acceptOrder('PO-NOT-FOUND'),
      throwsA(
        isA<OrdersApiException>().having(
          (error) => error.message,
          'message',
          'Order not found',
        ),
      ),
    );
  });
}
