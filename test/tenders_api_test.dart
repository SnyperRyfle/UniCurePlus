import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/services/tenders_api.dart';

void main() {
  test('fetches and parses supplier tenders', () async {
    late http.Request capturedRequest;
    final client = MockClient((request) async {
      capturedRequest = request;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 'TWR-CONTOH-011',
              'title': 'Bekalan kertas A4',
              'invitation_id': 'INV-CONTOH-001',
              'submitted_date': '14 Oct 2026',
              'amount': 2308,
              'status': 'Dihantar',
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final tenders = await TendersApi(client: client).fetchTenders();

    expect(capturedRequest.method, 'GET');
    expect(tenders, hasLength(1));
    expect(tenders.single.id, 'TWR-CONTOH-011');
    expect(tenders.single.invitationId, 'INV-CONTOH-001');
    expect(tenders.single.amount, 2308.00);
  });

  test('posts tender submission and parses created tender', () async {
    late http.Request capturedRequest;
    final client = MockClient((request) async {
      capturedRequest = request;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'id': 'TWR-ABCD1234',
            'title': 'Perabot bilik mesyuarat',
            'invitation_id': 'INV-CONTOH-003',
            'submitted_date': '30 Nov 2026',
            'amount': 1150,
            'status': 'Dihantar',
          },
        }),
        201,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final tender = await TendersApi(client: client).submitTender(
      invitationId: ' INV-CONTOH-003 ',
      amount: 1150.00,
    );

    expect(capturedRequest.method, 'POST');
    expect(jsonDecode(capturedRequest.body), {
      'invitation_id': 'INV-CONTOH-003',
      'amount': 1150.0,
      'status': 'Dihantar',
    });
    expect(tender.id, 'TWR-ABCD1234');
    expect(tender.status, 'Dihantar');
  });

  test('surfaces closed invitation error on submit', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'success': false,
          'message': 'Invitation is already closed',
        }),
        409,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    expect(
      () => TendersApi(client: client).submitTender(
        invitationId: 'INV-CONTOH-004',
        amount: 500,
      ),
      throwsA(
        isA<TendersApiException>().having(
          (error) => error.message,
          'message',
          'Invitation is already closed',
        ),
      ),
    );
  });
}