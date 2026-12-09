import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_session.dart';
import '../theme/app_theme.dart';

/// Animated startup splash transitioning from UiTM eProcurement -> UniCurePlus.
class SplashScreen extends StatefulWidget {
  final AuthSession? authSession;

  const SplashScreen({super.key, this.authSession});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  Timer? _phaseTimer;
  Timer? _navTimer;
  bool _showUniCure = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scaleIn = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _controller.forward();

    // Morph from "UiTM eProcurement" into "UniCurePlus"
    _phaseTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) {
        setState(() => _showUniCure = true);
      }
    });

    // Navigate to login or active dashboard once splash completes
    _navTimer = Timer(const Duration(milliseconds: 2400), _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    final session = widget.authSession ?? AuthSession.instance;
    if (!session.isAuthenticated) {
      context.go('/login');
    } else if (session.isAdmin) {
      context.go('/admin/home');
    } else {
      context.go('/home');
    }
  }

  @override
  void dispose() {
    _phaseTimer?.cancel();
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.brandPurple,
              Color(0xFF1C0D2B),
            ],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeIn,
            child: ScaleTransition(
              scale: _scaleIn,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 450),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.08),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: _showUniCure
                          ? const _BrandStage(
                        key: ValueKey('unicure'),
                        icon: Icons.inventory_2_outlined,
                        title: 'UniCurePlus',
                        subtitle: 'Portal Pembekal & Pentadbir UiTM',
                      )
                          : const _BrandStage(
                        key: ValueKey('eprocurement'),
                        icon: Icons.account_balance_outlined,
                        title: 'UiTM eProcurement',
                        subtitle: 'Bahagian Perolehan · Pejabat Bendahari',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    SizedBox(
                      width: 160,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          minHeight: 3,
                          backgroundColor:
                          AppColors.white.withValues(alpha: 0.16),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.brandGold,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Versi Prototaip 1.0',
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.55),
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandStage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _BrandStage({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.brandGold, width: 1.5),
          ),
          child: Icon(icon, color: AppColors.brandGold, size: 36),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.white.withValues(alpha: 0.78),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}