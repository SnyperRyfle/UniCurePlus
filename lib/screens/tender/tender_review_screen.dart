import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/tender_draft_store.dart';
import '../../services/tenders_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';
import 'tender_step_scaffold.dart';

/// V07 - Tawaran: Semak & hantar (step 4 of 4)
class TenderReviewScreen extends StatefulWidget {
  final TendersApi? tendersApi;

  const TenderReviewScreen({super.key, this.tendersApi});

  @override
  State<TenderReviewScreen> createState() => _TenderReviewScreenState();
}

class _TenderReviewScreenState extends State<TenderReviewScreen> {
  final _draft = TenderDraftStore.instance;
  late final TendersApi _tendersApi;
  bool _agreed = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _tendersApi = widget.tendersApi ?? TendersApi();
  }

  //adding a post tender to post tenders php, reset and naviagate to the tender
  Future<void> _submitTender() async {
    if (!_agreed || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    try{
      final createdTender = await _tendersApi.submitTender(
        invitationId: _draft.invitationId,
        amount: _draft.totalAmount,
        status: 'Dihantar',
      );
      _draft.reset();
      if (!mounted) return;
      context.go('/tawaran/berjaya', extra: createdTender);
    } on TendersApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
      setState(() => _isSubmitting = false);
     }
  }


  @override
  Widget build(BuildContext context) {
    final docs = _draft.documents;

    return TenderStepScaffold(
      stepIndex: 3,
      title: 'Semak & hantar',
      onBack: () => context.go('/tawaran/baru/dokumen'),
      content: [
        const SectionLabel('Maklumat tawaran'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                DetailRow(
                  label: 'Nama pelawaan', 
                  value: _draft.invitationTitle,
                  ),
                const Divider(),
                DetailRow(
                  label: 'No. pelawaan', 
                  value: _draft.invitationId,
                  ),
                const Divider(),
                DetailRow(
                  label: 'Tarikh tutup', 
                  value: _draft.closingDate,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionLabel('Spesifikasi'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                DetailRow(label: 'Item', value: _draft.specification),
                const Divider(),
                DetailRow(label: 'Kuantiti', value: '${_draft.quantity} rim'),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionLabel('Harga tawaran'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                DetailRow(
                  label: 'Harga seunit', 
                  value: 'RM${_draft.unitPrice.toStringAsFixed(2)}'
                  ),
                const Divider(),
                DetailRow(
                  label: 'Jumlah', 
                  value: 'RM${_draft.totalAmount.toStringAsFixed(2)}',
                  emphasize: true,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionLabel('Dokumen'),
        Card(
          child: Column(
            children: docs.isEmpty
                ? const [
                    ListTile(
                      leading: Icon(Icons.description_outlined),
                      title: Text('Tiada dokumen dilampirkan'),
                    ),
                  ]
                : docs
                    .map(
                      (doc) => ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(doc),
                      ),
                    )
                    .toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          value: _agreed,
          onChanged: (v) => setState(() => _agreed = v ?? false),
          title: const Text(
            'Saya mengesahkan maklumat tawaran ini betul. '
            'Tawaran yang dihantar tidak boleh dipinda.',
            style: TextStyle(fontSize: 12, color: AppColors.grey700),
          ),
        ),
      ],
      actions: [
        PrimaryButton(
          label: _isSubmitting ? 'Sedang menghantar...' : 'Hantar tawaran',
          onPressed: _agreed && !_isSubmitting ? _submitTender : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          label: 'Kembali semula',
          onPressed: _isSubmitting
          ? null
          : () => context.go('/tawaran/baru/dokumen'),
        ),
      ],
    );
  }
}

