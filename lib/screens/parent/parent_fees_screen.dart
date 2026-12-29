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
import '../../widgets/skyore_widgets.dart';

class ParentFeesScreen extends StatefulWidget {
  const ParentFeesScreen({super.key});

  @override
  State<ParentFeesScreen> createState() => _ParentFeesScreenState();
}

class _ParentFeesScreenState extends State<ParentFeesScreen> {
  String _feeFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;

    final parent = state.parents.cast<ParentAccount?>().firstWhere(
          (p) => p?.id == state.session.parentId,
          orElse: () => state.parents.firstOrNull,
        );
    final kids = parent != null
        ? state.getParentActiveKids(parent.id)
        : const <Student>[];
    final child = kids.cast<Student?>().firstWhere(
          (k) => k?.id == state.session.childId,
          orElse: () => kids.firstOrNull,
        );

    final cFees = child != null
        ? state.fees
            .where((f) =>
                f.studentId == child.id && f.status != FeeStatus.voided)
            .toList()
        : const <FeeRecord>[];
    final cRcps = child != null
        ? state.receipts
            .where((r) => r.studentId == child.id && r.status != 'Voided')
            .toList()
        : const <PaymentReceipt>[];
    final dueFees =
        cFees.where((f) => (f.amount - f.paid) > 0).toList();
    final paidFees =
        cFees.where((f) => (f.amount - f.paid) <= 0).toList();
    final shownFees = _feeFilter == 'Due'
        ? dueFees
        : (_feeFilter == 'Paid' ? paidFees : cFees);

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header matching ParentFees.html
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
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Fees', style: textTheme.headlineLarge),
                    Text(
                      child?.name ?? 'No student',
                      style: textTheme.labelSmall?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: child == null
                    ? const Padding(
                        padding: EdgeInsets.all(SkyoreSpacing.screen),
                        child: EmptyStateCard(
                          icon: Icons.receipt_long_outlined,
                          title: 'No fee records yet',
                          subtitle:
                              'Fee schedules and receipts will appear once your child is enrolled.',
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SkyoreSpacing.screen,
                          vertical: SkyoreSpacing.md,
                        ),
                        children: [
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final o in [
                                  ('All', 'All (${cFees.length})'),
                                  ('Due', 'Due (${dueFees.length})'),
                                  ('Paid', 'Paid (${paidFees.length})'),
                                ]) ...[
                                  ChoiceChip(
                                    label: Text(o.$2),
                                    selected: _feeFilter == o.$1,
                                    selectedColor: SkyoreColors.primary,
                                    labelStyle: TextStyle(
                                      color: _feeFilter == o.$1
                                          ? Colors.white
                                          : SkyoreColors.onSurfaceMuted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    onSelected: (_) =>
                                        setState(() => _feeFilter = o.$1),
                                  ),
                                  const SizedBox(width: SkyoreSpacing.xs),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.lg),

                          Text('Monthly fees', style: textTheme.titleMedium),
                          const SizedBox(height: SkyoreSpacing.sm),
                          if (shownFees.isEmpty)
                            EmptyStateCard(
                              icon: _feeFilter == 'Due'
                                  ? Icons.task_alt
                                  : Icons.receipt_long_outlined,
                              title: _feeFilter == 'Due'
                                  ? 'All fees paid'
                                  : 'No fees in this view',
                              subtitle: _feeFilter == 'Due'
                                  ? 'No pending fees remain for ${child.name}.'
                                  : 'Switch filters above to view fee records.',
                              actionLabel: _feeFilter != 'All'
                                  ? 'Show all fees'
                                  : null,
                              onAction: _feeFilter != 'All'
                                  ? () => setState(() => _feeFilter = 'All')
                                  : null,
                            )
                          else
                            for (final f in shownFees) ...[
                              _ParentFeeCard(
                                fee: f,
                                batch: state.batches.cast<Batch?>().firstWhere(
                                      (b) => b?.id == f.batchId,
                                      orElse: () => state.batches
                                          .cast<Batch?>()
                                          .firstWhere(
                                            (b) => b?.id == child.batchId,
                                            orElse: () => null,
                                          ),
                                    ),
                                onQr: () =>
                                    openParentQrModal(context, state, f),
                                onSubmit: () =>
                                    openParentSubmitModal(context, state, f),
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                            ],
                          const SizedBox(height: SkyoreSpacing.lg),

                          Text('Payment history', style: textTheme.titleMedium),
                          const SizedBox(height: SkyoreSpacing.sm),
                          if (cRcps.isEmpty)
                            ScheduleCard(
                              padding: const EdgeInsets.all(SkyoreSpacing.md),
                              child: Text(
                                'No payments yet',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: SkyoreColors.onSurfaceMuted,
                                ),
                              ),
                            )
                          else
                            for (final r in cRcps) ...[
                              ScheduleCard(
                                padding: const EdgeInsets.all(SkyoreSpacing.md),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${fmtINR(r.amount)} · ${r.method}',
                                            style: textTheme.titleMedium
                                                ?.copyWith(
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${r.date} · #${r.id}',
                                            style: textTheme.bodyMedium
                                                ?.copyWith(
                                              color:
                                                  SkyoreColors.onSurfaceMuted,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ActionPill(
                                      label: 'View receipt',
                                      onTap: () => context.push(
                                        '${SkyoreRoutes.receipt}?receiptId=${Uri.encodeComponent(r.id)}',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                            ],
                        ],
                      ),
              ),
              const ParentTabBar(currentIndex: 1),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParentFeeCard extends StatelessWidget {
  const _ParentFeeCard({
    required this.fee,
    required this.batch,
    required this.onQr,
    required this.onSubmit,
  });

  final FeeRecord fee;
  final Batch? batch;
  final VoidCallback onQr;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final due = (fee.amount - fee.paid).clamp(0, fee.amount);
    final req = fee.paymentRequest;
    final isRejected = req?.status == 'Rejected';
    final isPending = req?.status == 'Pending';
    final badgeLabel = isRejected
        ? 'Needs resubmission'
        : (isPending ? 'Review pending' : fee.status.label);
    final submitLabel = isRejected
        ? 'Re-submit proof'
        : (isPending ? 'Update proof' : 'Submit payment');

    return ScheduleCard(
      padding: const EdgeInsets.all(SkyoreSpacing.md),
      borderColor: isRejected
          ? SkyoreColors.statusOverdue.withOpacity(0.45)
          : null,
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
                    Text(fee.month, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      'Pay by ${formatFeeDueDateFull(fee.dueDate, fee.month, batch?.dueDay)} · Due ${fmtINR(fee.amount)} · Paid ${fmtINR(fee.paid)}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SkyoreSpacing.sm),
              StatusBadge(label: badgeLabel),
            ],
          ),
          if (isRejected) ...[
            const SizedBox(height: SkyoreSpacing.sm),
            Container(
              padding: const EdgeInsets.all(SkyoreSpacing.sm),
              decoration: BoxDecoration(
                color: SkyoreColors.statusOverdue.withOpacity(0.10),
                borderRadius: BorderRadius.circular(SkyoreRadii.button),
                border: Border.all(
                  color: SkyoreColors.statusOverdue.withOpacity(0.25),
                ),
              ),
              child: Text(
                'Screenshot Ref ${req!.refId} could not be verified. Check the ID or upload a clearer screenshot.',
                style: textTheme.bodyMedium?.copyWith(
                  color: SkyoreColors.statusOverdue,
                ),
              ),
            ),
          ] else if (req != null) ...[
            const SizedBox(height: SkyoreSpacing.xs),
            Text(
              'Payment request: ${req.status}${req.refId.isNotEmpty ? ' · ${req.refId}' : ''}',
              style: textTheme.labelSmall?.copyWith(
                color: req.status == 'Approved'
                    ? SkyoreColors.statusPaid
                    : SkyoreColors.statusPartial,
              ),
            ),
          ],
          if (due > 0) ...[
            const SizedBox(height: SkyoreSpacing.md),
            Divider(height: 1, color: SkyoreColors.slate.withOpacity(0.15)),
            const SizedBox(height: SkyoreSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onQr,
                    child: const Text('Show payment QR'),
                  ),
                ),
                const SizedBox(width: SkyoreSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onSubmit,
                    child: Text(submitLabel),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
