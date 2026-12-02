import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_session.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_nav.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';

class AdminProfileScreen extends StatefulWidget {
  final AuthSession? authSession;

  const AdminProfileScreen({super.key, this.authSession});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  bool _loggingOut = false;

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    try {
      await (widget.authSession ?? AuthSession.instance).logout();
      if (mounted) context.go('/login');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
      setState(() => _loggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.authSession ?? AuthSession.instance;
    return Scaffold(
      appBar: const BrandAppBar(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 4),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const Text(
            'Profil pentadbir',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  DetailRow(
                    label: 'Nama akaun',
                    value: session.credentials?.companyName ?? 'Pentadbir UiTM',
                  ),
                  const Divider(),
                  DetailRow(
                    label: 'Nama pengguna',
                    value: session.credentials?.username ?? '-',
                  ),
                  const Divider(),
                  const DetailRow(label: 'Peranan', value: 'Pentadbir'),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          ElevatedButton(
            onPressed: _loggingOut ? null : _logout,
            child: Text(_loggingOut ? 'Sedang log keluar...' : 'Log keluar'),
          ),
        ],
      ),
    );
  }
}
