import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/data/dummy_data.dart';
import 'package:findprocurement/data/tender_draft_store.dart';
import 'package:findprocurement/models/app_models.dart';
import 'package:findprocurement/screens/tawaran_saya_screen.dart';
import 'package:findprocurement/screens/tender/tender_delivery_record_screen.dart';
import 'package:findprocurement/screens/tender/tender_document_screen.dart';
import 'package:findprocurement/screens/tender/tender_price_screen.dart';
import 'package:findprocurement/screens/tender/tender_review_screen.dart';
import 'package:findprocurement/screens/tender/tender_spec_screen.dart';
import 'package:findprocurement/screens/tender/tender_success_screen.dart';
import 'package:findprocurement/services/invitations_api.dart';
import 'package:findprocurement/services/tenders_api.dart';

void main() {
  setUp(() {
    TenderDraftStore.instance.reset();
  });

  testWidgets('lists supplier tenders and opens delivery record details',
          (tester) async {
        final client = MockClient((_) async => http.Response('{}', 200));
        final tendersApi = _FakeTendersApi(
          client: client,
          tenders: const [
            Tender(
              id: 'TWR-CONTOH-011',
              title: 'Bekalan kertas A4',
              invitationId: 'INV-CONTOH-001',
              submittedDate: '14 Oct 2026',
              amount: 2308.00,
              status: 'Dihantar',
            ),
          ],
        );
        final router = _createRouter(tendersApi: tendersApi);
        addTearDown(() {
          router.dispose();
          client.close();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.text('Bekalan kertas A4'), findsOneWidget);
        expect(find.text('RM2308.00'), findsOneWidget);

        await tester.tap(find.text('Bekalan kertas A4'));
        await tester.pumpAndSettle();

        expect(find.text('Rekod penghantaran'), findsOneWidget);
        expect(find.text('TWR-CONTOH-011'), findsOneWidget);
      });

  testWidgets('completes 4-step tender wizard and submits to API',
          (tester) async {
        final client = MockClient((_) async => http.Response('{}', 200));
        final tendersApi = _FakeTendersApi(client: client, tenders: const []);
        final invitationsApi = _FakeInvitationsApi(client: client);
        final router = _createRouter(
          tendersApi: tendersApi,
          invitationsApi: invitationsApi,
          initialLocation: '/tawaran/baru/spesifikasi?inv=INV-CONTOH-003',
        );
        addTearDown(() {
          router.dispose();
          client.close();
        });

        // Seed quantity and price since TenderDraftStore no longer uses dummy defaults
        TenderDraftStore.instance.updateSpec(
          spec: DummyData.specifications[1],
          qty: 50,
        );
        TenderDraftStore.instance.updatePrice(23.00);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        // Step 1: Select specification
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(DummyData.specifications[1]).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Seterusnya: Harga'));
        await tester.pumpAndSettle();

        // Step 2: Price
        expect(find.text('Tawaran harga'), findsOneWidget);
        await tester.tap(find.text('Seterusnya: Dokumen'));
        await tester.pumpAndSettle();

        // Step 3: Upload document
        expect(find.text('Dokumen tawaran'), findsOneWidget);
        await tester.tap(find.text('Pilih fail'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Seterusnya: Semak'));
        await tester.pumpAndSettle();

        // Step 4: Review & submit
        expect(find.text('Semak & hantar'), findsOneWidget);
        expect(find.text('Perabot bilik mesyuarat'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byType(CheckboxListTile),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('RM1150.00'), findsOneWidget);
        await tester.tap(find.byType(CheckboxListTile));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Hantar tawaran'));
        await tester.pumpAndSettle();

        expect(tendersApi.lastSubmittedInvitationId, 'INV-CONTOH-003');
        expect(tendersApi.lastSubmittedAmount, 1150.00);
        expect(find.text('Tawaran dihantar'), findsOneWidget);
      });
}

GoRouter _createRouter({
  required TendersApi tendersApi,
  InvitationsApi? invitationsApi,
  String initialLocation = '/tawaran-saya',
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/tawaran-saya',
        builder: (_, __) => TawaranSayaScreen(tendersApi: tendersApi),
      ),
      GoRoute(
        path: '/tawaran/baru/spesifikasi',
        builder: (_, state) => TenderSpecScreen(
          invitationId: state.uri.queryParameters['inv'],
          invitationsApi: invitationsApi,
        ),
      ),
      GoRoute(
        path: '/tawaran/baru/harga',
        builder: (_, __) => const TenderPriceScreen(),
      ),
      GoRoute(
        path: '/tawaran/baru/dokumen',
        builder: (_, __) => TenderDocumentScreen(
          onPickFile: () async => 'dokumen_sokongan.pdf',
        ),
      ),
      GoRoute(
        path: '/tawaran/baru/semak',
        builder: (_, __) => TenderReviewScreen(tendersApi: tendersApi),
      ),
      GoRoute(
        path: '/tawaran/berjaya',
        builder: (_, __) => const TenderSuccessScreen(),
      ),
      GoRoute(
        path: '/tawaran/rekod',
        builder: (_, __) => const TenderDeliveryRecordScreen(),
      ),
    ],
  );
}

class _FakeTendersApi extends TendersApi {
  _FakeTendersApi({required http.Client client, required this.tenders})
      : super(client: client);

  final List<Tender> tenders;
  String? lastSubmittedInvitationId;
  double? lastSubmittedAmount;

  @override
  Future<List<Tender>> fetchTenders() async => tenders;

  @override
  Future<Tender> submitTender({
    required String invitationId,
    required double amount,
    String status = 'Dihantar',
  }) async {
    lastSubmittedInvitationId = invitationId;
    lastSubmittedAmount = amount;
    return Tender(
      id: 'TWR-TEST-999',
      title: 'Perabot bilik mesyuarat',
      invitationId: invitationId,
      submittedDate: '30 Nov 2026',
      amount: amount,
      status: status,
    );
  }
}

class _FakeInvitationsApi extends InvitationsApi {
  _FakeInvitationsApi({required http.Client client}) : super(client: client);

  @override
  Future<List<Invitation>> fetchInvitations() async => const [
    Invitation(
      id: 'INV-CONTOH-003',
      title: 'Perabot bilik mesyuarat',
      agency: 'UiTM Shah Alam',
      closingDate: '30 Oct 2026 · 12:00',
      location: 'Shah Alam, Selangor',
      status: InvitationStatus.aktif,
      eligibilityStatus: 'viewed',
    ),
  ];
}