import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/models/app_models.dart';
import 'package:findprocurement/services/auth_api.dart';
import 'package:findprocurement/services/auth_session.dart';
import 'package:findprocurement/services/invitations_api.dart';

void main() {
  test('fetches and parses supplier invitations with bearer token', () async {
    const token =
        'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
    final authClient = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'token': token,
            'user': {
              'id': 2,
              'username': 'supplier2',
              'role': 'supplier',
              'company_id': 2,
              'company_name': 'Maju Teknologi Enterprise',
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final session = AuthSession(api: AuthApi(client: authClient));
    addTearDown(() {
      session.dispose();
      authClient.close();
    });
    await session.login(username: 'supplier2', password: 'password123');

    late http.Request capturedRequest;
    final invitationsClient = MockClient((request) async {
      capturedRequest = request;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 'INV-CONTOH-001',
              'title': 'Bekalan kertas A4',
              'agency': 'UiTM Shah Alam',
              'closing_date': '18 Oct 2026 · 12:00',
              'location': 'Shah Alam, Selangor',
              'status': 'baru',
              'eligibility_status': 'invited',
            },
            {
              'id': 'INV-CONTOH-003',
              'title': 'Perabot bilik mesyuarat',
              'agency': 'UiTM Shah Alam',
              'closing_date': '30 Oct 2026 · 12:00',
              'location': 'Shah Alam, Selangor',
              'status': 'aktif',
              'eligibility_status': 'viewed',
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(invitationsClient.close);

    final invitations =
        await InvitationsApi(client: invitationsClient, session: session)
            .fetchInvitations();

    expect(capturedRequest.method, 'GET');
    expect(capturedRequest.headers['Authorization'], 'Bearer $token');
    expect(invitations, hasLength(2));
    expect(invitations.first.id, 'INV-CONTOH-001');
    expect(invitations.first.status, InvitationStatus.baru);
    expect(invitations.first.eligibilityStatus, 'invited');
    expect(invitations.last.status, InvitationStatus.aktif);
    expect(invitations.last.eligibilityStatus, 'viewed');
  });
}