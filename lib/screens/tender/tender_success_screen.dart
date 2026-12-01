import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/app_models.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';

/// V17 - Tawaran berjaya dihantar (Tender submitted success)
class TenderSuccessScreen extends StatelessWidget {
  const TenderSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    final tender = extra is Tender ? extra : null;
    final refId = tender?.invitationId ?? tender?.id ?? 'INV-CONTOH-001';
    final dateText = tender?.submittedDate ?? '14 Okt 2026';

    return Scaffold(
      appBar: const BrandAppBar(),
      body: SuccessView(
        title: 'Tawaran dihantar',
        subtitle: '$refId\n$dateText · Tawaran memenuhi penilaian',
        actions: [
          PrimaryButton(
            label: 'Lihat maklumat',
            onPressed: () => context.go('/tawaran/rekod', extra: tender),
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Kembali ke utama',
            onPressed: () => context.go('/home'),
          ),
        ],
      ),
    );
  }
}
