import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/tender_draft_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';
import 'tender_step_scaffold.dart';

/// V05 - Tawaran: Harga (step 2 of 4)
class TenderPriceScreen extends StatefulWidget {
  const TenderPriceScreen({super.key});

  @override
  State<TenderPriceScreen> createState() => _TenderPriceScreenState();
}

class _TenderPriceScreenState extends State<TenderPriceScreen> {
  final _draft = TenderDraftStore.instance;
  late final TextEditingController _unitCtrl;
  String? _errorMessage;

  int get _qty => _draft.quantity;
  double get _unit => double.tryParse(_unitCtrl.text) ?? 0.0;
  double get _total => _qty * _unit;

  @override
  void initState() {
    super.initState();
    _unitCtrl = TextEditingController(text: _draft.unitPrice.toStringAsFixed(2),
    );
    _unitCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _unitCtrl.dispose();
    super.dispose();
  }

  String _rm(double v) => 'RM${v.toStringAsFixed(2)}';

  //adding a validate unit price that is more than 0 and a save into TenderDraftStore
  bool _validateAndSave() {
    final parsed = double.tryParse(_unitCtrl.text.trim());
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      setState(
        () => _errorMessage = 'Masukkan harga seunit yang sah melebihi RM0.00.',
      );
      return false;
    }

    setState(() => _errorMessage = null);
    _draft.updatePrice(parsed);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return TenderStepScaffold(
      stepIndex: 1,
      title: 'Tawaran harga',
      onBack: () => context.go('/tawaran/baru/spesifikasi'),
      content: [
        LabeledField(
          label: 'Harga seunit (RM)',
          child: TextField(
            controller: _unitCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ),
        //adding a showline error in case if the price is 0 or an invalid number
        if (_errorMessage != null) ...[
          Text(
            _errorMessage!,
            style: const TextStyle(color: AppColors.danger, fontSize: 13),
          ), 
          const SizedBox(height: AppSpacing.md),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                const SectionLabel('Ringkasan harga'),
                DetailRow(label: 'Kuantiti', value: '$_qty rim'),
                const Divider(),
                DetailRow(label: 'Harga seunit', value: _rm(_unit)),
                const Divider(),
                DetailRow(
                  label: 'Jumlah tawaran',
                  value: _rm(_total),
                  emphasize: true,
                ),
              ],
            ),
          ),
        ),
      ],
      actions: [
        PrimaryButton(
          label: 'Seterusnya: Dokumen',
          onPressed: () {
            if (_validateAndSave()) {
              context.go('/tawaran/baru/dokumen');
            }
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          label: 'Simpan draf',
          onPressed: () {
            if (_validateAndSave()) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Draf disimpan')),
              );
            }
          }
        ),
      ],
    );
  }
}
