import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/app_models.dart';
import '../models/dashboard_summary.dart';
import '../services/dashboard_api.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/brand_app_bar.dart';
import '../widgets/common_widgets.dart';

/// V01 - Utama (Home / Dashboard)
class HomeScreen extends StatefulWidget {
  final DashboardApi? dashboardApi;

  const HomeScreen({super.key, this.dashboardApi});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final DashboardApi _dashboardApi;
  late Future<DashboardSummary> _dashboardFuture;

  @override
  void initState() {
    super.initState();
    _dashboardApi = widget.dashboardApi ?? DashboardApi();
    _dashboardFuture = _dashboardApi.fetchDashboardSummary();
  }

  void _retry() {
    setState(() {
      _dashboardFuture = _dashboardApi.fetchDashboardSummary();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
      body: FutureBuilder<DashboardSummary>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          Widget content;

          if (snapshot.connectionState == ConnectionState.waiting) {
            content = const Center(
              key: ValueKey('loading'),
              child: CircularProgressIndicator(),
            );
          } else if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is DashboardApiException
                ? error.message
                : 'Dashboard tidak dapat dimuat daripada server.';
            content = Center(
              key: const ValueKey('error'),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(message, textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: _retry,
                      child: const Text('Cuba lagi'),
                    ),
                  ],
                ),
              ),
            );
          } else if (snapshot.data == null) {
            content = const Center(
              key: ValueKey('empty'),
              child: Text('Dashboard tidak tersedia.'),
            );
          } else {
            content = KeyedSubtree(
              key: const ValueKey('loaded'),
              child: _buildDashboard(context, snapshot.data!),
            );
          }

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOut,
            child: content,
          );
        },
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, DashboardSummary summary) {
    final unreadCount = summary.unreadNotifications;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        FadeSlideIn(
          index: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Selamat datang',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                summary.companyName,
                style: const TextStyle(color: AppColors.grey500, fontSize: 13),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'SSM: ${summary.ssmNo}',
                style: const TextStyle(color: AppColors.grey500, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = AppSpacing.md;
            final isWide = constraints.maxWidth >= 720;
            final cardWidth = isWide
                ? (constraints.maxWidth - spacing * 2) / 3
                : (constraints.maxWidth - spacing) / 2;
            final cards = [
              SizedBox(
                width: cardWidth,
                child: FadeSlideIn(
                  index: 1,
                  child: _StatCard(
                    icon: Icons.campaign_outlined,
                    value: '${summary.activeInvitations}',
                    label: 'Pelawaan terbuka',
                    onTap: () => context.go('/pelawaan'),
                  ),
                ),
              ),
              SizedBox(
                width: cardWidth,
                child: FadeSlideIn(
                  index: 2,
                  child: _StatCard(
                    icon: Icons.description_outlined,
                    value: '${summary.submittedTenders}',
                    label: 'Tawaran aktif',
                    onTap: () => context.go('/tawaran-saya'),
                  ),
                ),
              ),
              SizedBox(
                width: cardWidth,
                child: FadeSlideIn(
                  index: 3,
                  child: _StatCard(
                    icon: Icons.shopping_bag_outlined,
                    value: '${summary.newOrders}',
                    label: 'Pesanan baharu',
                    onTap: () => context.go('/pesanan'),
                  ),
                ),
              ),
              SizedBox(
                width: cardWidth,
                child: FadeSlideIn(
                  index: 4,
                  child: _StatCard(
                    icon: Icons.receipt_long_outlined,
                    value: '${summary.unpaidInvoices}',
                    label: 'Invois belum dibayar',
                    onTap: () => context.go('/invois'),
                  ),
                ),
              ),
              SizedBox(
                width: isWide ? cardWidth : constraints.maxWidth,
                child: FadeSlideIn(
                  index: 5,
                  child: _InboxCard(
                    unreadCount: unreadCount,
                    onTap: () async {
                      await context.push('/notifikasi');
                      if (mounted) {
                        _retry();
                      }
                    },
                  ),
                ),
              ),
            ];

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: cards,
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        FadeSlideIn(
          index: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('Tarikh tutup terdekat'),
              if (summary.nearestInvitation != null)
                Card(
                  child: ListTile(
                    title: Text(
                      summary.nearestInvitation!.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(summary.nearestInvitation!.closingDate),
                    trailing:
                    StatusPill(label: summary.nearestInvitation!.status),
                    onTap: () => context
                        .go('/pelawaan/${summary.nearestInvitation!.id}'),
                  ),
                )
              else
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: Text(
                        'Tiada pelawaan terbuka',
                        style: TextStyle(color: AppColors.grey500),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FadeSlideIn(
          index: 7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(child: SectionLabel('Aktiviti terkini')),
                  TextButton(
                    onPressed: () => context.go('/pesanan'),
                    child: const Text('Lihat semua'),
                  ),
                ],
              ),
              Card(
                child: summary.recentActivities.isEmpty
                    ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Center(
                    child: Text(
                      'Tiada aktiviti terkini',
                      style: TextStyle(color: AppColors.grey500),
                    ),
                  ),
                )
                    : Column(
                  children: [
                    for (var index = 0;
                    index < summary.recentActivities.length;
                    index++) ...[
                      if (index > 0) const Divider(height: 1),
                      _RecentActivityTile(
                        activity: summary.recentActivities[index],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentActivityTile extends StatelessWidget {
  final RecentActivityItem activity;

  const _RecentActivityTile({required this.activity});

  String get _displayDate {
    final date = DateTime.tryParse(activity.createdAt);
    if (date == null) return activity.createdAt;
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _open(BuildContext context) {
    if (activity.type == 'tender') {
      context.go(
        '/tawaran/rekod',
        extra: Tender(
          id: activity.id,
          title: activity.title,
          invitationId: activity.invitationId,
          submittedDate: _displayDate,
          amount: activity.amount,
          status: activity.status,
        ),
      );
      return;
    }

    context.go('/pesanan/${activity.id}');
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        activity.title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text('${activity.reference} · $_displayDate'),
      trailing: StatusPill(label: activity.status),
      onTap: () => _open(context),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color:
                  isDark ? const Color(0xFF342B40) : AppColors.purple100,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: isDark ? AppColors.brandGold : AppColors.brandPurple,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                value,
                style:
                const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                style: const TextStyle(color: AppColors.grey500, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InboxCard extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onTap;

  const _InboxCard({required this.unreadCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeText = unreadCount > 99 ? '99+' : '$unreadCount';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF342B40)
                          : AppColors.purple100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.notifications_outlined,
                        color: isDark
                            ? AppColors.brandGold
                            : AppColors.brandPurple,
                        size: 28,
                      ),
                    ),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      top: -6,
                      right: -9,
                      child: Container(
                        constraints:
                        const BoxConstraints(minWidth: 20, minHeight: 20),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xFFD32F2F),
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Peti masuk',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                unreadCount == 0 ? 'Tiada notifikasi baharu' : 'Belum dibaca',
                style: const TextStyle(color: AppColors.grey500, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}