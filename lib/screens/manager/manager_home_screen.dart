import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/legal_sheet.dart';
import '../../widgets/skyore_widgets.dart';

/// Matches `screens/manager-home/ManagerHome.html` & `js/manager.js`.
class ManagerHomeScreen extends StatefulWidget {
  const ManagerHomeScreen({super.key});

  @override
  State<ManagerHomeScreen> createState() => _ManagerHomeScreenState();
}

class _ManagerHomeScreenState extends State<ManagerHomeScreen> {
  int _tabIndex = 0; // 0: Requests, 1: Institutes, 2: Legal
  final _searchController = TextEditingController();
  String _statusFilter = 'All';

  String _legalKind = 'terms';
  final _effectiveDateController = TextEditingController();
  final _legalContentController = TextEditingController();
  String _loadedLegalKey = '';

  @override
  void dispose() {
    _searchController.dispose();
    _effectiveDateController.dispose();
    _legalContentController.dispose();
    super.dispose();
  }

  void _syncLegalControllers(AppState state) {
    final doc =
        _legalKind == 'terms' ? state.legalDocs.terms : state.legalDocs.privacy;
    final key =
        '$_legalKind|${doc.version}|${doc.effectiveDate}|${doc.updatedAt}|${doc.content.length}';
    if (_loadedLegalKey == key) return;
    _loadedLegalKey = key;
    _effectiveDateController.text = doc.effectiveDate.isNotEmpty
        ? doc.effectiveDate
        : formatCalendarDate();
    _legalContentController.text = doc.content.trim().isNotEmpty
        ? doc.content
        : defaultLegalPlainText(_legalKind);
  }

