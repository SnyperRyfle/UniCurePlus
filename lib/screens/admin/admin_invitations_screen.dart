import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/app_models.dart';
import '../../models/procurement_structures.dart';
import '../../services/company_profile_api.dart';
import '../../services/invitations_api.dart';
import '../../widgets/admin_drawer.dart';

class AdminInvitationsScreen extends StatefulWidget {
  const AdminInvitationsScreen({
    super.key,
    this.invitationsApi,
    this.companyProfileApi,
  });

  final InvitationsApi? invitationsApi;
  final CompanyProfileApi? companyProfileApi;

  @override
  State<AdminInvitationsScreen> createState() => _AdminInvitationsScreenState();
}

class _AdminInvitationsScreenState extends State<AdminInvitationsScreen> {
  // Fixed-size array of 4 status filter labels.
  static final List<String> _statusFilters = List<String>.filled(
    4,
    'Semua',
    growable: false,
  )
    ..[1] = 'Baru'
    ..[2] = 'Aktif'
    ..[3] = 'Tutup';

  late final InvitationsApi _invitationsApi;
  late final CompanyProfileApi _companyProfileApi;
  final TextEditingController _searchController = TextEditingController();

  // Singly-linked list holding all loaded invitations.
  final InvitationLinkedList _invitationsList = InvitationLinkedList();

  // BST indexing invitations alphabetically by title for fast search.
  SupplierSearchTree<Invitation> _invitationTree =
      SupplierSearchTree<Invitation>();

  // FIFO queue of open invitations waiting to close (nearest closing first).
  final ProcurementQueue<Invitation> _openQueue =
      ProcurementQueue<Invitation>();

  final Set<String> _closingIds = <String>{};

  bool _loading = true;
  String? _loadError;
  int _selectedFilterIndex = 0;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _invitationsApi = widget.invitationsApi ?? InvitationsApi();
    _companyProfileApi = widget.companyProfileApi ?? CompanyProfileApi();
    _loadInvitations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _rebuildIndexes() {
    final tree = SupplierSearchTree<Invitation>();
    while (!_openQueue.isEmpty) {
      _openQueue.dequeue();
    }
    for (final inv in _invitationsList) {
      tree.insert(inv.title, inv);
      if (inv.status != InvitationStatus.tutup) {
        _openQueue.enqueue(inv);
      }
    }
    _invitationTree = tree;
  }

  Future<void> _loadInvitations({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final fetched = await _invitationsApi.fetchAdminInvitations();
      if (!mounted) return;
      setState(() {
        _invitationsList.clear();
        for (final inv in fetched) {
          _invitationsList.append(inv);
        }
        _rebuildIndexes();
        _loading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = '$error';
      });
    }
  }

  InvitationStatus? get _activeStatusFilter {
    switch (_selectedFilterIndex) {
      case 1:
        return InvitationStatus.baru;
      case 2:
        return InvitationStatus.aktif;
      case 3:
        return InvitationStatus.tutup;
      default:
        return null;
    }
  }

