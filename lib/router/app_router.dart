import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/app_models.dart';
import '../screens/admin/admin_home_screen.dart';
import '../screens/admin/admin_invitations_screen.dart';
import '../screens/admin/admin_invoices_screen.dart';
import '../screens/admin/admin_orders_screen.dart';
import '../screens/admin/admin_profile_screen.dart';
import '../screens/admin/admin_tenders_screen.dart';
import '../screens/home_screen.dart';
import '../screens/invoice/invoice_create_screen.dart';
import '../screens/invoice/invoice_list_screen.dart';
import '../screens/invoice/invoice_status_screen.dart';
import '../screens/invoice/invoice_success_screen.dart';
import '../screens/login_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/pelawaan_detail_screen.dart';
import '../screens/pelawaan_list_screen.dart';
import '../screens/pesanan_accepted_screen.dart';
import '../screens/pesanan_detail_screen.dart';
import '../screens/pesanan_list_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/tawaran_saya_screen.dart';
import '../screens/tender/tender_delivery_record_screen.dart';
import '../screens/tender/tender_document_screen.dart';
import '../screens/tender/tender_price_screen.dart';
import '../screens/tender/tender_review_screen.dart';
import '../screens/tender/tender_spec_screen.dart';
import '../screens/tender/tender_success_screen.dart';
import '../services/auth_session.dart';
import '../services/company_profile_api.dart';
import '../services/dashboard_api.dart';
import '../services/invitations_api.dart';
import '../services/invoices_api.dart';
import '../services/orders_api.dart';
import '../services/tenders_api.dart';

/// Central go_router configuration for the whole app.
class AppRouter {
  AppRouter._();

  static final GoRouter router = createRouter(initialLocation: '/splash');

  static GoRouter createRouter({
    String initialLocation = '/login',
    AuthSession? authSession,
    DashboardApi? dashboardApi,
    InvitationsApi? invitationsApi,
    CompanyProfileApi? companyProfileApi,
    TendersApi? tendersApi,
    OrdersApi? ordersApi,
    InvoicesApi? invoicesApi,
  }) {
    final session = authSession ?? AuthSession.instance;
    return GoRouter(
      initialLocation: initialLocation,
      refreshListenable: session,
      redirect: (context, state) {
        final location = state.matchedLocation;
        if (location == '/splash') {
          return null;
        }
        if (!session.isAuthenticated) {
          return location == '/login' ? null : '/login';
        }
        if (session.isAdmin) {
          if (location == '/login' ||
              location == '/home' ||
              !location.startsWith('/admin/')) {
            return '/admin/home';
          }
          return null;
        }
        if (location == '/login' || location.startsWith('/admin/')) {
          return '/home';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/splash',
          builder: (_, __) => SplashScreen(authSession: session),
        ),
        GoRoute(
          path: '/login',
          builder: (_, __) => const LoginScreen(),
        ),

        // ---- Main tabs ----
        GoRoute(
          path: '/home',
          builder: (_, __) => HomeScreen(dashboardApi: dashboardApi),
        ),
        GoRoute(
          path: '/admin/home',
          builder: (_, __) => AdminHomeScreen(
            dashboardApi: dashboardApi,
            companyProfileApi: companyProfileApi,
          ),
        ),
        GoRoute(
          path: '/admin/pelawaan',
          builder: (_, __) => AdminInvitationsScreen(
            invitationsApi: invitationsApi,
            companyProfileApi: companyProfileApi,
          ),
        ),
        GoRoute(
          path: '/admin/tawaran',
          builder: (_, __) => AdminTendersScreen(
            tendersApi: tendersApi,
            ordersApi: ordersApi,
          ),
        ),
        GoRoute(
          path: '/admin/pesanan',
          builder: (_, __) => AdminOrdersScreen(ordersApi: ordersApi),
        ),
        GoRoute(
          path: '/admin/invois',
          builder: (_, __) => AdminInvoicesScreen(invoicesApi: invoicesApi),
        ),
        GoRoute(
          path: '/admin/profil',
          builder: (_, __) => AdminProfileScreen(authSession: session),
        ),
        GoRoute(
          path: '/pelawaan',
          builder: (_, __) => const PelawaanListScreen(),
        ),
        GoRoute(
          path: '/pelawaan/:id',
          builder: (_, state) =>
              PelawaanDetailScreen(invitationId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/tawaran-saya',
          builder: (_, __) => const TawaranSayaScreen(),
        ),
        GoRoute(
          path: '/pesanan',
          builder: (_, __) => const PesananListScreen(),
        ),
        GoRoute(
          path: '/pesanan/:id',
          builder: (_, state) =>
              PesananDetailScreen(orderId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/pesanan/:id/diterima',
          builder: (_, state) => PesananAcceptedScreen(
            orderId: state.pathParameters['id']!,
            order: state.extra is Order ? state.extra as Order : null,
          ),
        ),
        GoRoute(
          path: '/profil',
          builder: (_, __) => const ProfileScreen(),
        ),
        GoRoute(
          path: '/notifikasi',
          builder: (_, __) => const NotificationsScreen(),
        ),

        // ---- Tender creation wizard ----
        GoRoute(
          path: '/tawaran/baru/spesifikasi',
          builder: (_, state) => TenderSpecScreen(
            invitationId: state.uri.queryParameters['inv'],
          ),
        ),
        GoRoute(
          path: '/tawaran/baru/harga',
          builder: (_, __) => const TenderPriceScreen(),
        ),
        GoRoute(
          path: '/tawaran/baru/dokumen',
          builder: (_, __) => const TenderDocumentScreen(),
        ),
        GoRoute(
          path: '/tawaran/baru/semak',
          builder: (_, __) => const TenderReviewScreen(),
        ),
        GoRoute(
          path: '/tawaran/berjaya',
          builder: (_, __) => const TenderSuccessScreen(),
        ),
        GoRoute(
          path: '/tawaran/rekod',
          builder: (_, __) => const TenderDeliveryRecordScreen(),
        ),

        // ---- Invoice flow ----
        GoRoute(
          path: '/invois',
          builder: (_, __) => const InvoiceListScreen(),
        ),
        GoRoute(
          path: '/invois/baru',
          builder: (_, state) {
            final extra = state.extra;
            return InvoiceCreateScreen(
              draft: extra is Invoice && extra.status == 'Draf' ? extra : null,
            );
          },
        ),
        GoRoute(
          path: '/invois/berjaya',
          builder: (_, __) => const InvoiceSuccessScreen(),
        ),
        GoRoute(
          path: '/invois/:id/status',
          builder: (_, state) =>
              InvoiceStatusScreen(invoiceId: state.pathParameters['id']!),
        ),
      ],
      errorBuilder: (_, state) => Scaffold(
        body: Center(child: Text('Halaman tidak dijumpai: ${state.uri}')),
      ),
    );
  }
}