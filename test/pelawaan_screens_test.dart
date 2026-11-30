import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/models/app_models.dart';
import 'package:findprocurement/screens/pelawaan_detail_screen.dart';
import 'package:findprocurement/screens/pelawaan_list_screen.dart';
import 'package:findprocurement/services/invitations_api.dart';

void main() {
  testWidgets('lists supplier invitations and opens dynamic detail screen',
      (tester) async {
    final client = MockClient((_) async => http.Response('{}', 200));
    final api = _FakeInvitationsApi(
      client: client,
      invitations: const [
        Invitation(
          id: 'INV-CONTOH-003',
          title: 'Perabot bilik mesyuarat',
          agency: 'UiTM Shah Alam',
          closingDate: '30 Oct 2026 · 12:00',
          location: 'Shah Alam, Selangor',
          status: InvitationStatus.aktif,
          eligibilityStatus: 'viewed',
        ),
      ],
    );
    final router = _createRouter(api);
    addTearDown(() {
      router.dispose();
      client.close();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Perabot bilik mesyuarat'), findsOneWidget);
    expect(find.text('UiTM Shah Alam'), findsOneWidget);

    await tester.tap(find.text('Perabot bilik mesyuarat'));
    await tester.pumpAndSettle();

    expect(find.text('INV-CONTOH-003'), findsOneWidget);
    expect(find.text('Telah dilihat'), findsOneWidget);
    expect(find.text('50 rim'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(find.text('Sediakan tawaran'), findsOneWidget);
  });

  testWidgets('shows retry state when invitations API fails', (tester) async {
    final client = MockClient((_) async => http.Response('{}', 500));
    final api = _FailingInvitationsApi(client: client);
    final router = _createRouter(api);
    addTearDown(() {
      router.dispose();
      client.close();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(
      find.text('Pelawaan tidak dapat dimuat daripada server.'),
      findsOneWidget,
    );
    expect(find.text('Cuba lagi'), findsOneWidget);
  });
}

GoRouter _createRouter(InvitationsApi api) {
  return GoRouter(
    initialLocation: '/pelawaan',
    routes: [
      GoRoute(
        path: '/pelawaan',
        builder: (_, __) => PelawaanListScreen(invitationsApi: api),
      ),
      GoRoute(
        path: '/pelawaan/:id',
        builder: (_, state) => PelawaanDetailScreen(
          invitationId: state.pathParameters['id']!,
          invitationsApi: api,
        ),
      ),
    ],
  );
}

class _FakeInvitationsApi extends InvitationsApi {
  _FakeInvitationsApi({required http.Client client, required this.invitations})
      : super(client: client);

  final List<Invitation> invitations;

  @override
  Future<List<Invitation>> fetchInvitations() async => invitations;
}

class _FailingInvitationsApi extends InvitationsApi {
  _FailingInvitationsApi({required http.Client client}) : super(client: client);

  @override
  Future<List<Invitation>> fetchInvitations() async {
    throw Exception('Server error');
  }
}