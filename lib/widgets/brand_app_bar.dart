import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// The "UniCurePlus" top brand bar seen on most screens.
class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool showBack;
  final VoidCallback? onBack;
  final VoidCallback? onNotificationsTap;

  const BrandAppBar({
    super.key,
    this.showBack = false,
    this.onBack,
    this.onNotificationsTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) {
    final hasDrawer = Scaffold.maybeOf(context)?.hasDrawer ?? false;

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.brandPurple,
      foregroundColor: Colors.white,
      iconTheme: const IconThemeData(color: Colors.white),
      leading: showBack
          ? IconButton(
        icon: const Icon(Icons.arrow_back, size: 20),
        onPressed: onBack ?? () => Navigator.of(context).maybePop(),
      )
          : hasDrawer
          ? Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'Menu',
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      )
          : null,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 14,
              color: AppColors.brandGold,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Text(
            'UniCurePlus',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      actions: [
        if (onNotificationsTap != null)
          IconButton(
            icon: const Icon(Icons.notifications_outlined, size: 22),
            tooltip: 'Notifikasi',
            onPressed: onNotificationsTap,
          ),
        IconButton(
          icon: Icon(
            ThemeController.instance.isDark
                ? Icons.light_mode
                : Icons.dark_mode,
            size: 20,
          ),
          tooltip: ThemeController.instance.isDark
              ? 'Gunakan mod terang'
              : 'Gunakan mod gelap',
          onPressed: ThemeController.instance.toggleTheme,
        ),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(2),
        child: SizedBox(
          height: 2,
          child: ColoredBox(color: AppColors.brandGold),
        ),
      ),
    );
  }
}