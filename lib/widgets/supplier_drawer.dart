import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import '../services/auth_session.dart';

class SupplierDrawer extends StatelessWidget {
  final String currentRoute;
  final String? companyName;
  final VoidCallback? onLogout;

  const SupplierDrawer({
    super.key,
    required this.currentRoute,
    this.companyName,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? AppColors.brandGold : AppColors.brandPurple;

    Widget navItem({
      required String route,
      required IconData icon,
      required IconData activeIcon,
      required String label,
    }) {
      final selected = currentRoute == route;
      return ListTile(
        leading: Icon(
          selected ? activeIcon : icon,
          color: selected ? activeColor : null,
        ),
        title: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? activeColor : null,
          ),
        ),
        selected: selected,
        selectedTileColor:
        AppColors.purple100.withValues(alpha: isDark ? 0.15 : 0.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        onTap: () {
          Navigator.of(context).pop();
          if (!selected) context.go(route);
        },
      );
    }

    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
            color: AppColors.brandPurple,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.business_outlined,
                    color: AppColors.brandPurple,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  companyName?.trim().isNotEmpty == true
                      ? companyName!
                      : 'Pembekal UiTM',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Text(
                  'UniCurePlus',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                navItem(
                  route: '/home',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home,
                  label: 'Utama',
                ),
                navItem(
                  route: '/pelawaan',
                  icon: Icons.mail_outline,
                  activeIcon: Icons.mail,
                  label: 'Pelawaan',
                ),
                navItem(
                  route: '/tawaran-saya',
                  icon: Icons.description_outlined,
                  activeIcon: Icons.description,
                  label: 'Tawaran',
                ),
                navItem(
                  route: '/pesanan',
                  icon: Icons.local_shipping_outlined,
                  activeIcon: Icons.local_shipping,
                  label: 'Pesanan',
                ),
                navItem(
                  route: '/profil',
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: 'Profil',
                ),
              ],
            ),
          ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: ListTile(
                leading: const Icon(Icons.logout, color: AppColors.danger),
                title: const Text(
                  'Log keluar',
                  style: TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () async {
                  Navigator.of(context).pop();
                  if (onLogout != null) {
                    onLogout!();
                  } else {
                    await AuthSession.instance.logout();
                    if (context.mounted) context.go('/login');
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}