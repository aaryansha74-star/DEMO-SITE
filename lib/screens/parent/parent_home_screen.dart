import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/payment_modals.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class ParentHomeScreen extends StatefulWidget {
  const ParentHomeScreen({super.key});

  @override
  State<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends State<ParentHomeScreen> {
  void _openUpdatesFilter(
    AppState state,
    List<ClassroomUpdate> relevantUpdates,
  ) {
    var tmpFilter = state.parentUpdateFilter;
    const filterTypes = ['All', 'Homework', 'Notice', 'Material'];

    int countPreview() => relevantUpdates
        .where((u) => tmpFilter == 'All' || u.type == tmpFilter)
        .length;

    openSkyoreSheet(
      context,
      title: 'Filter Classroom Updates',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Type',
              style: Theme.of(ctx)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: SkyoreColors.onSurfaceMuted),
            ),
            const SizedBox(height: SkyoreSpacing.xs),
            Wrap(
              spacing: SkyoreSpacing.xs,
              runSpacing: SkyoreSpacing.xs,
              children: [
                for (final tp in filterTypes)
                  ChoiceChip(
                    label: Text(
                      '$tp (${tp == 'All' ? relevantUpdates.length : relevantUpdates.where((u) => u.type == tp).length})',
                    ),
                    selected: tmpFilter == tp,
                    selectedColor: SkyoreColors.primary,
                    labelStyle: TextStyle(
                      color: tmpFilter == tp
                          ? Colors.white
                          : SkyoreColors.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setSheetState(() => tmpFilter = tp),
                  ),
              ],
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Row(
              children: [
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() => state.parentUpdateFilter = 'All');
                  },
                  child: const Text('Reset'),
                ),
                const SizedBox(width: SkyoreSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() => state.parentUpdateFilter = tmpFilter);
                    },
                    child: Text('Show (${countPreview()})'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;

    final parent = state.parents.cast<ParentAccount?>().firstWhere(
          (p) => p?.id == state.session.parentId,
          orElse: () => state.parents.firstOrNull,
        );
    final kids = parent != null
        ? state.students
            .where((s) => s.effectiveParentIds.contains(parent.id))
            .toList()
        : const <Student>[];
    final child = kids.cast<Student?>().firstWhere(
          (k) => k?.id == state.session.childId,
          orElse: () => kids.firstOrNull,
        );

    final batch = child != null
        ? state.batches.cast<Batch?>().firstWhere(
              (b) => b?.id == child.batchId,
              orElse: () => state.batches.firstOrNull,
            )
        : null;
    final curMonth = state.selectedMonth;
    final fallbackDueDay = batch?.dueDay ?? 5;

    final fee = child != null
        ? (state.fees.cast<FeeRecord?>().firstWhere(
              (f) =>
                  f?.studentId == child.id &&
                  f?.month == curMonth &&
                  f?.status != FeeStatus.voided,
              orElse: () => state.fees.cast<FeeRecord?>().firstWhere(
                    (f) =>
                        f?.studentId == child.id &&
                        f?.status != FeeStatus.voided,
                    orElse: () => null,
                  ),
            ) ??
            FeeRecord(
              id: 'f_tmp',
              studentId: child.id,
              batchId: batch?.id ?? '',
              month: curMonth,
              dueDate: formatDueDateForMonth(fallbackDueDay, curMonth),
              amount: state.getStudentFee(child, batch),
              paid: 0,
              status: computePendingOrOverdue(fallbackDueDay, curMonth),
            ))
        : null;

    final due = fee != null ? (fee.amount - fee.paid).clamp(0, fee.amount) : 0;
    final req = fee?.paymentRequest;

    String pillLabel = fee?.status.label ?? 'All clear';
    if (req?.status == 'Pending') pillLabel = 'Review pending';
    if (req?.status == 'Rejected') pillLabel = 'Needs resubmission';

    final batchTeachers =
        batch != null ? state.getBatchTeachers(batch.id) : const <TeacherAccount>[];

    final relevantUpdates = child != null
        ? state.classroomUpdates
            .where((u) =>
                u.type != 'Feedback' &&
                u.batchId == child.batchId &&
                (u.studentId.isEmpty || u.studentId == child.id))
            .toList()
        : const <ClassroomUpdate>[];
    final activeFilter = state.parentUpdateFilter;
    final shownUpdates = relevantUpdates
        .where((u) => activeFilter == 'All' || u.type == activeFilter)
        .toList();

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    // Header with Child Switcher matching ParentHome.html
                    Container(
                      padding: const EdgeInsets.fromLTRB(
                        SkyoreSpacing.screen,
                        SkyoreSpacing.lg,
                        SkyoreSpacing.screen,
                        SkyoreSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: SkyoreColors.slate.withOpacity(0.12),
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkyoreBrandRow(
                            text: 'SKYORE · ${state.institutionName}',
                          ),
                          const SizedBox(height: SkyoreSpacing.xs),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              OutlinedButton(
                                onPressed: kids.isEmpty
                                    ? null
                                    : () => openSwitchChildSheet(
                                          context,
                                          kids: kids,
                                          activeChildId: child?.id ?? '',
                                          onSelect: (picked) => state
                                              .switchParentChild(picked.id),
                                        ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: SkyoreColors.surfaceContainer,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      child?.name ?? 'Student Name',
                                      style: textTheme.titleMedium,
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.expand_more,
                                      size: 20,
                                      color: SkyoreColors.onSurfaceMuted,
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () =>
                                    context.go(SkyoreRoutes.parentAccount),
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: SkyoreColors.primary,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    parent != null ? initials(parent.name) : 'PA',
                                    style: textTheme.labelLarge
                                        ?.copyWith(color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SkyoreSpacing.screen,
                        vertical: SkyoreSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Amount due',
                            style: textTheme.bodyMedium?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.xs),
                          Text(
                            fmtINR(due),
                            style: textTheme.displayMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.lg),

                          // Hero Status & Proof Card
                          ScheduleCard(
                            padding: const EdgeInsets.all(SkyoreSpacing.lg),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Preferred pay date',
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: SkyoreColors.onSurfaceMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          fee != null
                                              ? formatFeeDueDateFull(
                                                  fee.dueDate,
                                                  fee.month,
                                                  batch?.dueDay,
                                                )
                                              : 'Not scheduled',
                                          style: textTheme.titleMedium?.copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    StatusBadge(label: pillLabel),
                                  ],
                                ),
                                if (req?.status == 'Pending') ...[
                                  const SizedBox(height: SkyoreSpacing.md),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: SkyoreSpacing.md,
                                      vertical: SkyoreSpacing.sm,
                                    ),
                                    decoration: BoxDecoration(
                                      color: SkyoreColors.surfaceContainerHigh,
                                      borderRadius: BorderRadius.circular(
                                        SkyoreRadii.button,
                                      ),
                                      border: Border.all(
                                        color: SkyoreColors.slate
                                            .withOpacity(0.15),
                                      ),
                                    ),
                                    child: Text(
                                      'Ref ${req!.refId} submitted · waiting for admin approval',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: SkyoreColors.onSurfaceMuted,
                                      ),
                                    ),
                                  ),
                                ] else if (req?.status == 'Rejected') ...[
                                  const SizedBox(height: SkyoreSpacing.md),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: SkyoreSpacing.md,
                                      vertical: SkyoreSpacing.sm,
                                    ),
                                    decoration: BoxDecoration(
                                      color: SkyoreColors.statusOverdue
                                          .withOpacity(0.10),
                                      borderRadius: BorderRadius.circular(
                                        SkyoreRadii.button,
                                      ),
                                      border: Border.all(
                                        color: SkyoreColors.statusOverdue
                                            .withOpacity(0.25),
                                      ),
                                    ),
                                    child: Text(
                                      'Previous proof (${req!.refId}) was rejected. Please upload a clear screenshot or pay via QR.',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: SkyoreColors.statusOverdue,
                                      ),
                                    ),
                                  ),
                                ] else if (fee?.status == FeeStatus.paid &&
                                    (fee?.receiptId?.isNotEmpty ?? false)) ...[
                                  const SizedBox(height: SkyoreSpacing.md),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: SkyoreSpacing.md,
                                      vertical: SkyoreSpacing.sm,
                                    ),
                                    decoration: BoxDecoration(
                                      color: SkyoreColors.statusPaid
                                          .withOpacity(0.10),
                                      borderRadius: BorderRadius.circular(
                                        SkyoreRadii.button,
                                      ),
                                      border: Border.all(
                                        color: SkyoreColors.statusPaid
                                            .withOpacity(0.20),
                                      ),
                                    ),
                                    child: Text(
                                      'Paid in full · Receipt #${fee!.receiptId}',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: SkyoreColors.statusPaid,
                                      ),
                                    ),
                                  ),
                                ],
                                if (fee != null) ...[
                                  const SizedBox(height: SkyoreSpacing.md),
                                  if (due > 0)
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () => openParentQrModal(
                                              context,
                                              state,
                                              fee,
                                            ),
                                            child: const Text('Pay'),
                                          ),
                                        ),
                                        const SizedBox(width: SkyoreSpacing.sm),
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () =>
                                                openParentSubmitModal(
                                              context,
                                              state,
                                              fee,
                                            ),
                                            child: Text(
                                              req?.status == 'Rejected'
                                                  ? 'Re-submit proof'
                                                  : (req?.status == 'Pending'
                                                      ? 'Update proof'
                                                      : 'Submit proof'),
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    ElevatedButton(
                                      onPressed: () {
                                        if (fee.receiptId != null &&
                                            fee.receiptId!.isNotEmpty) {
                                          context.push(
                                            '${SkyoreRoutes.receipt}?receiptId=${Uri.encodeComponent(fee.receiptId!)}',
                                          );
                                        } else {
                                          context.go(SkyoreRoutes.parentFees);
                                        }
                                      },
                                      child: Text(
                                        fee.receiptId != null
                                            ? 'View receipt'
                                            : 'View fee history',
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.lg),

                          // Enrolled batch
                          Text('Enrolled batch', style: textTheme.titleMedium),
                          const SizedBox(height: SkyoreSpacing.sm),
                          ScheduleCard(
                            padding: const EdgeInsets.all(SkyoreSpacing.md),
                            onTap: () => context.go(SkyoreRoutes.parentFees),
                            child: batch == null
                                ? Text(
                                    'No batch linked yet — Your administrator will enroll the student.',
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: SkyoreColors.onSurfaceMuted,
                                    ),
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              batch.name,
                                              style: textTheme.titleMedium,
                                            ),
                                          ),
                                          if (batchTeachers.isNotEmpty)
                                            CountPill(
                                              label: batchTeachers
                                                  .map((t) => t.name)
                                                  .join(', '),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: SkyoreSpacing.sm),
                                      ScheduleMetaRow(schedule: batch.schedule),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: SkyoreSpacing.lg),

                          // Classroom updates
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Text(
                                      'Classroom updates',
                                      style: textTheme.titleMedium,
                                    ),
                                    const SizedBox(width: SkyoreSpacing.sm),
                                    Text(
                                      '${shownUpdates.length} ${shownUpdates.length == 1 ? 'update' : 'updates'}',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: SkyoreColors.onSurfaceMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _openUpdatesFilter(
                                  state,
                                  relevantUpdates,
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 36),
                                  backgroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                icon: const Icon(Icons.tune, size: 16),
                                label: Text(
                                  activeFilter != 'All'
                                      ? 'Filter (1)'
                                      : 'Filter',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          if (shownUpdates.isEmpty)
                            ScheduleCard(
                              padding: const EdgeInsets.all(SkyoreSpacing.md),
                              child: Text(
                                child == null
                                    ? 'Homework, notices, and study material will appear here.'
                                    : 'No ${activeFilter == 'All' ? 'classroom updates' : activeFilter.toLowerCase()} posted for ${batch?.name ?? 'this batch'} yet.',
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: SkyoreColors.onSurfaceMuted,
                                ),
                              ),
                            )
                          else
                            for (final u in shownUpdates) ...[
                              ScheduleCard(
                                padding: const EdgeInsets.all(SkyoreSpacing.md),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        StatusBadge(label: u.type),
                                        Text(
                                          u.createdAt,
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: SkyoreColors.onSurfaceMuted,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: SkyoreSpacing.xs),
                                    Text(u.title, style: textTheme.titleMedium),
                                    const SizedBox(height: 4),
                                    Text(
                                      u.body,
                                      style: textTheme.bodyLarge?.copyWith(
                                        color: SkyoreColors.onSurfaceMuted,
                                      ),
                                    ),
                                    const SizedBox(height: SkyoreSpacing.sm),
                                    Divider(
                                      height: 1,
                                      color:
                                          SkyoreColors.slate.withOpacity(0.12),
                                    ),
                                    const SizedBox(height: SkyoreSpacing.xs),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'By ${state.teachers.cast<TeacherAccount?>().firstWhere((t) => t?.id == u.teacherId, orElse: () => null)?.name ?? 'Teacher'}',
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: SkyoreColors.onSurfaceMuted,
                                          ),
                                        ),
                                        Text(
                                          u.dueOrLink,
                                          style: textTheme.labelSmall,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                            ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const ParentTabBar(currentIndex: 0),
            ],
          ),
        ),
      ),
    );
  }
}
