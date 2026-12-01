import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/dummy_data.dart';
import '../../data/tender_draft_store.dart';
import '../../services/invitations_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';
import 'tender_step_scaffold.dart';

/// V04 - Tawaran: Spesifikasi teknikal (step 1 of 4)
class TenderSpecScreen extends StatefulWidget {
  final String? invitationId;
  final InvitationsApi? invitationsApi;
  const TenderSpecScreen({super.key, this.invitationId, this.invitationsApi});

  @override
  State<TenderSpecScreen> createState() => _TenderSpecScreenState();
}

class _TenderSpecScreenState extends State<TenderSpecScreen> {
  final _draft = TenderDraftStore.instance;
  late final InvitationsApi _invitationsApi;
  late String _spec;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _locationCtrl;
  String? _errorMessage;

@override
void initState() {
    super.initState();
    _invitationsApi = widget.invitationsApi ?? InvitationsApi();
    _spec = _draft.specification;
    _qtyCtrl = TextEditingController(text: '${_draft.quantity}');
    _dateCtrl = TextEditingController(text: _draft.closingDate);
    _locationCtrl = TextEditingController(
      text: 'Stor pusat, ${_draft.location}',
    );

    final invId = widget.invitationId;
    if (invId != null && invId.trim().isNotEmpty) {
      _draft.setInvitationIdFallback(invId);
      _loadInvitationDetails(invId.trim());
    }
  }

 // ADDED: look up the matching Invitation from MySQL so closing date & location stay accurate
  Future<void> _loadInvitationDetails(String invId) async {
    try {
      final invitations = await _invitationsApi.fetchInvitations();
      for (final inv in invitations) {
        if (inv.id == invId) {
          _draft.setInvitation(inv);
          if (!mounted) return;
          setState(() {
            _spec = _draft.specification;
            _qtyCtrl.text = '${_draft.quantity}';
            _dateCtrl.text = _draft.closingDate;
            _locationCtrl.text = 'Stor pusat, ${_draft.location}';
          });
          break;
        }
      }
    } catch (_) {
      // Keep fallback values if offline
    }
  }     

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _dateCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  bool _validateAndSave() {
    final qty = int.tryParse(_qtyCtrl.text.trim());
    if (_spec == DummyData.specifications.first) {
      setState(() => _errorMessage = 'Sila pilih spesifikasi teknikal.');
      return false;
    }
    if (qty == null || qty <= 0) {
      setState(() => _errorMessage = 'Masukkan kuantiti yang sah (melebihi 0).');
      return false;
    }

    setState(() => _errorMessage = null);
    _draft.updateSpec(spec: _spec, qty: qty);
    return true;
  }  

@override
  Widget build(BuildContext context) {
    return TenderStepScaffold(
      stepIndex: 0,
      title: 'Spesifikasi teknikal',
      // CHANGED: route back to the active invitation's detail page instead of hardcoded INV-CONTOH-001
      onBack: () => context.go('/pelawaan/${_draft.invitationId}'),
      content: [
        LabeledField(
          label: 'Tarikh tutup tawaran',
          child: TextField(
            // CHANGED: bound to _dateCtrl instead of hardcoded controller
            controller: _dateCtrl,
            readOnly: true,
            decoration: const InputDecoration(
              suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
            ),
          ),
        ),
        LabeledField(
          label: 'Kuantiti (unit / rim)',
          child: TextField(
            // CHANGED: bound to _qtyCtrl so edited quantity persists across steps
            controller: _qtyCtrl,
            keyboardType: TextInputType.number,
          ),
        ),
        LabeledField(
          label: 'Spesifikasi',
          child: DropdownButtonFormField<String>(
            initialValue: _spec,
            items: DummyData.specifications
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (v) => setState(() => _spec = v ?? _spec),
          ),
        ),
        LabeledField(
          label: 'Tempat serahan hasil',
          child: TextField(
            // CHANGED: bound to _locationCtrl instead of hardcoded controller
            controller: _locationCtrl,
            readOnly: true,
          ),
        ),
        // ADDED: inline validation feedback if specification or quantity is invalid
        if (_errorMessage != null)
          Text(
            _errorMessage!,
            style: const TextStyle(color: AppColors.danger, fontSize: 13),
          ),
      ],
      actions: [
        PrimaryButton(
          label: 'Seterusnya: Harga',
          // CHANGED: validate & save to TenderDraftStore before navigating to Step 2
          onPressed: () {
            if (_validateAndSave()) {
              context.go('/tawaran/baru/harga');
            }
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          label: 'Simpan draf',
          // CHANGED: validate & save draft before showing confirmation SnackBar
          onPressed: () {
            if (_validateAndSave()) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Draf disimpan')),
              );
            }
          },
        ),
      ],
    );
  }
}