  Future<void> _handleCloseInvitation(Invitation invitation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tutup Pelawaan?'),
        content: Text(
          'Pelawaan "${invitation.title}" (${invitation.id}) akan ditutup dan pembekal tidak lagi boleh menghantar tawaran baharu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Tutup Pelawaan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _closingIds.add(invitation.id));
    try {
      final updated = await _invitationsApi.closeInvitation(invitation.id);
      ActionHistoryStack.instance.push(
        AdminActionRecord(
          title: 'Pelawaan ditutup',
          subtitle: '${updated.id} · ${updated.title}',
          timestamp: DateTime.now(),
        ),
      );
      if (!mounted) return;
      setState(() {
        _invitationsList.replaceById(updated);
        _rebuildIndexes();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pelawaan ${updated.id} telah ditutup.')),
      );
      await _loadInvitations(showSpinner: false);
    } on InvitationsApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _closingIds.remove(invitation.id));
      }
    }
  }

  Future<void> _openCreateModal() async {
    final created = await showModalBottomSheet<Invitation>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CreateInvitationSheet(
        invitationsApi: _invitationsApi,
        companyProfileApi: _companyProfileApi,
      ),
    );

    if (created != null && mounted) {
      ActionHistoryStack.instance.push(
        AdminActionRecord(
          title: 'Pelawaan diterbitkan',
          subtitle: '${created.id} · ${created.invitedCount} pembekal dijemput',
          timestamp: DateTime.now(),
        ),
      );
      setState(() {
        _invitationsList.prepend(created);
        _rebuildIndexes();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pelawaan ${created.id} berjaya diterbitkan kepada ${created.invitedCount} pembekal.',
          ),
        ),
      );
      await _loadInvitations(showSpinner: false);
    }
  }

  Color _statusBg(InvitationStatus status, ColorScheme scheme) {
    switch (status) {
      case InvitationStatus.baru:
        return scheme.primaryContainer;
      case InvitationStatus.aktif:
        return Colors.green.shade100;
      case InvitationStatus.tutup:
        return scheme.surfaceContainerHighest;
    }
  }

  Color _statusFg(InvitationStatus status, ColorScheme scheme) {
    switch (status) {
      case InvitationStatus.baru:
        return scheme.onPrimaryContainer;
      case InvitationStatus.aktif:
        return Colors.green.shade900;
      case InvitationStatus.tutup:
        return scheme.onSurfaceVariant;
    }
  }

  Widget _buildHistoryBanner(ColorScheme scheme) {
    final latest = ActionHistoryStack.instance.peek;
    if (latest == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.history, size: 18, color: scheme.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tindakan terkini (LIFO): ${latest.title}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSecondaryContainer,
                      ),
                ),
                Text(
                  latest.subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                ActionHistoryStack.instance.pop();
              });
            },
            child: const Text('Padam'),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueBanner(ColorScheme scheme) {
    final nextClosing = _openQueue.peek;
    if (nextClosing == null) return const SizedBox.shrink();
    final isClosing = _closingIds.contains(nextClosing.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule_send_outlined, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Giliran Tutup Seterusnya (FIFO)',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_openQueue.length} pelawaan aktif · ${nextClosing.id} (${nextClosing.closingDate})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: isClosing
                ? null
                : () => _handleCloseInvitation(nextClosing),
            child: const Text('Tutup Segera'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final Int32List counts = _invitationsList.countByStatus();

    // Use BST in-order search when searching across all statuses,
    // or linked-list traversal when filtering by status chip.
    final List<Invitation> visibleInvitations =
        (_selectedFilterIndex == 0 && _searchQuery.trim().isNotEmpty)
            ? _invitationTree.inOrder(query: _searchQuery)
            : _invitationsList.filter(
                statusFilter: _activeStatusFilter,
                query: _searchQuery,
              );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali ke Dashboard',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/home'),
        ),
        title: const Text('Urus Pelawaan'),
        actions: [
          IconButton(
            tooltip: 'Muat semula',
            onPressed: _loadInvitations,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      drawer: const AdminDrawer(currentRoute: '/admin/pelawaan'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateModal,
        icon: const Icon(Icons.add),
        label: const Text('Pelawaan Baharu'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48,
                          color: scheme.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Gagal memuatkan senarai pelawaan.',
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _loadError!,
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _loadInvitations,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Cuba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _loadInvitations(showSpinner: false),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    children: [
                      _buildHistoryBanner(scheme),
                      _buildQueueBanner(scheme),
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Cari tajuk pelawaan, agensi atau ID...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Kosongkan carian',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  icon: const Icon(Icons.clear),
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          isDense: true,
                        ),
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List<Widget>.generate(
                            _statusFilters.length,
                            (index) {
                              final selected = _selectedFilterIndex == index;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(
                                    '${_statusFilters[index]} (${counts[index]})',
                                  ),
                                  selected: selected,
                                  onSelected: (_) {
                                    setState(
                                      () => _selectedFilterIndex = index,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (visibleInvitations.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.campaign_outlined,
                                size: 56,
                                color: scheme.outline,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _invitationsList.isEmpty
                                    ? 'Tiada pelawaan diterbitkan lagi.'
                                    : 'Tiada pelawaan sepadan dengan penapis.',
                                style: Theme.of(context).textTheme.titleMedium,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Tekan "Pelawaan Baharu" untuk menjemput pembekal berdaftar.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      else
                        ...visibleInvitations.map((inv) {
                          final isClosed = inv.status == InvitationStatus.tutup;
                          final isClosing = _closingIds.contains(inv.id);
                          final progress = inv.invitedCount > 0
                              ? (inv.submittedCount / inv.invitedCount)
                                  .clamp(0.0, 1.0)
                              : 0.0;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(color: scheme.outlineVariant),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            inv.id,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelMedium
                                                ?.copyWith(
                                                  color: scheme.primary,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                _statusBg(inv.status, scheme),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            inv.statusLabel,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color: _statusFg(
                                                    inv.status,
                                                    scheme,
                                                  ),
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      inv.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.account_balance_outlined,
                                          size: 16,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            inv.agency,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on_outlined,
                                          size: 16,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            '${inv.location} · Tutup: ${inv.closingDate}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Tawaran diterima',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelMedium,
                                        ),
                                        Text(
                                          '${inv.submittedCount} / ${inv.invitedCount} pembekal',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 6,
                                      ),
                                    ),
                                    if (!isClosed) ...[
                                      const SizedBox(height: 12),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: OutlinedButton.icon(
                                          onPressed: isClosing
                                              ? null
                                              : () =>
                                                  _handleCloseInvitation(inv),
                                          icon: isClosing
                                              ? const SizedBox(
                                                  width: 14,
                                                  height: 14,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.lock_outline,
                                                  size: 18,
                                                ),
                                          label: Text(
                                            isClosing
                                                ? 'Menutup...'
                                                : 'Tutup Pelawaan',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}

class _CreateInvitationSheet extends StatefulWidget {
  const _CreateInvitationSheet({
    required this.invitationsApi,
    required this.companyProfileApi,
  });

  final InvitationsApi invitationsApi;
  final CompanyProfileApi companyProfileApi;

  @override
  State<_CreateInvitationSheet> createState() => _CreateInvitationSheetState();
}

class _CreateInvitationSheetState extends State<_CreateInvitationSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _agencyController = TextEditingController(text: 'UiTM Shah Alam');
  final _locationController =
      TextEditingController(text: 'Shah Alam, Selangor');
  final _searchController = TextEditingController();

  DateTime _closingDate = DateTime.now().add(const Duration(days: 7));
  TimeOfDay _closingTime = const TimeOfDay(hour: 17, minute: 0);

  final SupplierSearchTree<CompanyProfile> _vendorTree =
      SupplierSearchTree<CompanyProfile>();
  final Set<int> _selectedCompanyIds = <int>{};

  bool _loadingVendors = true;
  String? _vendorLoadError;
  String _searchQuery = '';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadVendors();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _agencyController.dispose();
    _locationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadVendors() async {
    setState(() {
      _loadingVendors = true;
      _vendorLoadError = null;
    });
    try {
      final companies = await widget.companyProfileApi.fetchAllProfiles();
      for (final company in companies) {
        if (company.id != null) {
          _vendorTree.insert(company.name, company);
        }
      }
      if (!mounted) return;
      setState(() => _loadingVendors = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingVendors = false;
        _vendorLoadError = '$error';
      });
    }
  }

  String _formattedClosingDateForApi() {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${_closingDate.year}-${two(_closingDate.month)}-${two(_closingDate.day)} '
        '${two(_closingTime.hour)}:${two(_closingTime.minute)}:00';
  }

  String _formattedClosingDateDisplay() {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(_closingDate.day)}/${two(_closingDate.month)}/${_closingDate.year} '
        '${two(_closingTime.hour)}:${two(_closingTime.minute)}';
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _closingDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _closingTime,
    );
    if (!mounted) return;

    setState(() {
      _closingDate = pickedDate;
      if (pickedTime != null) {
        _closingTime = pickedTime;
      }
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedCompanyIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sila pilih sekurang-kurangnya satu pembekal.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final created = await widget.invitationsApi.createInvitation(
        title: _titleController.text,
        agency: _agencyController.text,
        location: _locationController.text,
        closingDate: _formattedClosingDateForApi(),
        companyIds: _selectedCompanyIds.toList(growable: false),
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } on InvitationsApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visibleVendors = _vendorTree.inOrder(query: _searchQuery);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Terbitkan Pelawaan Baharu',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Tajuk Pelawaan',
                  hintText: 'cth. Pembekalan Komputer Riba Makmal',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Tajuk pelawaan diperlukan'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _agencyController,
                decoration: const InputDecoration(
                  labelText: 'Agensi / PTJ',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Agensi diperlukan'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Lokasi Penghantaran',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Lokasi diperlukan'
                    : null,
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _submitting ? null : _pickDateTime,
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tarikh & Masa Tutup',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(_formattedClosingDateDisplay()),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Jemput Pembekal (A–Z)',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${_selectedCompanyIds.length} dipilih',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Cari nama syarikat pembekal...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
              const SizedBox(height: 10),
              if (_loadingVendors)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_vendorLoadError != null)
                Text(
                  'Gagal memuatkan pembekal: $_vendorLoadError',
                  style: TextStyle(color: scheme.error),
                )
              else if (visibleVendors.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Tiada pembekal sepadan ditemui.'),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: visibleVendors.map((company) {
                    final companyId = company.id!;
                    final selected = _selectedCompanyIds.contains(companyId);
                    return FilterChip(
                      label: Text('${company.name} (${company.registrationNo})'),
                      selected: selected,
                      onSelected: _submitting
                          ? null
                          : (checked) {
                              setState(() {
                                if (checked) {
                                  _selectedCompanyIds.add(companyId);
                                } else {
                                  _selectedCompanyIds.remove(companyId);
                                }
                              });
                            },
                    );
                  }).toList(growable: false),
                ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: Text(
                  _submitting ? 'Menerbitkan...' : 'Terbitkan Pelawaan',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}