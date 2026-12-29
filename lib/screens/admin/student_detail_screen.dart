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

class StudentDetailScreen extends StatelessWidget {
  const StudentDetailScreen({super.key, this.studentId});
  final String? studentId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final id = (studentId?.isNotEmpty ?? false)
        ? studentId!
        : state.activeData.selectedStudentId;
    final student = state.students.cast<Student?>().firstWhere(
          (s) => s?.id == id,
          orElse: () => state.students.firstOrNull,
        );
    if (student == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(SkyoreRoutes.adminStudents);
      });
      return const SizedBox.shrink();
    }

    final curBatch = state.batches.cast<Batch?>().firstWhere(
          (b) => b?.id == student.batchId,
          orElse: () => null,
        );
    final personalFee = state.getStudentFee(student, curBatch);
    final linkedParents = state.getStudentParents(student);
    final sFees =
        state.fees.where((f) => f.studentId == student.id).toList();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: SkyoreSpacing.screen,
              vertical: SkyoreSpacing.xl,
            ),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SkyoreBackButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(SkyoreRoutes.adminStudents);
                      }
                    },
                  ),
                  const SkyoreBrandRow(text: 'Skyore'),
                ],
              ),
              const SizedBox(height: SkyoreSpacing.lg),
              Text(student.name, style: textTheme.displayMedium),
              const SizedBox(height: SkyoreSpacing.xs),
              Text(
                '${student.grade} · ${student.subjects}',
                style: textTheme.bodyLarge?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: SkyoreSpacing.lg),

              // Parents Section
              ScheduleCard(
                padding: const EdgeInsets.all(SkyoreSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Parents', style: textTheme.titleMedium),
                        ActionPill(
                          label: '+ Add',
                          onTap: () => openAddParentDialog(
                            context,
                            state,
                            linkStudent: student,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    if (linkedParents.isEmpty)
                      Text(
                        'No parent linked. Tap + Add to attach one.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: SkyoreColors.onSurfaceMuted,
                        ),
                      )
                    else
                      for (var i = 0; i < linkedParents.length; i++) ...[
                        if (i > 0) ...[
                          const SizedBox(height: SkyoreSpacing.sm),
                          Divider(
                            height: 1,
                            color: SkyoreColors.slate.withOpacity(0.15),
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                        ],
                        InkWell(
                          onTap: () => context.push(
                            '${SkyoreRoutes.parentDetail}?parentId=${Uri.encodeComponent(linkedParents[i].id)}',
                          ),
                          child: Text(
                            linkedParents[i].phone.isNotEmpty
                                ? '${linkedParents[i].name} · ${linkedParents[i].phone}'
                                : linkedParents[i].name,
                            style: textTheme.bodyMedium?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: SkyoreSpacing.xs),
                        Divider(
                          height: 1,
                          color: SkyoreColors.slate.withOpacity(0.15),
                        ),
                        const SizedBox(height: SkyoreSpacing.xs),
                        Row(
                          children: [
                            ActionPill(
                              label: 'View',
                              onTap: () => context.push(
                                '${SkyoreRoutes.parentDetail}?parentId=${Uri.encodeComponent(linkedParents[i].id)}',
                              ),
                            ),
                            const SizedBox(width: SkyoreSpacing.sm),
                            ActionPill(
                              icon: Icons.delete_outline,
                              label: 'Remove',
                              danger: true,
                              onTap: () => openSkyoreDialogCard(
                                context,
                                title: 'Remove parent from student?',
                                builder: (ctx) => Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Unlink ${linkedParents[i].name} from ${student.name}?',
                                      style: Theme.of(ctx)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            color: SkyoreColors.onSurfaceMuted,
                                          ),
                                    ),
                                    const SizedBox(height: SkyoreSpacing.md),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx),
                                            child: const Text('Cancel'),
                                          ),
                                        ),
                                        const SizedBox(width: SkyoreSpacing.sm),
                                        Expanded(
                                          child: OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              backgroundColor: SkyoreColors
                                                  .statusOverdue
                                                  .withOpacity(0.15),
                                              foregroundColor:
                                                  SkyoreColors.statusOverdue,
                                            ),
                                            onPressed: () async {
                                              await state
                                                  .unlinkParentFromStudent(
                                                student,
                                                linkedParents[i].id,
                                              );
                                              if (ctx.mounted) {
                                                Navigator.pop(ctx);
                                                showSkyoreToast(
                                                  context,
                                                  'Removed ${linkedParents[i].name} from ${student.name}',
                                                );
                                              }
                                            },
                                            child: const Text('Remove'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                  ],
                ),
              ),
              const SizedBox(height: SkyoreSpacing.md),

              // Batch Section
              ScheduleCard(
                padding: const EdgeInsets.all(SkyoreSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            curBatch?.name ?? 'Unassigned',
                            style: textTheme.titleMedium,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SkyoreSpacing.sm,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: SkyoreColors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: SkyoreColors.slate.withOpacity(0.15),
                            ),
                          ),
                          child: Text(
                            '${fmtINR(personalFee)}/mo',
                            style: textTheme.labelSmall?.copyWith(
                              color: SkyoreColors.link,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    if (curBatch != null)
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: SkyoreSpacing.md,
                        runSpacing: SkyoreSpacing.xs,
                        children: [
                          ScheduleMetaRow(schedule: curBatch.schedule),
                          Text(
                            'Preferred: ${formatOrdinal(curBatch.dueDay.clamp(1, 28))}',
                            style: textTheme.bodyMedium?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        'No active batch assigned',
                        style: textTheme.bodyMedium?.copyWith(
                          color: SkyoreColors.onSurfaceMuted,
                        ),
                      ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Divider(
                      height: 1,
                      color: SkyoreColors.slate.withOpacity(0.15),
                    ),
                    const SizedBox(height: SkyoreSpacing.xs),
                    Row(
                      children: [
                        ActionPill(
                          icon: Icons.edit_outlined,
                          label: 'Edit details',
                          onTap: () => openEditStudentFeeDialog(
                            context,
                            state,
                            student,
                          ),
                        ),
                        const SizedBox(width: SkyoreSpacing.sm),
                        ActionPill(
                          icon: Icons.swap_horiz,
                          label: 'Transfer',
                          onTap: () => openSkyoreSheet(
                            context,
                            title: 'Transfer batch',
                            builder: (ctx) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final b in state.batches) ...[
                                  OutlinedButton(
                                    onPressed: () async {
                                      await state.transferStudentBatch(
                                        student,
                                        b.id,
                                      );
                                      if (ctx.mounted) {
                                        Navigator.pop(ctx);
                                        showSkyoreToast(
                                          context,
                                          'Transferred ${student.name}',
                                          tone: SkyoreToastTone.success,
                                        );
                                      }
                                    },
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: b.id == student.batchId
                                          ? SkyoreColors.slate.withOpacity(0.15)
                                          : SkyoreColors.surfaceContainerHigh,
                                      side: BorderSide(
                                        color: b.id == student.batchId
                                            ? SkyoreColors.slate
                                            : SkyoreColors.slate
                                                .withOpacity(0.20),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(b.name),
                                        Text('${fmtINR(b.fee)}/mo'),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: SkyoreSpacing.xs),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SkyoreSpacing.lg),

              // Fee Ledger
              Text('Fee ledger', style: textTheme.titleMedium),
              const SizedBox(height: SkyoreSpacing.sm),
              ScheduleCard(
                child: sFees.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(SkyoreSpacing.md),
                        child: Text(
                          'No fee records yet.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: SkyoreColors.onSurfaceMuted,
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < sFees.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                color: SkyoreColors.slate.withOpacity(0.15),
                              ),
                            InkWell(
                              onTap: () {
                                final f = sFees[i];
                                if ((f.status == FeeStatus.paid ||
                                        f.status == FeeStatus.voided) &&
                                    (f.receiptId?.isNotEmpty ?? false)) {
                                  context.push(
                                    '${SkyoreRoutes.receipt}?receiptId=${Uri.encodeComponent(f.receiptId!)}',
                                  );
                                } else {
                                  context.push(
                                    '${SkyoreRoutes.recordPayment}?feeId=${Uri.encodeComponent(f.id)}',
                                  );
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(SkyoreSpacing.md),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sFees[i].month,
                                          style: textTheme.titleMedium,
                                        ),
                                        Text(
                                          sFees[i].status == FeeStatus.paid
                                              ? 'Paid ${fmtINR(sFees[i].paid)}${sFees[i].method != null ? ' · ${sFees[i].method}' : ''}'
                                              : 'Due ${fmtINR(sFees[i].amount)} · Paid ${fmtINR(sFees[i].paid)}',
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: SkyoreColors.onSurfaceMuted,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    FeeStatusBadge(status: sFees[i].status),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: SkyoreSpacing.lg),

              // Student status card (Archive / Remove)
              ScheduleCard(
                padding: const EdgeInsets.all(SkyoreSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Student status', style: textTheme.titleMedium),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              if (student.archived) {
                                await state.restoreStudents({student.id});
                                if (context.mounted) {
                                  showSkyoreToast(
                                    context,
                                    'Restored ${student.name}',
                                  );
                                }
                              } else {
                                await state.archiveStudents({student.id});
                                if (context.mounted) {
                                  showSkyoreToast(
                                    context,
                                    'Archived ${student.name}',
                                  );
                                  context.go(SkyoreRoutes.adminStudents);
                                }
                              }
                            },
                            icon: Icon(
                              student.archived
                                  ? Icons.unarchive_outlined
                                  : Icons.archive_outlined,
                              size: 18,
                            ),
                            label: Text(
                              student.archived ? 'Restore' : 'Archive',
                            ),
                          ),
                        ),
                        const SizedBox(width: SkyoreSpacing.sm),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor:
                                  SkyoreColors.statusOverdue.withOpacity(0.10),
                              foregroundColor: SkyoreColors.statusOverdue,
                              side: BorderSide(
                                color: SkyoreColors.statusOverdue
                                    .withOpacity(0.25),
                              ),
                            ),
                            onPressed: () => openSkyoreDialogCard(
                              context,
                              title: 'Remove student?',
                              builder: (ctx) => Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Remove ${student.name} from ${curBatch?.name ?? state.institutionName}? Pending fee entries will be cleared while past payment receipts are kept.',
                                    style: Theme.of(ctx)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          color: SkyoreColors.onSurfaceMuted,
                                        ),
                                  ),
                                  const SizedBox(height: SkyoreSpacing.md),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('Cancel'),
                                        ),
                                      ),
                                      const SizedBox(width: SkyoreSpacing.sm),
                                      Expanded(
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            backgroundColor: SkyoreColors
                                                .statusOverdue
                                                .withOpacity(0.15),
                                            foregroundColor:
                                                SkyoreColors.statusOverdue,
                                          ),
                                          onPressed: () async {
                                            await state
                                                .deleteStudentsPermanently(
                                              {student.id},
                                            );
                                            if (ctx.mounted) {
                                              Navigator.pop(ctx);
                                              showSkyoreToast(
                                                context,
                                                'Removed ${student.name}',
                                              );
                                              context.go(
                                                SkyoreRoutes.adminStudents,
                                              );
                                            }
                                          },
                                          child: const Text('Remove student'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('Remove'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
