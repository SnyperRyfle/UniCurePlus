import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/models/app_models.dart';
import 'package:findprocurement/screens/profile_screen.dart';
import 'package:findprocurement/services/company_profile_api.dart';

void main() {
  testWidgets('displays company profile details from API', (tester) async {
    final client = MockClient((_) async => http.Response('{}', 200));
    final api = _FakeCompanyProfileApi(
      client: client,
      profile: const CompanyProfile(
        name: 'Maju Teknologi Enterprise',
        registrationNo: '202103098765 (003198765-M)',
        category: 'ICT & Perkakasan Komputer',
        email: 'sales@majutek.com.my',
        phone: '03-5544 8899',
        address: 'No. 8, Seksyen 13,\n40100 Shah Alam, Selangor',
      ),
    );
    final router = GoRouter(
      initialLocation: '/profil',
      routes: [
        GoRoute(
          path: '/profil',
          builder: (_, __) => ProfileScreen(companyProfileApi: api),
        ),
      ],
    );
    addTearDown(() {
      router.dispose();
      client.close();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Maju Teknologi Enterprise'), findsOneWidget);
    expect(find.text('202103098765 (003198765-M)'), findsOneWidget);
    expect(find.text('ICT & Perkakasan Komputer'), findsOneWidget);
    expect(find.text('sales@majutek.com.my'), findsOneWidget);
    expect(find.text('03-5544 8899'), findsOneWidget);
  });

  testWidgets('shows retry option when profile API fails', (tester) async {
    final client = MockClient((_) async => http.Response('{}', 500));
    final api = _FailingCompanyProfileApi(client: client);
    final router = GoRouter(
      initialLocation: '/profil',
      routes: [
        GoRoute(
          path: '/profil',
          builder: (_, __) => ProfileScreen(companyProfileApi: api),
        ),
      ],
    );
    addTearDown(() {
      router.dispose();
      client.close();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal memuatkan profil syarikat.'),
      findsOneWidget,
    );
    expect(find.text('Cuba lagi'), findsOneWidget);
  });
}

class _FakeCompanyProfileApi extends CompanyProfileApi {
  _FakeCompanyProfileApi({required http.Client client, required this.profile})
      : super(client: client);

  final CompanyProfile profile;

  @override
  Future<CompanyProfile> fetchProfile() async => profile;
}

class _FailingCompanyProfileApi extends CompanyProfileApi {
  _FailingCompanyProfileApi({required http.Client client})
      : super(client: client);

  @override
  Future<CompanyProfile> fetchProfile() async {
    throw Exception('Server error');
  }
}