import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/services/auth_api.dart';
import 'package:findprocurement/services/auth_session.dart';
import 'package:findprocurement/services/company_profile_api.dart';

void main() {
  test('fetches and parses supplier company profile with bearer token',
      () async {
    const token =
        'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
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
    final profileClient = MockClient((request) async {
      capturedRequest = request;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'id': 2,
            'name': 'Maju Teknologi Enterprise',
            'registration_no': '202103098765 (003198765-M)',
            'category': 'ICT & Perkakasan Komputer',
            'email': 'sales@majutek.com.my',
            'phone': '03-5544 8899',
            'address': 'No. 8, Seksyen 13,\n40100 Shah Alam, Selangor',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(profileClient.close);

    final profile =
        await CompanyProfileApi(client: profileClient, session: session)
            .fetchProfile();

    expect(capturedRequest.method, 'GET');
    expect(capturedRequest.headers['Authorization'], 'Bearer $token');
    expect(profile.name, 'Maju Teknologi Enterprise');
    expect(profile.registrationNo, '202103098765 (003198765-M)');
    expect(profile.category, 'ICT & Perkakasan Komputer');
    expect(profile.email, 'sales@majutek.com.my');
    expect(profile.phone, '03-5544 8899');
  });

  test('defaults nullable profile columns to dash', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'id': 3,
            'name': 'Syarikat Baharu Sdn. Bhd.',
            'registration_no': '202601000001',
            'category': null,
            'email': null,
            'phone': null,
            'address': null,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final profile = await CompanyProfileApi(client: client).fetchProfile();

    expect(profile.name, 'Syarikat Baharu Sdn. Bhd.');
    expect(profile.category, '-');
    expect(profile.email, '-');
    expect(profile.phone, '-');
    expect(profile.address, '-');
  });
}