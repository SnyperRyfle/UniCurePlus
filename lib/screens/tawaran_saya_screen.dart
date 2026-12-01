import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/app_models.dart';
import '../services/tenders_api.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/brand_app_bar.dart';
import '../widgets/common_widgets.dart';

/// V08 - Tawaran saya (My tenders)
class TawaranSayaScreen extends StatefulWidget {
  final TendersApi? tendersApi;

  const TawaranSayaScreen({super.key, this.tendersApi});

  @override
  State<TawaranSayaScreen> createState() => _TawaranSayaScreenState();
}

class _TawaranSayaScreenState extends State<TawaranSayaScreen> {
  late final TendersApi _tendersApi;
  late Future<List<Tender>> _tendersFuture;
  int _tab = 0; // 0 Semua, 1 Aktif

  static const _tabs = ['Semua', 'Aktif'];

//fetch tenders from API
  @override
  void initState() {
    super.initState();
    _tendersApi = widget.tendersApi ?? TendersApi();
    _tendersFuture = _tendersApi.fetchTenders();
  }

//retry handler to refetch tenders
  void _retry(){
  setState(() {
    _tendersFuture = _tendersApi.fetchTenders();
  });
  }

  List<Tender> _filter(List<Tender> items) {
    if (_tab == 1) {
      return items
          .where((t) => t.status == 'Dihantar' || t.status == 'Berjaya')
          .toList();
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {


    return Scaffold(
      appBar: const BrandAppBar(),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tawaran saya',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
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
            // CHANGED: wrapped list in FutureBuilder instead of rendering DummyData directly
            child: FutureBuilder<List<Tender>>(
              future: _tendersFuture,
              builder: (context, snapshot) {
                // ADDED: 1. Loading spinner while waiting for MySQL response
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // ADDED: 2. Error message + Cuba lagi button if API fails
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Tawaran tidak dapat dimuat daripada server.',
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

                // CHANGED: filter live snapshot data instead of DummyData.tenders
                final filtered = _filter(snapshot.data ?? const <Tender>[]);

                // 3. Empty state (kept same UI, driven by live list)
                if (filtered.isEmpty) {
                  return const Center(
                    child: Text(
                      'Tiada tawaran',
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
                  itemBuilder: (_, i) {
                    final t = filtered[i];
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppSpacing.radius),
                        // CHANGED: pass tapped Tender via `extra: t` so rekod screen shows live data
                        onTap: () => context.go('/tawaran/rekod', extra: t),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(t.title,
                                        style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                  StatusPill(label: t.status),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(t.id,
                                  style: const TextStyle(
                                      color: AppColors.grey500,
                                      fontSize: 12)),
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: [
                                  Text('Dihantar: ${t.submittedDate}',
                                      style: const TextStyle(
                                          color: AppColors.grey700,
                                          fontSize: 12)),
                                  const Spacer(),
                                  Text(
                                    'RM${t.amount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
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
