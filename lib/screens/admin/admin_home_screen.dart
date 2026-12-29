import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  String _homeFilter = 'all'; // 'all' | 'pending' | 'approved'

  void _openAdminProfileSheet(AppState state) {
    openSkyoreSheet(
      context,
      title: '${state.institutionName} · Admin',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Signed in as ${state.adminName}${state.adminEmail.isNotEmpty ? ' (${state.adminEmail})' : ''}',
            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                ),
          ),
          const SizedBox(height: SkyoreSpacing.md),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAdminLogoSheet(context, state);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: SkyoreColors.link,
              side: BorderSide(color: SkyoreColors.link.withOpacity(0.30)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Institution logo settings'),
                Icon(Icons.image_outlined, size: 20),
              ],
            ),
          ),
          const SizedBox(height: SkyoreSpacing.sm),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAdminQrSheet(context, state);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: SkyoreColors.link,
              side: BorderSide(color: SkyoreColors.link.withOpacity(0.30)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Payment QR & UPI settings'),
                Icon(Icons.qr_code_2, size: 20),
              ],
            ),
          ),
          const SizedBox(height: SkyoreSpacing.sm),
          OutlinedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await state.signOut();
            },
            style: OutlinedButton.styleFrom(
              backgroundColor: SkyoreColors.statusOverdue.withOpacity(0.15),
              foregroundColor: SkyoreColors.statusOverdue,
              side: BorderSide(
                color: SkyoreColors.statusOverdue.withOpacity(0.30),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Log out'),
                Icon(Icons.logout, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openFilterSheet(
    int allCount,
    int pendingCount,
    int approvedCount,
  ) {
    final tabs = [
      ('all', 'All ($allCount)'),
      ('pending', 'Needs approval ($pendingCount)'),
      ('approved', 'Approved ($approvedCount)'),
    ];
    openSkyoreSheet(
      context,
      title: 'Filter recent payments',
      builder: (ctx) => Wrap(
        spacing: SkyoreSpacing.xs,
        runSpacing: SkyoreSpacing.xs,
        children: [
          for (final t in tabs)
            ChoiceChip(
              label: Text(t.$2),
              selected: _homeFilter == t.$1,
              selectedColor: SkyoreColors.primary,
              labelStyle: TextStyle(
                color: _homeFilter == t.$1
                    ? Colors.white
                    : SkyoreColors.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              onSelected: (_) {
                Navigator.pop(ctx);
                setState(() => _homeFilter = t.$1);
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;

    final activeFees =
        state.fees.where((f) => f.status != FeeStatus.voided).toList();
    final pendingApproval = activeFees
        .where((f) => f.paymentRequest?.status == 'Pending')
        .toList();
    final overdueFees = activeFees
        .where((f) =>
            f.status == FeeStatus.overdue && (f.amount - f.paid) > 0)
        .toList();
    final overdueTotal = overdueFees.fold<int>(
      0,
      (sum, f) => sum + (f.amount - f.paid).clamp(0, f.amount),
    );
    final totalStudents = state.batches.fold<int>(
          0,
          (sum, b) => sum + state.batchStudentCount(b),
        ) +
        state.activeStudents.where((s) => s.batchId.isEmpty).length;
    final totalBatches = state.batches.length;

    final paidOrApproved = activeFees
        .where((f) =>
            (f.status == FeeStatus.paid ||
                f.paymentRequest?.status == 'Approved') &&
            f.paymentRequest?.status != 'Pending')
        .toList();
    final allItems = [...pendingApproval, ...paidOrApproved];
    final visibleItems = _homeFilter == 'pending'
        ? pendingApproval
        : (_homeFilter == 'approved' ? paidOrApproved : allItems);

    final studentsById = {for (final s in state.students) s.id: s};
    final batchesById = {for (final b in state.batches) b.id: b};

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
                    // Header matching AdminHome.html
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
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SkyoreBrandRow(text: 'SKYORE'),
                                const SizedBox(height: 4),
                                Text(
                                  state.institutionName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.headlineMedium,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: SkyoreSpacing.sm),
                          GestureDetector(
                            onTap: () => _openAdminProfileSheet(state),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: state.institutionLogo.isNotEmpty
                                    ? Colors.white
                                    : SkyoreColors.primary,
                              ),
                              alignment: Alignment.center,
                              child: state.institutionLogo.isNotEmpty
                                  ? buildDataUrlImage(
                                      state.institutionLogo,
                                      width: 48,
                                      height: 48,
                                      borderRadius: BorderRadius.circular(999),
                                    )
                                  : Text(
                                      initials(state.institutionName),
                                      style: textTheme.labelLarge
                                          ?.copyWith(color: Colors.white),
                                    ),
                            ),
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
                          // 2x2 KPI Grid matching AdminHome.html
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: SkyoreSpacing.sm,
                            crossAxisSpacing: SkyoreSpacing.sm,
                            childAspectRatio: 1.45,
                            children: [
                              _HomeKpiCard(
                                label: 'Total students',
                                value: '$totalStudents',
                                sub: totalStudents > 0
                                    ? 'Across all batches'
                                    : 'No students yet',
                                onTap: () =>
                                    context.go(SkyoreRoutes.adminStudents),
                              ),
                              _HomeKpiCard(
                                label: 'Total batches',
                                value: '$totalBatches',
                                sub: totalBatches > 0
                                    ? 'Active classes'
                                    : 'Create a batch',
                                onTap: () =>
                                    context.go(SkyoreRoutes.adminBatches),
                              ),
                              _HomeKpiCard(
                                label: 'Overdue',
                                dotColor: SkyoreColors.statusOverdue,
                                value: fmtINR(overdueTotal),
                                sub: overdueFees.isNotEmpty
                                    ? '${overdueFees.length} ${overdueFees.length == 1 ? 'fee' : 'fees'} due'
                                    : 'All caught up',
                                subColor: overdueFees.isNotEmpty
                                    ? SkyoreColors.statusOverdue
                                    : null,
                                onTap: () => context.go(
                                  '${SkyoreRoutes.adminFees}?status=Overdue',
                                ),
                              ),
                              _HomeKpiCard(
                                label: 'Needs approval',
                                dotColor: SkyoreColors.statusPartial,
                                value: '${pendingApproval.length}',
                                sub: pendingApproval.isNotEmpty
                                    ? 'UPI proof waiting'
                                    : 'No pending proofs',
                                borderColor: _homeFilter == 'pending'
                                    ? SkyoreColors.statusPartial.withOpacity(0.6)
                                    : null,
                                onTap: () => setState(() {
                                  _homeFilter = _homeFilter == 'pending'
                                      ? 'all'
                                      : 'pending';
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.md),

                          // Recent Payments Header
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Recent payments',
                                  style: textTheme.titleMedium,
                                ),
                              ),
                              _HeaderPillButton(
                                icon: Icons.tune,
                                label: 'Filter',
                                onTap: () => _openFilterSheet(
                                  allItems.length,
                                  pendingApproval.length,
                                  paidOrApproved.length,
                                ),
                              ),
                              const SizedBox(width: SkyoreSpacing.xs),
                              _HeaderPillButton(
                                label: 'View all',
                                labelColor: SkyoreColors.link,
                                onTap: () => context.go(SkyoreRoutes.adminFees),
                              ),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),

                          if (visibleItems.isEmpty)
                            EmptyStateCard(
                              icon: _homeFilter == 'pending'
                                  ? Icons.task_alt
                                  : Icons.payments_outlined,
                              title: _homeFilter == 'pending'
                                  ? 'All caught up on approvals'
                                  : (_homeFilter == 'approved'
                                      ? 'No approved payments yet'
                                      : 'No payments recorded yet'),
                              subtitle: _homeFilter == 'pending'
                                  ? 'No parent UPI screenshots are waiting for review right now.'
                                  : (state.batches.isEmpty &&
                                          _homeFilter == 'all'
                                      ? 'Create a batch or record your first fee payment to get started.'
                                      : 'Recorded or parent-submitted payments will appear here.'),
                              actionLabel: _homeFilter != 'all'
                                  ? 'Show all payments'
                                  : (state.batches.isEmpty
                                      ? '+ Create first batch'
                                      : 'Go to Fees'),
                              onAction: () {
                                if (_homeFilter != 'all') {
                                  setState(() => _homeFilter = 'all');
                                } else if (state.batches.isEmpty) {
                                  context.push(SkyoreRoutes.batchCreate);
                                } else {
                                  context.go(SkyoreRoutes.adminFees);
                                }
                              },
                            )
                          else
                            for (final f in visibleItems.take(6)) ...[
                              _buildRecentFeeCard(
                                context,
                                state,
                                f,
                                studentsById[f.studentId],
                                batchesById[f.batchId],
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                            ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const AdminTabBar(currentIndex: 0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentFeeCard(
    BuildContext context,
    AppState state,
    FeeRecord f,
    Student? st,
    Batch? b,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final req = f.paymentRequest;
    final isReq = req?.status == 'Pending';
    final isApproved = req?.status == 'Approved';
    final badgeLabel =
        isReq ? 'Needs approval' : (isApproved ? 'Approved' : 'Paid');
    final dateTag = (req?.submittedAt.isNotEmpty ?? false)
        ? ' · ${req!.submittedAt.replaceFirst(RegExp(r'\s+\d{4}$'), '')}'
        : '';
    final sub = isReq
        ? '${b?.name ?? 'Batch'} · Ref ${req?.refId.isNotEmpty == true ? req!.refId : 'UPI'}$dateTag'
        : '${b?.name ?? 'Batch'} · ${f.month} · ${f.method ?? 'UPI'}';
    final displayAmt = f.paid > 0 ? f.paid : f.amount;

    if (isReq) {
      return ScheduleCard(
        padding: const EdgeInsets.all(SkyoreSpacing.md),
        borderColor: SkyoreColors.statusPartial.withOpacity(0.45),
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
                      Text(st?.name ?? 'Student', style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: SkyoreColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SkyoreSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      fmtINR(displayAmt),
                      style: textTheme.labelLarge?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    StatusBadge(label: badgeLabel),
                  ],
                ),
              ],
            ),
            const SizedBox(height: SkyoreSpacing.sm),
            Material(
              color: SkyoreColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(SkyoreRadii.md),
              child: InkWell(
                borderRadius: BorderRadius.circular(SkyoreRadii.md),
                onTap: () => openVerifyPaymentDialog(
                  context,
                  state,
                  f,
                  secondaryLabel: 'Open in Fees page',
                  onSecondary: () => context.go(
                    '${SkyoreRoutes.adminFees}?verifyFeeId=${Uri.encodeComponent(f.id)}',
                  ),
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: SkyoreSpacing.sm,
                    vertical: SkyoreSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(SkyoreRadii.md),
                    border: Border.all(
                      color: SkyoreColors.slate.withOpacity(0.15),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (req!.screenshotDataUrl.isNotEmpty)
                        buildDataUrlImage(
                          req.screenshotDataUrl,
                          width: 36,
                          height: 36,
                          borderRadius: BorderRadius.circular(8),
                        )
                      else
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: SkyoreColors.slate.withOpacity(0.20),
                            ),
                          ),
                          child: const Icon(
                            Icons.receipt_outlined,
                            size: 18,
                            color: SkyoreColors.link,
                          ),
                        ),
                      const SizedBox(width: SkyoreSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              req.fileName.isNotEmpty
                                  ? req.fileName
                                  : 'UPI Payment Receipt',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall,
                            ),
                            Text(
                              'Tap to inspect screenshot',
                              style: textTheme.bodyMedium?.copyWith(
                                color: SkyoreColors.onSurfaceMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.open_in_new,
                        size: 18,
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: SkyoreSpacing.sm),
            Divider(height: 1, color: SkyoreColors.slate.withOpacity(0.15)),
            const SizedBox(height: SkyoreSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final res = await state.mutateFeeApproval(
                        fee: f,
                        approve: false,
                      );
                      if (context.mounted) {
                        showSkyoreUndoToast(
                          context,
                          res.message,
                          onUndo: res.undo,
                        );
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor:
                          SkyoreColors.statusOverdue.withOpacity(0.10),
                      foregroundColor: SkyoreColors.statusOverdue,
                      side: BorderSide(
                        color: SkyoreColors.statusOverdue.withOpacity(0.25),
                      ),
                    ),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: SkyoreSpacing.sm),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final res = await state.mutateFeeApproval(
                        fee: f,
                        approve: true,
                      );
                      if (context.mounted) {
                        showSkyoreUndoToast(
                          context,
                          res.message,
                          onUndo: res.undo,
                        );
                      }
                    },
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return ScheduleCard(
      padding: const EdgeInsets.all(SkyoreSpacing.md),
      onTap: () {
        if (f.receiptId != null && f.receiptId!.isNotEmpty) {
          context.push(
            '${SkyoreRoutes.receipt}?receiptId=${Uri.encodeComponent(f.receiptId!)}',
          );
        } else {
          context.go('${SkyoreRoutes.adminFees}?status=Paid');
        }
      },
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(st?.name ?? 'Student', style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: SkyoreColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: SkyoreSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmtINR(displayAmt),
                style: textTheme.labelLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              StatusBadge(label: badgeLabel),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeKpiCard extends StatelessWidget {
  const _HomeKpiCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.onTap,
    this.dotColor,
    this.subColor,
    this.borderColor,
  });

  final String label;
  final String value;
  final String sub;
  final VoidCallback onTap;
  final Color? dotColor;
  final Color? subColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ScheduleCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderColor: borderColor,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: SkyoreColors.onSurfaceMuted,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: subColor ?? SkyoreColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderPillButton extends StatelessWidget {
  const _HeaderPillButton({
    this.icon,
    required this.label,
    required this.onTap,
    this.labelColor,
  });

  final IconData? icon;
  final String label;
  final VoidCallback onTap;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SkyoreColors.surfaceContainer,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: SkyoreColors.slate.withOpacity(0.20)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: SkyoreColors.onSurface),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: labelColor ?? SkyoreColors.onSurface,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
