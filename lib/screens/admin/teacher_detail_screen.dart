import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../services/payment_launcher.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class TeacherDetailScreen extends StatelessWidget {
  const TeacherDetailScreen({super.key, this.teacherId});
  final String? teacherId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final id = (teacherId?.isNotEmpty ?? false)
        ? teacherId!
        : state.activeData.selectedTeacherId;
    final teacher = state.teachers.cast<TeacherAccount?>().firstWhere(
          (t) => t?.id == id,
          orElse: () => state.teachers.firstOrNull,
        );
    if (teacher == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(SkyoreRoutes.adminTeachers);
      });
      return const SizedBox.shrink();
    }

    final tBatches = state.getTeacherBatches(teacher);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header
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
                    IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(SkyoreRoutes.adminTeachers);
                        }
                      },
                      icon: const Icon(Icons.arrow_back, size: 24),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            teacher.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.headlineMedium,
                          ),
                          Text(
                            'Teacher · ${teacher.phone}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: SkyoreSpacing.sm),
                    StatusBadge(label: teacher.status),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SkyoreSpacing.screen,
                    vertical: SkyoreSpacing.md,
                  ),
                  children: [
                    ScheduleCard(
                      padding: const EdgeInsets.all(SkyoreSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _TeacherInfoRow(label: 'Phone', value: teacher.phone),
                          const SizedBox(height: SkyoreSpacing.sm),
                          _TeacherInfoRow(label: 'Email', value: teacher.email),
                          const SizedBox(height: SkyoreSpacing.sm),
                          _TeacherInfoRow(
                            label: 'Username',
                            value: teacher.username,
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          Divider(
                            height: 1,
                            color: SkyoreColors.slate.withOpacity(0.15),
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: ActionPill(
                              icon: Icons.edit_outlined,
                              label: 'Edit details',
                              onTap: () => openAddTeacherDialog(
                                context,
                                state,
                                teacher: teacher,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Assigned batches (${tBatches.length})',
                          style: textTheme.titleMedium,
                        ),
                        ActionPill(
                          icon: Icons.edit_outlined,
                          label: 'Edit batches',
                          onTap: () => openAddTeacherDialog(
                            context,
                            state,
                            teacher: teacher,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    for (final b in tBatches) ...[
                      ScheduleCard(
                        padding: const EdgeInsets.all(SkyoreSpacing.md),
                        onTap: () => context.push(
                          '${SkyoreRoutes.batchDetail}?batchId=${Uri.encodeComponent(b.id)}',
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(b.name, style: textTheme.titleMedium),
                                  Text(
                                    b.schedule,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: SkyoreColors.onSurfaceMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CountPill(
                              label:
                                  '${state.batchStudentCount(b)} students',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: SkyoreSpacing.sm),
                    ],

                    // Access Code
                    ScheduleCard(
                      padding: const EdgeInsets.all(SkyoreSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Access code',
                            style: textTheme.bodyMedium?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            teacher.accessCode,
                            style: textTheme.titleMedium?.copyWith(
                              letterSpacing: 0.8,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: teacher.accessCode),
                                    );
                                    if (context.mounted) {
                                      showSkyoreToast(
                                        context,
                                        'Copied ${teacher.accessCode}',
                                        tone: SkyoreToastTone.success,
                                      );
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.content_copy,
                                    size: 18,
                                  ),
                                  label: const Text('Copy code'),
                                ),
                              ),
                              const SizedBox(width: SkyoreSpacing.sm),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final code = await state
                                        .resetTeacherAccessCode(teacher);
                                    if (context.mounted) {
                                      showSkyoreToast(
                                        context,
                                        'New code generated: $code',
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.refresh, size: 18),
                                  label: const Text('Reset access'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),

                    // Teacher Status Card
                    ScheduleCard(
                      padding: const EdgeInsets.all(SkyoreSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Teacher status', style: textTheme.titleMedium),
                          const SizedBox(height: SkyoreSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final wasArchived = teacher.archived;
                                    await state.toggleArchiveTeacher(teacher);
                                    if (context.mounted) {
                                      showSkyoreToast(
                                        context,
                                        wasArchived
                                            ? 'Restored ${teacher.name}'
                                            : 'Archived ${teacher.name}',
                                      );
                                      if (!wasArchived) {
                                        context.go(SkyoreRoutes.adminTeachers);
                                      }
                                    }
                                  },
                                  icon: Icon(
                                    teacher.archived
                                        ? Icons.unarchive_outlined
                                        : Icons.archive_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    teacher.archived ? 'Restore' : 'Archive',
                                  ),
                                ),
                              ),
                              const SizedBox(width: SkyoreSpacing.sm),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: SkyoreColors.statusOverdue
                                        .withOpacity(0.10),
                                    foregroundColor:
                                        SkyoreColors.statusOverdue,
                                    side: BorderSide(
                                      color: SkyoreColors.statusOverdue
                                          .withOpacity(0.25),
                                    ),
                                  ),
                                  onPressed: () => openSkyoreDialogCard(
                                    context,
                                    title: 'Remove teacher?',
                                    builder: (ctx) => Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          'Remove ${teacher.name} from ${state.institutionName}?',
                                          style: Theme.of(ctx)
                                              .textTheme
                                              .bodyLarge
                                              ?.copyWith(
                                                color:
                                                    SkyoreColors.onSurfaceMuted,
                                              ),
                                        ),
                                        const SizedBox(
                                          height: SkyoreSpacing.md,
                                        ),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx),
                                                child: const Text('Cancel'),
                                              ),
                                            ),
                                            const SizedBox(
                                              width: SkyoreSpacing.sm,
                                            ),
                                            Expanded(
                                              child: OutlinedButton(
                                                style: OutlinedButton.styleFrom(
                                                  backgroundColor: SkyoreColors
                                                      .statusOverdue
                                                      .withOpacity(0.15),
                                                  foregroundColor: SkyoreColors
                                                      .statusOverdue,
                                                ),
                                                onPressed: () async {
                                                  await state.removeTeacher(
                                                    teacher.id,
                                                  );
                                                  if (ctx.mounted) {
                                                    Navigator.pop(ctx);
                                                    showSkyoreToast(
                                                      context,
                                                      'Removed ${teacher.name}',
                                                    );
                                                    context.go(
                                                      SkyoreRoutes
                                                          .adminTeachers,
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
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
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
              SafeArea(
                top: false,
                child: Container(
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
                    onPressed: () async {
                      final msg =
                          'Hi ${teacher.name}, your Skyore teacher access code is ${teacher.accessCode}. Log in with username "${teacher.username}".';
                      await PaymentLauncher.openWhatsApp(
                        phone: teacher.phone,
                        message: msg,
                      );
                    },
                    icon: const Icon(Icons.chat_outlined, size: 20),
                    label: const Text('Message teacher'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeacherInfoRow extends StatelessWidget {
  const _TeacherInfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: SkyoreColors.onSurfaceMuted,
          ),
        ),
        const SizedBox(width: SkyoreSpacing.md),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }
}