  void _openManagerAccountSheet(AppState state) {
    final founderName = state.session.founderName.isNotEmpty
        ? state.session.founderName
        : 'Platform Manager';
    final founderId = state.session.founderId.isNotEmpty
        ? state.session.founderId
        : 'manager@skyore.app';

    openSkyoreSheet<void>(
      context,
      title: 'Manager Account',
      builder: (sheetCtx) {
        final textTheme = Theme.of(sheetCtx).textTheme;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScheduleCard(
              padding: const EdgeInsets.all(SkyoreSpacing.md),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: SkyoreColors.primary,
                    child: Text(
                      initials(founderName),
                      style: textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: SkyoreSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(founderName, style: textTheme.titleMedium),
                        Text(
                          founderId,
                          style: textTheme.bodySmall?.copyWith(
                            color: SkyoreColors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const StatusBadge(label: 'Active', tone: 'Approved'),
                ],
              ),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text(
              'You can review pending institution sign-ups, assign subscription quotas, block or renew tuition centres, and publish updated legal terms.',
              style: textTheme.bodyMedium?.copyWith(
                color: SkyoreColors.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: SkyoreSpacing.lg),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(sheetCtx);
                await state.signOut();
              },
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Sign out'),
            ),
          ],
        );
      },
    );
  }

  void _openApprovePlanSheet(AppState state, Institution inst) {
    var selectedPreset = kSubscriptionPlans.first;
    final stuCtrl =
        TextEditingController(text: '${selectedPreset.studentLimit}');
    final staffCtrl =
        TextEditingController(text: '${selectedPreset.staffLimit}');
    final storageCtrl =
        TextEditingController(text: '${selectedPreset.storageMb}');
    final bufferCtrl = TextEditingController(text: '0');
    final daysCtrl =
        TextEditingController(text: '${selectedPreset.defaultDays}');

    openSkyoreSheet<void>(
      context,
      title: 'Approve & Assign Plan',
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final textTheme = Theme.of(ctx).textTheme;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  inst.name,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '${inst.adminName} • ${inst.adminEmail}',
                  style: textTheme.bodySmall?.copyWith(
                    color: SkyoreColors.onSurfaceMuted,
                  ),
                ),
                const SizedBox(height: SkyoreSpacing.md),
                Text('Subscription Tier', style: textTheme.labelLarge),
                const SizedBox(height: SkyoreSpacing.xs),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kSubscriptionPlans.map((p) {
                    final active = p.id == selectedPreset.id;
                    return ChoiceChip(
                      label: Text('${p.code} ${p.name} (${p.priceLabel})'),
                      selected: active,
                      selectedColor: SkyoreColors.primary,
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : SkyoreColors.onSurface,
                        fontWeight:
                            active ? FontWeight.w600 : FontWeight.w500,
                      ),
                      onSelected: (_) {
                        setSheetState(() {
                          selectedPreset = p;
                          stuCtrl.text = '${p.studentLimit}';
                          staffCtrl.text = '${p.staffLimit}';
                          storageCtrl.text = '${p.storageMb}';
                          daysCtrl.text = '${p.defaultDays}';
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: SkyoreSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stuCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Students limit',
                        ),
                      ),
                    ),
                    const SizedBox(width: SkyoreSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: staffCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Staff limit',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SkyoreSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: storageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Storage (MB)',
                        ),
                      ),
                    ),
                    const SizedBox(width: SkyoreSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: bufferCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Grace buffer (%)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SkyoreSpacing.sm),
                TextField(
                  controller: daysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Duration (days, 0 = lifetime)',
                  ),
                ),
                const SizedBox(height: SkyoreSpacing.lg),
                ElevatedButton(
                  onPressed: () async {
                    final stuLimit =
                        int.tryParse(stuCtrl.text.trim()) ?? selectedPreset.studentLimit;
                    final stfLimit =
                        int.tryParse(staffCtrl.text.trim()) ?? selectedPreset.staffLimit;
                    final mbLimit =
                        int.tryParse(storageCtrl.text.trim()) ?? selectedPreset.storageMb;
                    final bufferPct =
                        (int.tryParse(bufferCtrl.text.trim()) ?? 0).clamp(0, 100);
                    final days =
                        (int.tryParse(daysCtrl.text.trim()) ?? selectedPreset.defaultDays)
                            .clamp(0, 36500);

                    await state.approveInstitutionWithPlan(
                      inst: inst,
                      preset: selectedPreset,
                      bufferPct: bufferPct,
                      durationDays: days,
                      customStudentLimit: stuLimit.clamp(1, 999999),
                      customStaffLimit: stfLimit.clamp(1, 999999),
                      customStorageMb: mbLimit.clamp(100, 9999999),
                    );
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    if (!mounted) return;
                    showSkyoreToast(
                      context,
                      'Approved ${inst.name} on ${selectedPreset.name} plan',
                      tone: SkyoreToastTone.success,
                    );
                  },
                  child: const Text('Approve & Activate'),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() {
      stuCtrl.dispose();
      staffCtrl.dispose();
      storageCtrl.dispose();
      bufferCtrl.dispose();
      daysCtrl.dispose();
    });
  }

  Future<void> _confirmRejectPending(AppState state, Institution inst) async {
    final confirmed = await openSkyoreDialogCard<bool>(
      context,
      title: 'Reject Registration?',
      builder: (dlgCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Remove ${inst.name} (${inst.adminEmail}) from pending registrations? This deletes the request.',
            style: Theme.of(dlgCtx).textTheme.bodyMedium?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                ),
          ),
          const SizedBox(height: SkyoreSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dlgCtx, false),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: SkyoreSpacing.sm),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(dlgCtx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SkyoreColors.statusOverdue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Reject'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.deleteInstitution(inst);
      if (!mounted) return;
      showSkyoreToast(context, 'Rejected ${inst.name}');
    }
  }

  void _openFilterSheet() {
    openSkyoreSheet<void>(
      context,
      title: 'Filter Institutes',
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final opt in const ['All', 'Approved', 'Pending', 'Rejected']) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(opt),
              trailing: _statusFilter == opt
                  ? const Icon(Icons.check, color: SkyoreColors.primary)
                  : null,
              onTap: () {
                setState(() => _statusFilter = opt);
                Navigator.pop(sheetCtx);
              },
            ),
            const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Future<void> _openInstitutionDetail(AppState state, Institution inst) async {
    await state.setSelectedInstitutionId(inst.id);
    if (!mounted) return;
    context.push(
      '${SkyoreRoutes.managerInstitutionDetail}?instId=${Uri.encodeComponent(inst.id)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;

    if (_tabIndex == 2) {
      _syncLegalControllers(state);
    }

    final allInsts = state.institutions;
    final pendingInsts =
        allInsts.where((i) => i.status == InstitutionStatus.pending).toList();
    final approvedInsts =
        allInsts.where((i) => i.status == InstitutionStatus.approved).toList();
    final rejectedInsts =
        allInsts.where((i) => i.status == InstitutionStatus.rejected).toList();

    final founderName = state.session.founderName.isNotEmpty
        ? state.session.founderName
        : 'Manager';

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      SkyoreSpacing.screen,
                      SkyoreSpacing.md,
                      SkyoreSpacing.screen,
                      SkyoreSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SkyoreBrandRow(text: 'SKYORE'),
                              const SizedBox(height: 4),
                              Text(
                                'Platform Manager',
                                style: textTheme.headlineMedium,
                              ),
                              Text(
                                _tabIndex == 0
                                    ? '${pendingInsts.length} pending registration${pendingInsts.length == 1 ? '' : 's'}'
                                    : _tabIndex == 1
                                        ? '${allInsts.length} total institute${allInsts.length == 1 ? '' : 's'}'
                                        : 'Platform Legal Policies',
                                style: textTheme.bodySmall?.copyWith(
                                  color: SkyoreColors.onSurfaceMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _openManagerAccountSheet(state),
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: SkyoreColors.primary,
                              boxShadow: [
                                BoxShadow(
                                  color: SkyoreColors.primary.withOpacity(0.18),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              initials(founderName),
                              style: textTheme.labelLarge?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: switch (_tabIndex) {
                      0 => _buildRequestsTab(
                          context,
                          state,
                          pendingInsts,
                          approvedInsts.length,
                          rejectedInsts.length,
                        ),
                      1 => _buildInstitutesTab(context, state, allInsts),
                      _ => _buildLegalTab(context, state),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: StormyTabBar(
        currentIndex: _tabIndex,
        onTap: (idx) => setState(() => _tabIndex = idx),
        items: const [
          StormyTabItem(
            icon: Icons.inbox_outlined,
            activeIcon: Icons.inbox,
            label: 'Requests',
          ),
          StormyTabItem(
            icon: Icons.apartment_outlined,
            activeIcon: Icons.apartment,
            label: 'Institutes',
          ),
          StormyTabItem(
            icon: Icons.gavel_outlined,
            activeIcon: Icons.gavel,
            label: 'Legal',
          ),
        ],
      ),
    );
  }

  Widget _buildRequestsTab(
    BuildContext context,
    AppState state,
    List<Institution> pendingInsts,
    int approvedCount,
    int rejectedCount,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        SkyoreSpacing.screen,
        SkyoreSpacing.xs,
        SkyoreSpacing.screen,
        SkyoreSpacing.xl,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: _KpiMiniCard(
                label: 'Pending',
                value: '${pendingInsts.length}',
                color: SkyoreColors.statusPartial,
              ),
            ),
            const SizedBox(width: SkyoreSpacing.sm),
            Expanded(
              child: _KpiMiniCard(
                label: 'Approved',
                value: '$approvedCount',
                color: SkyoreColors.statusPaid,
              ),
            ),
            const SizedBox(width: SkyoreSpacing.sm),
            Expanded(
              child: _KpiMiniCard(
                label: 'Rejected',
                value: '$rejectedCount',
                color: SkyoreColors.statusOverdue,
              ),
            ),
          ],
        ),
        const SizedBox(height: SkyoreSpacing.md),
        Text('Needs approval', style: textTheme.titleMedium),
        const SizedBox(height: SkyoreSpacing.sm),
        if (pendingInsts.isEmpty)
          EmptyStateCard(
            icon: Icons.verified_outlined,
            pillIcon: true,
            title: 'All caught up',
            subtitle:
                'No tuition centres are waiting for approval right now.',
            actionLabel: 'Browse Institutes',
            onAction: () => setState(() => _tabIndex = 1),
          )
        else
          for (final inst in pendingInsts) ...[
            ScheduleCard(
              padding: const EdgeInsets.all(SkyoreSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(inst.name, style: textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              '${inst.adminName} • ${inst.adminEmail}',
                              style: textTheme.bodySmall?.copyWith(
                                color: SkyoreColors.onSurfaceMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const StatusBadge(label: 'Pending'),
                    ],
                  ),
                  const SizedBox(height: SkyoreSpacing.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (inst.registeredAt.isNotEmpty)
                        CountPill(label: 'Applied ${inst.registeredAt}'),
                      CountPill(label: '${inst.studentsCount} students'),
                      CountPill(label: '${inst.teachersCount} teachers'),
                      CountPill(label: '${inst.batchesCount} batches'),
                    ],
                  ),
                  const SizedBox(height: SkyoreSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              _openInstitutionDetail(state, inst),
                          child: const Text('Inspect'),
                        ),
                      ),
                      const SizedBox(width: SkyoreSpacing.sm),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _openApprovePlanSheet(state, inst),
                          child: const Text('Approve'),
                        ),
                      ),
                      const SizedBox(width: SkyoreSpacing.xs),
                      IconButton(
                        tooltip: 'Reject registration',
                        onPressed: () => _confirmRejectPending(state, inst),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: SkyoreColors.statusOverdue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: SkyoreSpacing.sm),
          ],
      ],
    );
  }

  Widget _buildInstitutesTab(
    BuildContext context,
    AppState state,
    List<Institution> allInsts,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final query = _searchController.text.trim().toLowerCase();

    final filtered = allInsts.where((i) {
      if (_statusFilter != 'All' &&
          i.status.label.toLowerCase() != _statusFilter.toLowerCase()) {
        return false;
      }
      if (query.isEmpty) return true;
      return i.name.toLowerCase().contains(query) ||
          i.adminName.toLowerCase().contains(query) ||
          i.adminEmail.toLowerCase().contains(query) ||
          i.accessCode.toLowerCase().contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SkyoreSpacing.screen,
            vertical: SkyoreSpacing.xs,
          ),
          child: SearchFilterBar(
            controller: _searchController,
            hintText: 'Search institute, admin, email, code...',
            onChanged: (_) => setState(() {}),
            filterLabel: _statusFilter == 'All' ? 'Filter' : _statusFilter,
            onFilterTap: _openFilterSheet,
          ),
        ),
        const SizedBox(height: SkyoreSpacing.xs),
        Expanded(
          child: filtered.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(SkyoreSpacing.screen),
                  children: [
                    EmptyStateCard(
                      icon: Icons.apartment_outlined,
                      title: 'No institutions found',
                      subtitle: allInsts.isEmpty
                          ? 'New tuition centre registrations will appear here.'
                          : 'Try adjusting your search query or status filter.',
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    SkyoreSpacing.screen,
                    SkyoreSpacing.xs,
                    SkyoreSpacing.screen,
                    SkyoreSpacing.xl,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: SkyoreSpacing.sm),
                  itemBuilder: (ctx, idx) {
                    final inst = filtered[idx];
                    final usage = AppState.getInstituteUsage(inst);
                    final expiryText = usage.isExpired
                        ? 'Expired'
                        : usage.daysLeft != null
                            ? '${usage.daysLeft}d left'
                            : 'Lifetime';
                    return ScheduleCard(
                      padding: const EdgeInsets.all(SkyoreSpacing.md),
                      onTap: () => _openInstitutionDetail(state, inst),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      inst.name,
                                      style: textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${inst.adminName} • ${inst.adminEmail}',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: SkyoreColors.onSurfaceMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              StatusBadge(label: inst.status.label),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              CountPill(
                                label:
                                    '${usage.plan.name} (${usage.plan.priceLabel})',
                              ),
                              CountPill(
                                label: expiryText,
                                color: usage.isExpired
                                    ? SkyoreColors.statusOverdue
                                    : usage.isExpiringSoon
                                        ? SkyoreColors.statusPartial
                                        : null,
                              ),
                              if (inst.accessCode.isNotEmpty)
                                CountPill(label: inst.accessCode),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          QuotaProgressRow(
                            label: 'Students',
                            usedText:
                                '${usage.studentsUsed}/${usage.studentMax}',
                            pct: usage.studentPct,
                          ),
                          const SizedBox(height: 6),
                          QuotaProgressRow(
                            label: 'Staff',
                            usedText: '${usage.staffUsed}/${usage.staffMax}',
                            pct: usage.staffPct,
                          ),
                          const SizedBox(height: 6),
                          QuotaProgressRow(
                            label: 'Storage',
                            usedText:
                                '${usage.storageMbUsed.toStringAsFixed(1)}/${usage.plan.storageMb} MB',
                            pct: usage.storagePct,
                          ),
                          const SizedBox(height: SkyoreSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () =>
                                      _openInstitutionDetail(state, inst),
                                  child: const Text('Manage'),
                                ),
                              ),
                              const SizedBox(width: SkyoreSpacing.sm),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    await state.renewInstitution30Days(inst);
                                    if (!mounted) return;
                                    showSkyoreToast(
                                      context,
                                      'Extended ${inst.name} by 30 days',
                                      tone: SkyoreToastTone.success,
                                    );
                                  },
                                  child: const Text('+30d Renew'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildLegalTab(BuildContext context, AppState state) {
    final textTheme = Theme.of(context).textTheme;
    final doc =
        _legalKind == 'terms' ? state.legalDocs.terms : state.legalDocs.privacy;
    final isCustom = doc.content.trim().isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        SkyoreSpacing.screen,
        SkyoreSpacing.xs,
        SkyoreSpacing.screen,
        SkyoreSpacing.xl,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: SkyoreColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(SkyoreRadii.button),
            border: Border.all(color: SkyoreColors.slate.withOpacity(0.20)),
          ),
          child: Row(
            children: [
              for (final tab in const [
                ('terms', 'Terms & Conditions'),
                ('privacy', 'Privacy Policy'),
              ])
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _legalKind = tab.$1;
                        _loadedLegalKey = '';
                        _syncLegalControllers(state);
                      });
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 40),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _legalKind == tab.$1
                            ? SkyoreColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(SkyoreRadii.md),
                      ),
                      child: Text(
                        tab.$2,
                        style: textTheme.labelSmall?.copyWith(
                          color: _legalKind == tab.$1
                              ? Colors.white
                              : SkyoreColors.onSurfaceMuted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: SkyoreSpacing.md),
        ScheduleCard(
          padding: const EdgeInsets.all(SkyoreSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Version ${doc.version}',
                            style: textTheme.titleMedium),
                        const SizedBox(width: 8),
                        StatusBadge(
                          label: isCustom ? 'Custom' : 'Default',
                          tone: isCustom ? 'Approved' : 'Pending',
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Updated ${doc.updatedAt} • Effective ${doc.effectiveDate}',
                      style: textTheme.bodySmall?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  final previewDoc = LegalDoc(
                    version: doc.version,
                    effectiveDate: _effectiveDateController.text.trim().isNotEmpty
                        ? _effectiveDateController.text.trim()
                        : doc.effectiveDate,
                    updatedAt: doc.updatedAt,
                    content: _legalContentController.text.trim(),
                  );
                  showLegalSheet(
                    context,
                    isPrivacy: _legalKind == 'privacy',
                    legalDocs: state.legalDocs,
                    overrideDoc: previewDoc,
                  );
                },
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('Preview'),
              ),
            ],
          ),
        ),
        const SizedBox(height: SkyoreSpacing.md),
        ScheduleCard(
          padding: const EdgeInsets.all(SkyoreSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _effectiveDateController,
                decoration: const InputDecoration(
                  labelText: 'Effective date',
                  hintText: '26 December 2026',
                ),
              ),
              const SizedBox(height: SkyoreSpacing.md),
              TextField(
                controller: _legalContentController,
                minLines: 10,
                maxLines: 18,
                decoration: const InputDecoration(
                  labelText: 'Document content',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: SkyoreSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final prev = _legalKind == 'terms'
                            ? state.legalDocs.terms
                            : state.legalDocs.privacy;
                        await state.resetLegalDoc(_legalKind);
                        if (!mounted) return;
                        setState(() => _loadedLegalKey = '');
                        showSkyoreUndoToast(
                          context,
                          'Reset ${_legalKind == 'terms' ? 'Terms' : 'Privacy Policy'} to default',
                          onUndo: () async {
                            await state.resetLegalDoc(_legalKind, prev);
                            if (mounted) {
                              setState(() => _loadedLegalKey = '');
                            }
                          },
                        );
                      },
                      child: const Text('Reset default'),
                    ),
                  ),
                  const SizedBox(width: SkyoreSpacing.sm),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final dateStr =
                            _effectiveDateController.text.trim().isNotEmpty
                                ? _effectiveDateController.text.trim()
                                : formatCalendarDate();
                        final content = _legalContentController.text.trim();
                        if (content.isEmpty) {
                          showSkyoreToast(
                            context,
                            'Document content cannot be empty',
                            tone: SkyoreToastTone.error,
                          );
                          return;
                        }
                        final updated = await state.publishLegalDoc(
                          kind: _legalKind,
                          effectiveDate: dateStr,
                          content: content,
                        );
                        if (!mounted) return;
                        setState(() => _loadedLegalKey = '');
                        showSkyoreToast(
                          context,
                          'Published ${_legalKind == 'terms' ? 'Terms' : 'Privacy'} v${updated.version}',
                          tone: SkyoreToastTone.success,
                        );
                      },
                      child: const Text('Publish'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KpiMiniCard extends StatelessWidget {
  const _KpiMiniCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ScheduleCard(
      padding: const EdgeInsets.symmetric(
        horizontal: SkyoreSpacing.sm,
        vertical: SkyoreSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.headlineMedium?.copyWith(color: color),
          ),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: SkyoreColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class QuotaProgressRow extends StatelessWidget {
  const QuotaProgressRow({
    super.key,
    required this.label,
    required this.usedText,
    required this.pct,
  });

  final String label;
  final String usedText;
  final int pct;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final barColor = pct >= 100
        ? SkyoreColors.statusOverdue
        : pct >= 80
            ? SkyoreColors.statusPartial
            : SkyoreColors.statusPaid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$usedText ($pct%)',
              style: textTheme.labelSmall?.copyWith(
                color: pct >= 100 ? barColor : SkyoreColors.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (pct.clamp(0, 100)) / 100.0,
            minHeight: 6,
            backgroundColor: SkyoreColors.surfaceContainerHigh,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}
