import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/app_models.dart';
import '../services/invitations_api.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_app_bar.dart';
import '../widgets/common_widgets.dart';
import '../widgets/supplier_drawer.dart';

/// V02 - Pelawaan (Invitations list with search + tabs)
class PelawaanListScreen extends StatefulWidget {
  final InvitationsApi? invitationsApi;

  const PelawaanListScreen({super.key, this.invitationsApi});

  @override
  State<PelawaanListScreen> createState() => _PelawaanListScreenState();
}

class _PelawaanListScreenState extends State<PelawaanListScreen> {
  late final InvitationsApi _invitationsApi;
  late Future<List<Invitation>> _invitationsFuture;
  int _tab = 0; // 0 Semua, 1 Baru, 2 Tutup
  String _query = '';

  static const _tabs = ['All', 'New', 'Closed'];

  //fetching details from a MySQL database
  @override
  void initState() {
    super.initState();
    _invitationsApi = widget.invitationsApi ?? InvitationsApi();
    _invitationsFuture = _invitationsApi.fetchInvitations();
  }

  //retry state in case the api fails
  void _retry() {
    setState(() {
      _invitationsFuture = _invitationsApi.fetchInvitations();
    });
  }

List<Invitation> _filter(List<Invitation> items) {
    return items.where((inv) {
      final matchesTab = _tab == 0 ||
          (_tab == 1 && inv.status == InvitationStatus.baru) ||
          (_tab == 2 && inv.status == InvitationStatus.tutup);
      final q = _query.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          inv.title.toLowerCase().contains(q) ||
          inv.agency.toLowerCase().contains(q) ||
          inv.id.toLowerCase().contains(q);
      return matchesTab && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(),
      drawer: const SupplierDrawer(currentRoute: '/pelawaan'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Invitations',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search invitations or agency',
                    prefixIcon: Icon(Icons.search, size: 20),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: List.generate(_tabs.length, (i) {
                    final selected = i == _tab;
                    return Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(_tabs[i]),
                        selected: selected,
                        onSelected: (_) => setState(() => _tab = i),
                        showCheckmark: false,
                        selectedColor: AppColors.brandPurple,
                        labelStyle: TextStyle(
                          color: selected ? AppColors.white : AppColors.grey700,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          Expanded(
              child: FutureBuilder<List<Invitation>>(
              future: _invitationsFuture,
              builder: (context, snapshot) {
                //loading state
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                //error state
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Unable to load invitations from the server.',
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
                // 3. Empty state
                final filtered = _filter(snapshot.data ?? const <Invitation>[]);
                if (filtered.isEmpty) {
                  return const Center(
                    child: Text(
                      'No invitations',
                      style: TextStyle(color: AppColors.grey500),
                    ),
                  );
                }

                // 4. Data ready
                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, i) {
                    final inv = filtered[i];
                    return _InvitationCard(invitation: inv);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}


class _InvitationCard extends StatelessWidget {
  final Invitation invitation;

  const _InvitationCard({required this.invitation});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        onTap: () => context.go('/pelawaan/${invitation.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(invitation.title,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                  StatusPill(label: invitation.status.label),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(invitation.agency,
                  style:
                      const TextStyle(color: AppColors.grey700, fontSize: 13)),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Icon(Icons.schedule,
                      size: 14, color: AppColors.grey500),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(invitation.closingDate,
                        style: const TextStyle(
                            color: AppColors.grey500, fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
