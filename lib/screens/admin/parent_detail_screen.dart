import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../services/payment_launcher.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/skyore_widgets.dart';

class ParentDetailScreen extends StatelessWidget {
  const ParentDetailScreen({super.key, this.parentId});
  final String? parentId;

  Future<void> _openEditDetails(
    BuildContext context,
    AppState state,
    ParentAccount parent,
  ) async {
    final nameCtrl = TextEditingController(text: parent.name);
    final phoneCtrl = TextEditingController(
      text: parent.phone.replaceAll(RegExp(r'\D'), ''),
    );
    final emailCtrl = TextEditingController(text: parent.email);

    await openSkyoreDialogCard(
      context,
      title: 'Edit parent details',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Parent name', style: Theme.of(ctx).textTheme.labelSmall),
          const SizedBox(height: SkyoreSpacing.xs),
          TextField(controller: nameCtrl),
          const SizedBox(height: SkyoreSpacing.md),
          Text('Phone', style: Theme.of(ctx).textTheme.labelSmall),
          const SizedBox(height: SkyoreSpacing.xs),
          TextField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: SkyoreSpacing.md),
          Text('Email', style: Theme.of(ctx).textTheme.labelSmall),
          const SizedBox(height: SkyoreSpacing.xs),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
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
                child: ElevatedButton(
                  onPressed: () async {
                    final digits =
                        phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
                    final last10 = digits.length >= 10
                        ? digits.substring(digits.length - 10)
                        : digits;
                    if (nameCtrl.text.trim().isEmpty || last10.length < 10) {
                      showSkyoreToast(
                        ctx,
                        'Enter a valid name and 10-digit phone number',
                        tone: SkyoreToastTone.error,
                      );
                      return;
                    }
                    await state.updateParentDetails(
                      parent: parent,
                      name: nameCtrl.text.trim(),
                      phoneDigits: last10,
                      email: emailCtrl.text.trim(),
                    );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      showSkyoreToast(
                        context,
                        'Parent details updated',
                        tone: SkyoreToastTone.success,
                      );
                    }
                  },
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openLinkChildDialog(
    BuildContext context,
    AppState state,
    ParentAccount parent,
    List<Student> currentKids,
  ) async {
    final linkedIds = currentKids.map((k) => k.id).toSet();
    final available = state.activeStudents
        .where((s) => !linkedIds.contains(s.id))
        .toList();
    final searchCtrl = TextEditingController();
    var query = '';

    await openSkyoreDialogCard(
      context,
      title: 'Link child',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final matches = available
              .where((s) =>
                  query.isEmpty ||
                  s.name.toLowerCase().contains(query.toLowerCase()) ||
                  s.grade.toLowerCase().contains(query.toLowerCase()))
              .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: searchCtrl,
                decoration: const InputDecoration(
                  hintText: 'Search student by name or grade...',
                ),
                onChanged: (v) => setDlgState(() => query = v.trim()),
              ),
              const SizedBox(height: SkyoreSpacing.sm),
              if (matches.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(SkyoreSpacing.md),
                  child: Text(
                    available.isNotEmpty
                        ? 'No matching students'
                        : 'All active students are already linked',
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          color: SkyoreColors.onSurfaceMuted,
                        ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: matches.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: SkyoreSpacing.xs),
                    itemBuilder: (_, idx) {
                      final s = matches[idx];
                      final b = state.batches.cast<Batch?>().firstWhere(
                            (x) => x?.id == s.batchId,
                            orElse: () => null,
                          );
                      return OutlinedButton(
                        onPressed: () async {
                          await state.linkParentToStudent(s, parent.id);
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            showSkyoreToast(
                              context,
                              'Linked ${s.name}',
                              tone: SkyoreToastTone.success,
                            );
                          }
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.name),
                                  Text(
                                    '${s.grade} · ${b?.name ?? 'No batch'}',
                                    style: Theme.of(ctx)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: SkyoreColors.onSurfaceMuted,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.add, size: 18),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: SkyoreSpacing.sm),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final id = (parentId?.isNotEmpty ?? false)
        ? parentId!
        : state.activeData.selectedParentId;
    final parent = state.parents.cast<ParentAccount?>().firstWhere(
          (p) => p?.id == id,
          orElse: () => state.parents.firstOrNull,
        );
    if (parent == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(SkyoreRoutes.adminParents);
      });
      return const SizedBox.shrink();
    }

    final kids = state.students
        .where((s) => s.effectiveParentIds.contains(parent.id))
        .toList();
    final batchesById = {for (final b in state.batches) b.id: b};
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
                          context.go(SkyoreRoutes.adminParents);
                        }
                      },
                      icon: const Icon(Icons.arrow_back, size: 24),
                    ),
                    Expanded(
                      child: Text(
                        parent.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(width: SkyoreSpacing.sm),
                    StatusBadge(label: parent.status),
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
                    // Info Card
                    ScheduleCard(
                      padding: const EdgeInsets.all(SkyoreSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _InfoLine(label: 'Name', value: parent.name),
                          const SizedBox(height: SkyoreSpacing.sm),
                          _InfoLine(label: 'Phone', value: parent.phone),
                          const SizedBox(height: SkyoreSpacing.sm),
                          _InfoLine(
                            label: 'Email',
                            value: parent.email.isNotEmpty ? parent.email : '—',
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
                              onTap: () =>
                                  _openEditDetails(context, state, parent),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),

                    // Children Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Children (${kids.length})',
                          style: textTheme.titleMedium,
                        ),
                        ActionPill(
                          icon: Icons.add,
                          label: 'Link child',
                          onTap: () => _openLinkChildDialog(
                            context,
                            state,
                            parent,
                            kids,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    if (kids.isEmpty)
                      ScheduleCard(
                        padding: const EdgeInsets.all(SkyoreSpacing.md),
                        child: Text(
                          'No children linked.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: SkyoreColors.onSurfaceMuted,
                          ),
                        ),
                      )
                    else
                      for (final k in kids) ...[
                        ScheduleCard(
                          padding: const EdgeInsets.all(SkyoreSpacing.md),
                          onTap: () => context.push(
                            '${SkyoreRoutes.studentDetail}?studentId=${Uri.encodeComponent(k.id)}',
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(k.name, style: textTheme.titleMedium),
                                    Text(
                                      '${k.grade} · ${batchesById[k.batchId]?.name ?? 'No batch'}',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: SkyoreColors.onSurfaceMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                color: SkyoreColors.onSurfaceMuted,
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                onPressed: () => openSkyoreDialogCard(
                                  context,
                                  title: 'Unlink ${k.name}?',
                                  builder: (ctx) => Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        'Remove the link between ${k.name} and ${parent.name}? The student record will not be deleted.',
                                        style: Theme.of(ctx)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color:
                                                  SkyoreColors.onSurfaceMuted,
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
                                          const SizedBox(
                                            width: SkyoreSpacing.sm,
                                          ),
                                          Expanded(
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    SkyoreColors.statusOverdue,
                                              ),
                                              onPressed: () async {
                                                await state
                                                    .unlinkParentFromStudent(
                                                  k,
                                                  parent.id,
                                                );
                                                if (ctx.mounted) {
                                                  Navigator.pop(ctx);
                                                  showSkyoreToast(
                                                    context,
                                                    'Unlinked ${k.name}',
                                                  );
                                                }
                                              },
                                              child: const Text('Unlink'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                icon: const Icon(Icons.close, size: 18),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SkyoreSpacing.sm),
                      ],
                    const SizedBox(height: SkyoreSpacing.sm),

                    // Access Code Section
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
                            parent.accessCode.isNotEmpty
                                ? parent.accessCode
                                : 'SKY-0000',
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
                                      ClipboardData(text: parent.accessCode),
                                    );
                                    if (context.mounted) {
                                      showSkyoreToast(
                                        context,
                                        'Copied ${parent.accessCode}',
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
                                  onPressed: () => openSkyoreDialogCard(
                                    context,
                                    title: 'Confirm reset access?',
                                    builder: (ctx) => Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          'This will sign ${parent.name} out and issue a new one-time access code.',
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
                                              child: ElevatedButton(
                                                onPressed: () async {
                                                  final code = await state
                                                      .resetParentAccessCode(
                                                    parent,
                                                  );
                                                  if (ctx.mounted) {
                                                    Navigator.pop(ctx);
                                                    showSkyoreToast(
                                                      context,
                                                      'New code generated: $code',
                                                    );
                                                  }
                                                },
                                                child:
                                                    const Text('Reset access'),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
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

                    // Parent Status Actions
                    ScheduleCard(
                      padding: const EdgeInsets.all(SkyoreSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Parent status', style: textTheme.titleMedium),
                          const SizedBox(height: SkyoreSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    if (parent.archived) {
                                      await state.restoreParents({parent.id});
                                      if (context.mounted) {
                                        showSkyoreToast(
                                          context,
                                          'Restored ${parent.name}',
                                        );
                                      }
                                    } else {
                                      await state.archiveParents({parent.id});
                                      if (context.mounted) {
                                        showSkyoreToast(
                                          context,
                                          'Archived ${parent.name}',
                                        );
                                        context.go(SkyoreRoutes.adminParents);
                                      }
                                    }
                                  },
                                  icon: Icon(
                                    parent.archived
                                        ? Icons.unarchive_outlined
                                        : Icons.archive_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    parent.archived ? 'Restore' : 'Archive',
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
                                    title: 'Remove parent?',
                                    builder: (ctx) => Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          'Remove ${parent.name}? Their login access will be deleted and they will be unlinked from any students. Existing payment records are kept.',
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
                                                  await state
                                                      .deleteParentsPermanently(
                                                    {parent.id},
                                                  );
                                                  if (ctx.mounted) {
                                                    Navigator.pop(ctx);
                                                    context.go(
                                                      SkyoreRoutes.adminParents,
                                                    );
                                                  }
                                                },
                                                child:
                                                    const Text('Remove parent'),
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
              // Sticky Bottom Message Parent CTA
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
                      final student = kids.firstOrNull;
                      final fee = student != null
                          ? state.fees.cast<FeeRecord?>().firstWhere(
                                (f) =>
                                    f?.studentId == student.id &&
                                    f?.status != FeeStatus.voided &&
                                    f?.status != FeeStatus.paid,
                                orElse: () => null,
                              )
                          : null;
                      final duePart = fee != null
                          ? " regarding ${student!.name}'s ${fee.month} fee (${fmtINR((fee.amount - fee.paid).clamp(0, fee.amount))} due)"
                          : (student != null
                              ? ' regarding ${student.name}'
                              : '');
                      final text =
                          'Namaste ${parent.name}, this is ${state.institutionName}$duePart.';
                      await PaymentLauncher.openWhatsApp(
                        phone: parent.phone,
                        message: text,
                      );
                      if (context.mounted) {
                        showSkyoreToast(
                          context,
                          'WhatsApp ready for ${parent.name} (${parent.phone})',
                          tone: SkyoreToastTone.success,
                        );
                      }
                    },
                    icon: const Icon(Icons.chat_outlined, size: 20),
                    label: const Text('Message parent'),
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

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});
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
