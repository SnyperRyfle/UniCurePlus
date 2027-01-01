import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/app_models.dart';
import '../../models/dashboard_summary.dart';
import '../../services/company_profile_api.dart';
import '../../services/dashboard_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_drawer.dart';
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
          title: 'New supplier registered',
          subtitle: '${registered.name} (${registered.registrationNo})',
          timestamp: DateTime.now(),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Supplier ${registered.name} was registered successfully.',
          ),
        ),
      );
    }
  }

  Future<void> _openManageVendorModal() async {
    final updated = await showModalBottomSheet<CompanyProfile>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ManageVendorSheet(
        companyProfileApi: _companyProfileApi,
      ),
    );

    if (updated != null && mounted) {
      ActionHistoryStack.instance.push(
        AdminActionRecord(
          title: 'Supplier updated',
          subtitle: '${updated.name} (${updated.registrationNo})',
          timestamp: DateTime.now(),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Information for ${updated.name} was updated successfully.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(),
      drawer: const AdminDrawer(currentRoute: '/admin/home'),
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
                  const Text('Unable to load the admin dashboard.'),
                  TextButton(onPressed: _retry, child: const Text('Try again')),
                ],
              ),
            );
          }
          final summary = snapshot.data;
          if (summary == null) {
            return const Center(child: Text('Dashboard unavailable.'));
          }
          return _DashboardContent(
            summary: summary,
            onRegisterVendor: _openRegisterVendorModal,
            onManageVendor: _openManageVendorModal,
          );
        },
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  final DashboardSummary summary;
  final VoidCallback onRegisterVendor;
  final VoidCallback onManageVendor;

  const _DashboardContent({
    required this.summary,
    required this.onRegisterVendor,
    required this.onManageVendor,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const Text(
          'Admin dashboard',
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
              label: 'Active invitations',
              route: '/admin/pelawaan',
            ),
            _KpiCard(
              value: summary.submittedTenders,
              label: 'Submitted tenders',
              route: '/admin/tawaran',
            ),
            _KpiCard(
              value: summary.newOrders,
              label: 'New orders',
              route: '/admin/pesanan',
            ),
            _KpiCard(
              value: summary.unpaidInvoices,
              label: 'Unpaid invoices',
              route: '/admin/invois',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;

            final registerCard = Card(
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
                  'Register new supplier',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Register a new supplier company profile and account',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: onRegisterVendor,
              ),
            );

            final manageCard = Card(
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.purple100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.manage_accounts_outlined,
                    color: AppColors.brandPurple,
                  ),
                ),
                title: const Text(
                  'Manage suppliers',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Update company information and reset password',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: onManageVendor,
              ),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: registerCard),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: manageCard),
                ],
              );
            }

            return Column(
              children: [
                registerCard,
                const SizedBox(height: AppSpacing.md),
                manageCard,
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel('Nearest closing date'),
        Card(
          child: summary.nearestInvitation == null
              ? ListTile(
            title: const Text('No open invitations'),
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
              label: displayStatus(summary.nearestInvitation!.status),
            ),
            onTap: () => context.go('/admin/pelawaan'),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel('Recent activity'),
        Card(
          child: summary.recentActivities.isEmpty
              ? const ListTile(title: Text('No recent activity'))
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
        const SectionLabel('Recent Admin Actions'),
        Card(
          child: AnimatedBuilder(
            animation: ActionHistoryStack.instance,
            builder: (context, _) {
              final actions = ActionHistoryStack.instance.items;
              if (actions.isEmpty) {
                return const ListTile(title: Text('No actions yet'));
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
                      'Register New Supplier',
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
              const SectionLabel('Company Information'),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Company Name',
                  hintText: 'e.g. Cahaya Dinamik Sdn. Bhd.',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Company name is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ssmController,
                decoration: const InputDecoration(
                  labelText: 'SSM Registration No.',
                  hintText: 'e.g. 202401009988 (1543210-K)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'SSM registration number is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Supply / Service Category',
                  hintText: 'e.g. ICT & Computer Hardware',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Category is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Company Email (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone No. (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Company Address (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const SectionLabel('Supplier Log-in Account'),
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Supplier Username',
                  hintText: 'e.g. supplier3',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isEmpty) return 'Username is required';
                  if (trimmed.length < 4) {
                    return 'Username must contain at least 4 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Temporary Password',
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
                  if (v == null || v.isEmpty) return 'Password is required';
                  if (v.length < 6) {
                    return 'Password must contain at least 6 characters';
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
                  _submitting ? 'Registering...' : 'Register Supplier',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManageVendorSheet extends StatefulWidget {
  final CompanyProfileApi companyProfileApi;

  const _ManageVendorSheet({required this.companyProfileApi});

  @override
  State<_ManageVendorSheet> createState() => _ManageVendorSheetState();
}

class _ManageVendorSheetState extends State<_ManageVendorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _categoryController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _newPasswordController = TextEditingController();

  List<CompanyProfile> _vendors = const [];
  CompanyProfile? _selectedVendor;
  bool _loadingVendors = true;
  String? _loadError;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _loadVendors();
  }

  @override
  void dispose() {
    _categoryController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  String _clean(String value) => value == '-' ? '' : value;

  void _selectVendor(CompanyProfile? vendor) {
    setState(() {
      _selectedVendor = vendor;
      _submitError = null;
      _newPasswordController.clear();
      if (vendor != null) {
        _categoryController.text = _clean(vendor.category);
        _emailController.text = _clean(vendor.email);
        _phoneController.text = _clean(vendor.phone);
        _addressController.text = _clean(vendor.address);
      } else {
        _categoryController.clear();
        _emailController.clear();
        _phoneController.clear();
        _addressController.clear();
      }
    });
  }

  Future<void> _loadVendors() async {
    setState(() {
      _loadingVendors = true;
      _loadError = null;
    });
    try {
      final list = await widget.companyProfileApi.fetchAllProfiles();
      if (!mounted) return;
      setState(() {
        _vendors = list.where((v) => v.id != null).toList(growable: false);
        _loadingVendors = false;
      });
      if (_vendors.isNotEmpty) {
        _selectVendor(_vendors.first);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingVendors = false;
        _loadError = 'Failed to load supplier list: $error';
      });
    }
  }

  Future<void> _submit() async {
    final vendor = _selectedVendor;
    if (vendor == null || vendor.id == null) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      final updated = await widget.companyProfileApi.updateVendor(
        companyId: vendor.id!,
        category: _categoryController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        newPassword: _newPasswordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } on CompanyProfileApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitError = error.message);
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
                      'Manage Suppliers',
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
              if (_loadingVendors)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_loadError != null)
                Column(
                  children: [
                    Text(
                      _loadError!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _loadVendors,
                      child: const Text('Try again'),
                    ),
                  ],
                )
              else if (_vendors.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text('No registered suppliers found.'),
                    ),
                  )
                else ...[
                    const SectionLabel('Select Supplier'),
                    DropdownButtonFormField<CompanyProfile>(
                      initialValue: _selectedVendor,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Supplier Company',
                        border: OutlineInputBorder(),
                      ),
                      items: _vendors
                          .map(
                            (v) => DropdownMenuItem<CompanyProfile>(
                          value: v,
                          child: Text(
                            '${v.name} (${v.registrationNo})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                          .toList(growable: false),
                      onChanged: _submitting ? null : _selectVendor,
                    ),
                    const SizedBox(height: 16),
                    const SectionLabel('Update Information'),
                    TextFormField(
                      controller: _categoryController,
                      decoration: const InputDecoration(
                        labelText: 'Supply / Service Category',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Category is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Company Email',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone No.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Company Address',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const SectionLabel('Reset Password (Optional)'),
                    TextFormField(
                      controller: _newPasswordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'New Password',
                        hintText: 'Leave blank if no change is needed',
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
                        if (v != null && v.isNotEmpty && v.length < 6) {
                          return 'Password must contain at least 6 characters';
                        }
                        return null;
                      },
                    ),
                    if (_submitError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _submitError!,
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
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        _submitting ? 'Saving...' : 'Save Changes',
                      ),
                    ),
                  ],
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
      trailing: StatusPill(label: displayStatus(activity.status)),
    );
  }
}

String _formatTime(DateTime timestamp) {
  final hour = timestamp.hour.toString().padLeft(2, '0');
  final minute = timestamp.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}