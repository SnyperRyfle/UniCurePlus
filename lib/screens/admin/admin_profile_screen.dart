import 'package:flutter/material.dart';

import '../../services/auth_session.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/admin_drawer.dart';

class AdminProfileScreen extends StatefulWidget {
  final AuthSession? authSession;

  const AdminProfileScreen({super.key, this.authSession});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final session = widget.authSession ?? AuthSession.instance;
    return Scaffold(
      appBar: const BrandAppBar(),
      drawer: const AdminDrawer(currentRoute: '/admin/profil'),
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
        ],
      ),
    );
  }
}