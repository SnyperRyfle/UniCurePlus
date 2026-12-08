import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/app_models.dart';
import '../../models/dashboard_summary.dart';
import '../../services/company_profile_api.dart';
import '../../services/dashboard_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_nav.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';

class AdminHomeScreen extends StatefulWidget {
  final DashboardApi? dashboardApi;
  final CompanyProfileApi? companyProfileApi;

  const AdminHomeScreen({
    super.key,
    this.dashboardApi,
    this.companyProfileApi,
  });

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late final DashboardApi _api;
  late final CompanyProfileApi _companyProfileApi;
  late Future<DashboardSummary> _future;

  @override
  void initState() {
    super.initState();
    _api = widget.dashboardApi ?? DashboardApi();
    _companyProfileApi = widget.companyProfileApi ?? CompanyProfileApi();
    _future = _api.fetchDashboardSummary();
  }

  void _retry() {
    setState(() {
      _future = _api.fetchDashboardSummary();
    });
  }

  Future<void> _openRegisterVendorModal() async {
    final registered = await showModalBottomSheet<CompanyProfile>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _RegisterVendorSheet(
        companyProfileApi: _companyProfileApi,
      ),
    );

    if (registered != null && mounted) {
      ActionHistoryStack.instance.push(
        AdminActionRecord(
          title: 'Vendor baharu didaftarkan',
          subtitle: '${registered.name} (${registered.registrationNo})',
          timestamp: DateTime.now(),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pembekal ${registered.name} berjaya didaftarkan.',
          ),
        ),
      );
    }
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
          return _DashboardContent(
            summary: summary,
            onRegisterVendor: _openRegisterVendorModal,
          );
        },
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  final DashboardSummary summary;
  final VoidCallback onRegisterVendor;

  const _DashboardContent({
    required this.summary,
    required this.onRegisterVendor,
  });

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
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.purple100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.person_add_alt_1_outlined,
                color: AppColors.brandPurple,
              ),
            ),
            title: const Text(
              'Daftar vendor baru',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Daftarkan profil syarikat & akaun log masuk pembekal baharu',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onRegisterVendor,
          ),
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

class _RegisterVendorSheet extends StatefulWidget {
  final CompanyProfileApi companyProfileApi;

  const _RegisterVendorSheet({required this.companyProfileApi});

  @override
  State<_RegisterVendorSheet> createState() => _RegisterVendorSheetState();
}

class _RegisterVendorSheetState extends State<_RegisterVendorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ssmController = TextEditingController();
  final _categoryController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _ssmController.dispose();
    _categoryController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final created = await widget.companyProfileApi.registerVendor(
        name: _nameController.text,
        registrationNo: _ssmController.text,
        category: _categoryController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        username: _usernameController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } on CompanyProfileApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Daftar Vendor Baru',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed:
                    _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const SectionLabel('Maklumat Syarikat'),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Syarikat',
                  hintText: 'cth. Cahaya Dinamik Sdn. Bhd.',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama syarikat diperlukan'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ssmController,
                decoration: const InputDecoration(
                  labelText: 'No. Pendaftaran SSM',
                  hintText: 'cth. 202401009988 (1543210-K)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'No. pendaftaran SSM diperlukan'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Kategori Bekalan / Perkhidmatan',
                  hintText: 'cth. ICT & Perkakasan Komputer',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Kategori diperlukan'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'E-mel Syarikat (Pilihan)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'No. Telefon (Pilihan)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alamat Syarikat (Pilihan)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const SectionLabel('Akaun Log Masuk Pembekal'),
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Pengguna Pembekal',
                  hintText: 'cth. supplier3',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isEmpty) return 'Nama pengguna diperlukan';
                  if (trimmed.length < 4) {
                    return 'Nama pengguna mestilah sekurang-kurangnya 4 aksara';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Kata Laluan Sementara',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Kata laluan diperlukan';
                  if (v.length < 6) {
                    return 'Kata laluan mestilah sekurang-kurangnya 6 aksara';
                  }
                  return null;
                },
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _submitting ? 'Mendaftarkan...' : 'Daftarkan Pembekal',
                ),
              ),
            ],
          ),
        ),
      ),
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