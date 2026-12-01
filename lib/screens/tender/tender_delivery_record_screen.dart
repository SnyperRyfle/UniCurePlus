import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/dummy_data.dart';
import '../../models/app_models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand_app_bar.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';

/// V18 - Rekod penghantaran tawaran (Tender delivery record)
class TenderDeliveryRecordScreen extends StatelessWidget {
  const TenderDeliveryRecordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    final tender = extra is Tender ? extra : DummyData.tenders.first;
    final isSubmitted =
        tender.status == 'Dihantar' || tender.status == 'Berjaya';
    final isAwarded = tender.status == 'Berjaya';

    return Scaffold(
      appBar: BrandAppBar(showBack: true,
      onBack: () => context.go('/tawaran-saya'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
      children: [  
        Row(
        children: [
          const Expanded(
          child: Text(
            'Rekod penghantaran',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
           StatusPill(label: tender.status),
          ],
        ),
          const SizedBox(height: AppSpacing.xs),
Text(
            tender.invitationId ?? tender.id,
            style: const TextStyle(color: AppColors.grey500, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  // CHANGED (was: hardcoded 'Bekalan kertas A4' / 'TWR-CONTOH-011' / 'RM2,308.00'): use live tender fields
                  DetailRow(label: 'Nama tawaran', value: tender.title),
                  const Divider(),
                  DetailRow(label: 'No. tawaran', value: tender.id),
                  const Divider(),
                  DetailRow(
                    label: 'Jumlah tawaran',
                    value: 'RM${tender.amount.toStringAsFixed(2)}',
                    emphasize: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Status penghantaran'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              // CHANGED (was: hardcoded dates & done flags): drive timeline from tender.status & submittedDate
              child: StatusTimeline(
                steps: [
                  TimelineStep(
                    title: 'Tawaran disediakan',
                    subtitle: tender.submittedDate,
                    done: true,
                  ),
                  TimelineStep(
                    title: 'Tawaran dihantar',
                    subtitle:
                        isSubmitted ? tender.submittedDate : 'Belum dihantar',
                    done: isSubmitted,
                  ),
                  TimelineStep(
                    title: 'Penilaian',
                    subtitle: isAwarded
                        ? 'Selesai'
                        : isSubmitted
                            ? 'Dalam proses'
                            : 'Menunggu penghantaran',
                    done: isAwarded,
                  ),
                  TimelineStep(
                    title: 'Keputusan',
                    subtitle: isAwarded ? 'Berjaya' : 'Menunggu',
                    done: isAwarded,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SecondaryButton(
            label: 'Kembali ke tawaran',
            onPressed: () => context.go('/tawaran-saya'),
          ),
        ],
      ),
    );
  }
}
