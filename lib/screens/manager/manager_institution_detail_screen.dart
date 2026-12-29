import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../models/user_role.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../widgets/skyore_widgets.dart';
import 'manager_home_screen.dart';

/// Matches `screens/manager-detail/ManagerInstitutionDetail.html` & `js/manager.js`.
class ManagerInstitutionDetailScreen extends StatefulWidget {
  const ManagerInstitutionDetailScreen({super.key, this.instId = ''});

  final String instId;

  @override
  State<ManagerInstitutionDetailScreen> createState() =>
      _ManagerInstitutionDetailScreenState();
}

class _ManagerInstitutionDetailScreenState
    extends State<ManagerInstitutionDetailScreen> {
  String _loadedKey = '';
  SubscriptionPlanPreset _selectedPreset = kSubscriptionPlans.first;
  final _stuLimitCtrl = TextEditingController();
  final _staffLimitCtrl = TextEditingController();
  final _storageMbCtrl = TextEditingController();
  final _bufferPctCtrl = TextEditingController();
  final _daysCtrl = TextEditingController();

  @override
  void dispose() {
    _stuLimitCtrl.dispose();
    _staffLimitCtrl.dispose();
    _storageMbCtrl.dispose();
    _bufferPctCtrl.dispose();
    _daysCtrl.dispose();
    super.dispose();
  }

  void _syncPlanFields(Institution inst) {
    final p = inst.plan;
    final key =
        '${inst.id}|${p.tier}|${p.studentLimit}|${p.staffLimit}|${p.storageMb}|${p.bufferPct}|${p.durationDays}';
    if (_loadedKey == key) return;
    _loadedKey = key;
    _selectedPreset = kSubscriptionPlans.firstWhere(
      (x) => x.id == p.tier,
      orElse: () => kSubscriptionPlans.first,
    );
    _stuLimitCtrl.text = '${p.studentLimit}';
    _staffLimitCtrl.text = '${p.staffLimit}';
    _storageMbCtrl.text = '${p.storageMb}';
    _bufferPctCtrl.text = '${p.bufferPct}';
    _daysCtrl.text = '${p.durationDays}';
  }

  Future<void> _savePlan(
    AppState state,
    Institution inst, {
    required bool renew,
  }) async {
    final stu =
        (int.tryParse(_stuLimitCtrl.text.trim()) ?? _selectedPreset.studentLimit)
            .clamp(1, 999999);
    final stf =
        (int.tryParse(_staffLimitCtrl.text.trim()) ?? _selectedPreset.staffLimit)
            .clamp(1, 999999);
    final mb =
        (int.tryParse(_storageMbCtrl.text.trim()) ?? _selectedPreset.storageMb)
            .clamp(100, 9999999);
    final buf =
        (int.tryParse(_bufferPctCtrl.text.trim()) ?? 0).clamp(0, 100);
    final days =
        (int.tryParse(_daysCtrl.text.trim()) ?? _selectedPreset.defaultDays)
            .clamp(0, 36500);

    await state.updateInstitutionPlan(
      inst: inst,
      preset: _selectedPreset,
      studentLimit: stu,
      staffLimit: stf,
      storageMb: mb,
      bufferPct: buf,
      durationDays: days,
      renew: renew,
    );
    if (!mounted) return;
    setState(() => _loadedKey = '');
    showSkyoreToast(
      context,
      renew
          ? 'Saved ${_selectedPreset.name} plan & renewed timer'
          : 'Updated quota limits for ${inst.name}',
      tone: SkyoreToastTone.success,
    );
  }

  Future<void> _confirmDelete(AppState state, Institution inst) async {
    final confirmed = await openSkyoreDialogCard<bool>(
      context,
      title: 'Delete Institution?',
      builder: (dlgCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Permanently delete ${inst.name} and all its students, batches, fees, receipts, and accounts? This cannot be undone.',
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
                  child: const Text('Delete'),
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
      showSkyoreToast(context, 'Deleted ${inst.name}');
      if (context.canPop()) {
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;
    final targetId = widget.instId.isNotEmpty
        ? widget.instId
        : state.selectedInstitutionId;

    final inst = state.institutions.cast<Institution?>().firstWhere(
          (i) => i?.id == targetId,
          orElse: () => state.institutions.isNotEmpty
              ? state.institutions.first
              : null,
        );

    if (inst == null) {
      return Scaffold(
        body: StormyHalfBackground(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: Padding(
                  padding: const EdgeInsets.all(SkyoreSpacing.screen),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SkyoreBackButton(
                          onPressed: () => context.pop(),
                        ),
                      ),
                      const SizedBox(height: SkyoreSpacing.xl),
                      const EmptyStateCard(
                        icon: Icons.apartment_outlined,
                        title: 'Institution not found',
                        subtitle:
                            'This institution may have been deleted or removed.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    _syncPlanFields(inst);
    final usage = AppState.getInstituteUsage(inst);
    final expiryText = usage.isExpired
        ? 'Expired'
        : usage.daysLeft != null
            ? 'Expires in ${usage.daysLeft}d'
            : 'No expiry';

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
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
                        SkyoreBackButton(
                          onPressed: () => context.pop(),
                        ),
                        const SizedBox(width: SkyoreSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                inst.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.headlineMedium,
                              ),
                              Text(
                                '${usage.plan.name} • $expiryText',
                                style: textTheme.bodySmall?.copyWith(
                                  color: usage.isExpired
                                      ? SkyoreColors.statusOverdue
                                      : SkyoreColors.onSurfaceMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(label: inst.status.label),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        SkyoreSpacing.screen,
                        SkyoreSpacing.xs,
                        SkyoreSpacing.screen,
                        SkyoreSpacing.xl,
                      ),
                      children: [
                        ScheduleCard(
                          padding: const EdgeInsets.all(SkyoreSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Active Usage Quota',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleMedium,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  CountPill(
                                    label: expiryText,
                                    color: usage.isExpired
                                        ? SkyoreColors.statusOverdue
                                        : usage.isExpiringSoon
                                            ? SkyoreColors.statusPartial
                                            : null,
                                  ),
                                ],
                              ),
                              const SizedBox(height: SkyoreSpacing.md),
                              QuotaProgressRow(
                                label:
                                    'Students (incl. +${usage.plan.bufferPct}% buffer)',
                                usedText:
                                    '${usage.studentsUsed} / ${usage.studentMax}',
                                pct: usage.studentPct,
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                              QuotaProgressRow(
                                label:
                                    'Staff (incl. +${usage.plan.bufferPct}% buffer)',
                                usedText:
                                    '${usage.staffUsed} / ${usage.staffMax}',
                                pct: usage.staffPct,
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                              QuotaProgressRow(
                                label: 'Storage',
                                usedText:
                                    '${usage.storageMbUsed.toStringAsFixed(1)} / ${usage.plan.storageMb} MB',
                                pct: usage.storagePct,
                              ),
                              if (usage.isStudentLocked ||
                                  usage.isStaffLocked) ...[
                                const SizedBox(height: SkyoreSpacing.sm),
                                Container(
                                  padding:
                                      const EdgeInsets.all(SkyoreSpacing.sm),
                                  decoration: BoxDecoration(
                                    color: SkyoreColors.statusOverdue
                                        .withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(
                                        SkyoreRadii.md),
                                  ),
                                  child: Text(
                                    usage.isExpired
                                        ? 'Plan expired — member creation is locked.'
                                        : 'Hard quota limit reached — upgrade or raise buffer to add new members.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: SkyoreColors.statusOverdue,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: SkyoreSpacing.md),
                        ScheduleCard(
                          padding: const EdgeInsets.all(SkyoreSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Assign / Update Plan',
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: kSubscriptionPlans.map((p) {
                                  final selected = p.id == _selectedPreset.id;
                                  return ChoiceChip(
                                    label: Text('${p.code} ${p.name} (${p.priceLabel})'),
                                    selected: selected,
                                    selectedColor: SkyoreColors.primary,
                                    checkmarkColor: Colors.white,
                                    labelStyle: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : SkyoreColors.onSurface,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                    onSelected: (_) {
                                      setState(() {
                                        _selectedPreset = p;
                                        _stuLimitCtrl.text = '${p.studentLimit}';
                                        _staffLimitCtrl.text = '${p.staffLimit}';
                                        _storageMbCtrl.text = '${p.storageMb}';
                                        _daysCtrl.text = '${p.defaultDays}';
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
                                      controller: _stuLimitCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'Student limit',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: SkyoreSpacing.sm),
                                  Expanded(
                                    child: TextField(
                                      controller: _staffLimitCtrl,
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
                                      controller: _storageMbCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'Storage (MB)',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: SkyoreSpacing.sm),
                                  Expanded(
                                    child: TextField(
                                      controller: _bufferPctCtrl,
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
                                controller: _daysCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Duration (days, 0 = lifetime)',
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.md),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          _savePlan(state, inst, renew: false),
                                      child: const Text('Update Quota'),
                                    ),
                                  ),
                                  const SizedBox(width: SkyoreSpacing.sm),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () =>
                                          _savePlan(state, inst, renew: true),
                                      child: const Text('Save & Renew'),
                                    ),
                                  ),
                                ],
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
                              Text(
                                'Admin & Registration',
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                              _DetailRow(
                                label: 'Administrator',
                                value: inst.adminName,
                              ),
                              _DetailRow(
                                label: 'Email',
                                value: inst.adminEmail,
                              ),
                              _DetailRow(
                                label: 'Access code',
                                value: inst.accessCode.isNotEmpty
                                    ? inst.accessCode
                                    : 'Pending assignment',
                              ),
                              _DetailRow(
                                label: 'Registered on',
                                value: inst.registeredAt.isNotEmpty
                                    ? inst.registeredAt
                                    : '—',
                              ),
                              _DetailRow(
                                label: 'Approved by',
                                value: inst.approvedBy.isNotEmpty
                                    ? inst.approvedBy
                                    : '—',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SkyoreSpacing.md),
                        Text('Institution Size', style: textTheme.titleMedium),
                        const SizedBox(height: SkyoreSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _SizeMetricCard(
                                label: 'Students',
                                count: inst.studentsCount,
                              ),
                            ),
                            const SizedBox(width: SkyoreSpacing.sm),
                            Expanded(
                              child: _SizeMetricCard(
                                label: 'Parents',
                                count: inst.parentsCount,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SkyoreSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _SizeMetricCard(
                                label: 'Teachers',
                                count: inst.teachersCount,
                              ),
                            ),
                            const SizedBox(width: SkyoreSpacing.sm),
                            Expanded(
                              child: _SizeMetricCard(
                                label: 'Batches',
                                count: inst.batchesCount,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SkyoreSpacing.md),
                        ScheduleCard(
                          padding: const EdgeInsets.all(SkyoreSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Access Control',
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                              if (inst.status != InstitutionStatus.approved)
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    await state.setInstitutionStatus(
                                      inst,
                                      InstitutionStatus.approved,
                                    );
                                    if (!mounted) return;
                                    showSkyoreToast(
                                      context,
                                      'Approved ${inst.name}',
                                      tone: SkyoreToastTone.success,
                                    );
                                  },
                                  icon: const Icon(Icons.check_circle_outline,
                                      size: 18),
                                  label: const Text('Approve Institution'),
                                )
                              else
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await state.setInstitutionStatus(
                                      inst,
                                      InstitutionStatus.rejected,
                                    );
                                    if (!mounted) return;
                                    showSkyoreToast(
                                      context,
                                      'Blocked access for ${inst.name}',
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.block,
                                    size: 18,
                                    color: SkyoreColors.statusPartial,
                                  ),
                                  label: const Text('Block Access'),
                                ),
                              const SizedBox(height: SkyoreSpacing.sm),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  await state.renewInstitution30Days(inst);
                                  if (!mounted) return;
                                  showSkyoreToast(
                                    context,
                                    'Extended ${inst.name} by 30 days',
                                    tone: SkyoreToastTone.success,
                                  );
                                },
                                icon: const Icon(Icons.update, size: 18),
                                label: const Text('+30 Days Renew'),
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                              TextButton.icon(
                                onPressed: () => _confirmDelete(state, inst),
                                style: TextButton.styleFrom(
                                  foregroundColor: SkyoreColors.statusOverdue,
                                ),
                                icon:
                                    const Icon(Icons.delete_outline, size: 18),
                                label: const Text('Delete Institution'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: SkyoreColors.onSurfaceMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _SizeMetricCard extends StatelessWidget {
  const _SizeMetricCard({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ScheduleCard(
      padding: const EdgeInsets.all(SkyoreSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$count', style: textTheme.headlineMedium),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: SkyoreColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}
