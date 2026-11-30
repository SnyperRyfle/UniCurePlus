import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/app_models.dart';
import '../services/invitations_api.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_app_bar.dart';
import '../widgets/common_widgets.dart';
import '../widgets/primary_button.dart';

/// V03 - Butiran pelawaan (Invitation detail)
class PelawaanDetailScreen extends StatefulWidget {
  final String invitationId;
  final InvitationsApi? invitationsApi; 

  const PelawaanDetailScreen({super.key, required this.invitationId, this.invitationsApi});

  @override
  State<PelawaanDetailScreen> createState() => _PelawaanDetailScreenState();
}
  class _PelawaanDetailScreenState extends State<PelawaanDetailScreen> {
    late final InvitationsApi _invitationsApi;
    late Future<Invitation?> _invitationFuture;

  @override
  void initState(){
    super.initState();
    _invitationsApi = widget.invitationsApi ?? InvitationsApi();
    _invitationFuture = _loadInvitation();
  }

  //adding the load supplier with the matching invitation id
  Future<Invitation?> _loadInvitation() async {
    final invitations = await _invitationsApi.fetchInvitations();
    for (final inv in invitations) {
      if (inv.id == widget.invitationId) {
        return inv;
      }
    }
    return null;
  }

  void _retry() {
    setState(() {
      _invitationFuture = _loadInvitation();
    });
  }

  String _eligibilityLabel(String raw){
    // Implementation for determining eligibility level based on raw input
    switch (raw.toLowerCase()) {
      case 'submitted':
        return 'Tawaran dihantar!';
      case 'viewed':
        return 'Telah dilihat';
      case 'declined':
        return 'Tawaran ditolak.';
      default:
        return 'Dijemput';
    }
  }

@override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BrandAppBar(showBack: true, onBack: () => context.go('/pelawaan')),
      body: FutureBuilder<Invitation?>(
        future: _invitationFuture,
        builder: (context, snapshot) {
          // <-- ADDED: loading spinner
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // <-- ADDED: error + retry state
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Butiran pelawaan tidak dapat dimuat daripada server.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: _retry,
                      child: const Text('Cuba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
// <-- ADDED: not found state
          final inv = snapshot.data;
          if (inv == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Pelawaan tidak dijumpai.'),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: () => context.go('/pelawaan'),
                      child: const Text('Kembali ke pelawaan'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(inv.title,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800)),
                  ),
                  StatusPill(label: inv.status.label),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(inv.id,
                  style:
                      const TextStyle(color: AppColors.grey500, fontSize: 12)),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      DetailRow(label: 'Agensi', value: inv.agency),
                      const Divider(),
                      DetailRow(label: 'Tarikh tutup', value: inv.closingDate),
                      const Divider(),
                      DetailRow(label: 'Lokasi', value: inv.location),
                      const Divider(),
                      // CHANGED: replaced hardcoded `'50 rim'` with supplier's live invitation status
                      DetailRow(
                        label: 'Status penyertaan',
                        value: _eligibilityLabel(inv.eligibilityStatus),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionLabel('Butiran bekalan'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  // CHANGED: dynamic description using inv.title, inv.agency, and inv.location instead of hardcoded A4 paper text
                  child: Text(
                    'Pembekalan ${inv.title} untuk ${inv.agency} (${inv.location}). '
                    'Pembekal perlu menyediakan tawaran mengikut '
                    'spesifikasi teknikal dan harga yang ditetapkan.',
                    style:
                        const TextStyle(color: AppColors.grey700, height: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionLabel('Dokumen rujukan'),
              const Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.picture_as_pdf_outlined),
                      title: Text('Spesifikasi teknikal.pdf'),
                      trailing: Icon(Icons.download_outlined, size: 20),
                    ),
                    Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.picture_as_pdf_outlined),
                      title: Text('Syarat tawaran.pdf'),
                      trailing: Icon(Icons.download_outlined, size: 20),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (inv.status != InvitationStatus.tutup)
                PrimaryButton(
                  label: 'Sediakan tawaran',
                  onPressed: () =>
                      context.go('/tawaran/baru/spesifikasi?inv=${inv.id}'),
                ),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                label: 'Kembali ke pelawaan',
                onPressed: () => context.go('/pelawaan'),
              ),
            ],
          );
        },
      ),
    );
  }
}
