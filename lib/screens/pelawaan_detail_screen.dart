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
        return 'Tender submitted!';
      case 'viewed':
        return 'Viewed';
      case 'declined':
        return 'Tender declined.';
      default:
        return 'Invited';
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
                      'Invitation details could not be loaded from the server.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: _retry,
                      child: const Text('Try again'),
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
                    const Text('Invitation not found.'),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: () => context.go('/pelawaan'),
                      child: const Text('Back to invitations'),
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
                      DetailRow(label: 'Agency', value: inv.agency),
                      const Divider(),
                      DetailRow(label: 'Closing date', value: inv.closingDate),
                      const Divider(),
                      DetailRow(label: 'Location', value: inv.location),
                      const Divider(),
                      // CHANGED: replaced hardcoded `'50 rim'` with supplier's live invitation status
                      DetailRow(
                        label: 'Participation status',
                        value: _eligibilityLabel(inv.eligibilityStatus),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionLabel('Supply details'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  // CHANGED: dynamic description using inv.title, inv.agency, and inv.location instead of hardcoded A4 paper text
                  child: Text(
                    'Supply of ${inv.title} for ${inv.agency} (${inv.location}). '
                    'The supplier must prepare a tender according to the '
                    'technical specifications and stated price.',
                    style:
                        const TextStyle(color: AppColors.grey700, height: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionLabel('Reference documents'),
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
                      title: Text('Tender terms.pdf'),
                      trailing: Icon(Icons.download_outlined, size: 20),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (inv.status != InvitationStatus.tutup)
                PrimaryButton(
                  label: 'Prepare tender',
                  onPressed: () =>
                      context.go('/tawaran/baru/spesifikasi?inv=${inv.id}'),
                ),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                label: 'Back to invitations',
                onPressed: () => context.go('/pelawaan'),
              ),
            ],
          );
        },
      ),
    );
  }
}
