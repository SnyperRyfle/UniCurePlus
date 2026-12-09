import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_api.dart';
import '../services/auth_session.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/primary_button.dart';

/// V16 - Log masuk (Login)
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  bool _obscure = true;
  bool _isSubmitting = false;
  bool _submitted = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _submitted = true;
      _errorMessage = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await AuthSession.instance.login(
        username: _userCtrl.text,
        password: _passCtrl.text,
      );
      if (mounted) context.go('/home');
    } on AuthApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showInfoDialog({
    required IconData icon,
    required String title,
    required String message,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.purple100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.brandPurple, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(height: 1.45),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.brandPurple,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.brandGold,
                                width: 1.2,
                              ),
                            ),
                            child: const Icon(
                              Icons.inventory_2_outlined,
                              color: AppColors.brandGold,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          const Text(
                            'UniCurePlus',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Form(
                            key: _formKey,
                            autovalidateMode: _submitted
                                ? AutovalidateMode.onUserInteraction
                                : AutovalidateMode.disabled,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Log masuk',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                const Text(
                                  'Akaun pembekal & pentadbir UiTM eProcurement',
                                  style: TextStyle(
                                    color: AppColors.grey500,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                LabeledField(
                                  label: 'Pengguna',
                                  child: TextFormField(
                                    controller: _userCtrl,
                                    textInputAction: TextInputAction.next,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return 'Sila masukkan nama pengguna.';
                                      }
                                      return null;
                                    },
                                    decoration: const InputDecoration(
                                      hintText: 'Contoh: Mr. Krabs',
                                      prefixIcon:
                                      Icon(Icons.person_outline, size: 20),
                                    ),
                                  ),
                                ),
                                LabeledField(
                                  label: 'Masukkan kata laluan anda',
                                  child: TextFormField(
                                    controller: _passCtrl,
                                    obscureText: _obscure,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) =>
                                    _isSubmitting ? null : _login(),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Sila masukkan kata laluan.';
                                      }
                                      return null;
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'Kata laluan',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                        size: 20,
                                      ),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscure
                                              ? Icons.visibility_off
                                              : Icons.visibility,
                                          size: 20,
                                        ),
                                        onPressed: () => setState(
                                                () => _obscure = !_obscure),
                                      ),
                                    ),
                                  ),
                                ),
                                if (_errorMessage != null) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    _errorMessage!,
                                    style: const TextStyle(
                                      color: AppColors.danger,
                                      fontSize: 13,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.md),
                                PrimaryButton(
                                  label: _isSubmitting
                                      ? 'Sedang log masuk...'
                                      : 'Log masuk',
                                  onPressed: _isSubmitting ? null : _login,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                TextButton(
                                  onPressed: () => _showInfoDialog(
                                    icon: Icons.lock_reset_outlined,
                                    title: 'Lupa kata laluan',
                                    message:
                                    'Sila hubungi pentadbir sistem UiTM eProcurement untuk menetapkan semula kata laluan akaun anda.',
                                  ),
                                  child: const Text('Lupa kata laluan?'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextButton.icon(
                        onPressed: () => _showInfoDialog(
                          icon: Icons.business_outlined,
                          title: 'Daftar pembekal baharu',
                          message:
                          'Pendaftaran syarikat pembekal baharu diuruskan oleh Pentadbir UiTM. Sila hubungi Pejabat Bendahari (Bahagian Perolehan) untuk pengaktifan akaun.',
                        ),
                        icon: const Icon(Icons.app_registration, size: 18),
                        label: const Text('Daftar pembekal baharu'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}