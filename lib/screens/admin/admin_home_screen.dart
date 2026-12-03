import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/app_models.dart';
import '../../models/dashboard_summary.dart';
import '../../services/dashboard_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_nav.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';

class AdminHomeScreen extends StatefulWidget {
  final DashboardApi? dashboardApi;

  const AdminHomeScreen({super.key, this.dashboardApi});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late final DashboardApi _api;
  late Future<DashboardSummary> _future;

  @override
  void initState() {
    super.initState();
    _api = widget.dashboardApi ?? DashboardApi();
    _future = _api.fetchDashboardSummary();
  }

  void _retry() {
    setState(() {
      _future = _api.fetchDashboardSummary();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 0),
      body: FutureBuilder<DashboardSummary>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Dashboard pentadbir tidak dapat dimuat.'),
                  TextButton(onPressed: _retry, child: const Text('Cuba lagi')),
                ],
              ),
            );
          }
          final summary = snapshot.data;
          if (summary == null) {
            return const Center(child: Text('Dashboard tidak tersedia.'));
          }
          return _DashboardContent(summary: summary);
        },
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  final DashboardSummary summary;

  const _DashboardContent({required this.summary});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const Text(
          'Dashboard pentadbir',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          summary.companyName,
          style: const TextStyle(color: AppColors.grey500, fontSize: 13),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            _KpiCard(
              value: summary.activeInvitations,
              label: 'Pelawaan aktif',
              route: '/admin/pelawaan',
            ),
            _KpiCard(
              value: summary.submittedTenders,
              label: 'Tawaran dihantar',
              route: '/admin/tawaran',
            ),
            _KpiCard(
              value: summary.newOrders,
              label: 'Pesanan baharu',
              route: '/admin/pesanan',
            ),
            _KpiCard(
              value: summary.unpaidInvoices,
              label: 'Invois belum dibayar',
              route: '/admin/invois',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel('Tarikh tutup terdekat'),
        Card(
          child: summary.nearestInvitation == null
              ? ListTile(
                  title: const Text('Tiada pelawaan terbuka'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/admin/pelawaan'),
                )
              : ListTile(
                  title: Text(
                    summary.nearestInvitation!.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(summary.nearestInvitation!.closingDate),
                  trailing: StatusPill(
                    label: summary.nearestInvitation!.status,
                  ),
                  onTap: () => context.go('/admin/pelawaan'),
                ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel('Aktiviti terkini'),
        Card(
          child: summary.recentActivities.isEmpty
              ? const ListTile(title: Text('Tiada aktiviti terkini'))
              : Column(
                  children: [
                    for (var index = 0;
                        index < summary.recentActivities.length;
                        index++) ...[
                      if (index > 0) const Divider(height: 1),
                      _ActivityTile(activity: summary.recentActivities[index]),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel('Tindakan Pentadbir Terkini'),
        Card(
          child: AnimatedBuilder(
            animation: ActionHistoryStack.instance,
            builder: (context, _) {
              final actions = ActionHistoryStack.instance.items;
              if (actions.isEmpty) {
                return const ListTile(title: Text('Belum ada tindakan'));
              }
              return Column(
                children: [
                  for (var index = 0; index < actions.length; index++) ...[
                    if (index > 0) const Divider(height: 1),
                    ListTile(
                      title: Text(
                        actions[index].title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(actions[index].subtitle),
                      trailing: Text(
                        _formatTime(actions[index].timestamp),
                        style: const TextStyle(
                          color: AppColors.grey500,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final int value;
  final String label;
  final String route;

  const _KpiCard({
    required this.value,
    required this.label,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.sizeOf(context).width - AppSpacing.lg * 3) / 2,
      child: Card(
        child: InkWell(
          onTap: () => context.go(route),
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.grey500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final RecentActivityItem activity;

  const _ActivityTile({required this.activity});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(activity.title),
      subtitle: Text('${activity.reference} · ${activity.type}'),
      trailing: StatusPill(label: activity.status),
    );
  }
}

String _formatTime(DateTime timestamp) {
  final hour = timestamp.hour.toString().padLeft(2, '0');
  final minute = timestamp.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
