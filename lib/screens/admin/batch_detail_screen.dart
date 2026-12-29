import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/app_models.dart';
import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class BatchDetailScreen extends StatelessWidget {
  const BatchDetailScreen({super.key, this.batchId});
  final String? batchId;

  Future<void> _exportBatchCsv(
    BuildContext context,
    AppState state,
    Batch batch,
  ) async {
    final activeBatchStudents =
        state.activeStudents.where((s) => s.batchId == batch.id).toList();
    if (activeBatchStudents.isEmpty) {
      showSkyoreToast(context, 'No active students in this batch to export');
      return;
    }
    final m = state.selectedMonth;
    final lines = <String>[
      [
        'Student Name',
        'Class',
        'Parent Name',
        'Parent Phone',
        'Monthly Fee',
        'Fee Status',
      ].map(csvCell).join(','),
    ];
    for (final s in activeBatchStudents) {
      final p = state.getStudentParents(s).firstOrNull;
      final feeObj = state.fees.cast<FeeRecord?>().firstWhere(
            (f) =>
                f?.studentId == s.id &&
                f?.month == m &&
                f?.status != FeeStatus.voided,
            orElse: () => state.fees.cast<FeeRecord?>().firstWhere(
                  (f) =>
                      f?.studentId == s.id && f?.status != FeeStatus.voided,
                  orElse: () => null,
                ),
          );
      lines.add([
        s.name,
        s.grade,
        p?.name ?? '',
        p?.phone ?? s.phone,
        state.getStudentFee(s, batch),
        feeObj?.status.label ?? 'Pending',
      ].map(csvCell).join(','));
    }

    final slug = batch.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final fileName = 'skyore_students_${slug.isEmpty ? 'batch' : slug}.csv';
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsString('\uFEFF${lines.join('\r\n')}');
      await Share.shareXFiles([XFile(file.path)], text: '${batch.name} Students');
    } catch (_) {}
    if (context.mounted) {
      showSkyoreToast(
        context,
        'Exported ${activeBatchStudents.length} students from ${batch.name}',
        tone: SkyoreToastTone.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final id = (batchId?.isNotEmpty ?? false)
        ? batchId!
        : state.activeData.selectedBatchId;
    final batch = state.batches.cast<Batch?>().firstWhere(
          (b) => b?.id == id,
          orElse: () => state.batches.firstOrNull,
        );
    if (batch == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(SkyoreRoutes.adminBatches);
      });
      return const SizedBox.shrink();
    }

    final students =
        state.students.where((s) => s.batchId == batch.id).toList();
    final activeCount = state.batchStudentCount(batch);
    final batchTeachers = state.getBatchTeachers(batch.id);
    final teacherTag = batchTeachers.isNotEmpty
        ? ' · ${batchTeachers.map((t) => t.name).join(', ')}'
        : '';
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    SkyoreSpacing.screen,
                    SkyoreSpacing.xl,
                    SkyoreSpacing.screen,
                    SkyoreSpacing.md,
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
                              context.go(SkyoreRoutes.adminBatches);
                            }
                          },
                        ),
                        const SkyoreBrandRow(text: 'Skyore'),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Text(batch.name, style: textTheme.displayMedium),
                    const SizedBox(height: SkyoreSpacing.xs),
                    Text(
                      '${batch.schedule} · Pay by ${formatOrdinal(batch.dueDay.clamp(1, 28))}$teacherTag',
                      style: textTheme.bodyLarge?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context.push(
                              '${SkyoreRoutes.studentImport}?batchId=${Uri.encodeComponent(batch.id)}',
                            ),
                            icon: const Icon(Icons.upload_file, size: 20),
                            label: const Text('Import file'),
                          ),
                        ),
                        if (activeCount > 0) ...[
                          const SizedBox(width: SkyoreSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _exportBatchCsv(context, state, batch),
                              icon: const Icon(Icons.download, size: 20),
                              label: const Text('Export CSV'),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Text(
                      'Students ($activeCount)',
                      style: textTheme.titleMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    ScheduleCard(
                      child: students.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(SkyoreSpacing.lg),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.school_outlined,
                                    size: 28,
                                    color: SkyoreColors.onSurfaceMuted,
                                  ),
                                  const SizedBox(height: SkyoreSpacing.xs),
                                  Text(
                                    'No students in this batch',
                                    style: textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Use Add student below or Import file above to enrol students.',
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: SkyoreColors.onSurfaceMuted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              children: [
                                for (var i = 0; i < students.length; i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      color:
                                          SkyoreColors.slate.withOpacity(0.15),
                                    ),
                                  _BatchStudentRow(
                                    index: i,
                                    student: students[i],
                                    fee: state.getStudentFee(students[i], batch),
                                    onTap: () => context.push(
                                      '${SkyoreRoutes.studentDetail}?studentId=${Uri.encodeComponent(students[i].id)}',
                                    ),
                                    onEditDetails: () =>
                                        openEditStudentFeeDialog(
                                      context,
                                      state,
                                      students[i],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(
                  SkyoreSpacing.screen,
                  SkyoreSpacing.sm,
                  SkyoreSpacing.screen,
                  SkyoreSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: SkyoreColors.surface.withOpacity(0.92),
                  border: Border(
                    top: BorderSide(
                      color: SkyoreColors.slate.withOpacity(0.15),
                    ),
                  ),
                ),
                child: ElevatedButton.icon(
                  onPressed: () => context.push(
                    '${SkyoreRoutes.studentAddStep1}?batchId=${Uri.encodeComponent(batch.id)}',
                  ),
                  icon: const Icon(Icons.person_add, size: 20),
                  label: const Text('Add student'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BatchStudentRow extends StatelessWidget {
  const _BatchStudentRow({
    required this.index,
    required this.student,
    required this.fee,
    required this.onTap,
    required this.onEditDetails,
  });

  final int index;
  final Student student;
  final int fee;
  final VoidCallback onTap;
  final VoidCallback onEditDetails;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(SkyoreSpacing.md),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '${index + 1}'.padLeft(2, '0'),
                style: textTheme.labelSmall?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: SkyoreSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  Text(
                    '${student.grade} · ${fmtINR(fee)}/mo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: SkyoreColors.onSurfaceMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            ActionPill(
              icon: Icons.edit_outlined,
              label: 'Edit details',
              onTap: onEditDetails,
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: SkyoreColors.onSurfaceMuted,
            ),
          ],
        ),
      ),
    );
  }
}
