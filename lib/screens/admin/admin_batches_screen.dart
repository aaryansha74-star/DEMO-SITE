import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class AdminBatchesScreen extends StatefulWidget {
  const AdminBatchesScreen({super.key});

  @override
  State<AdminBatchesScreen> createState() => _AdminBatchesScreenState();
}

class _AdminBatchesScreenState extends State<AdminBatchesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;

    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? state.batches
        : state.batches.where((b) {
            final teacher = state.teachers.cast<TeacherAccount?>().firstWhere(
                  (t) => t!.batchIds.contains(b.id),
                  orElse: () => null,
                );
            return b.name.toLowerCase().contains(q) ||
                b.schedule.toLowerCase().contains(q) ||
                (teacher?.name.toLowerCase().contains(q) ?? false);
          }).toList();

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header matching Batches.html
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
                    Text('Batches', style: textTheme.headlineLarge),
                    ElevatedButton.icon(
                      onPressed: () => context.push(SkyoreRoutes.batchCreate),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: SkyoreSpacing.md,
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text('Create batch'),
                    ),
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
                    SearchFilterBar(
                      controller: _searchCtrl,
                      hintText: 'Search by batch name or teacher',
                      onChanged: (v) => setState(() => _query = v),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    if (state.batches.isEmpty)
                      EmptyStateCard(
                        icon: Icons.layers_outlined,
                        pillIcon: true,
                        title: 'No batches yet',
                        subtitle:
                            'Create your first tuition batch to assign teachers, students, and fees.',
                        actionLabel: '+ Create first batch',
                        onAction: () => context.push(SkyoreRoutes.batchCreate),
                      )
                    else if (filtered.isEmpty)
                      const EmptyStateCard(
                        icon: Icons.search_off,
                        title: 'No matching batches',
                        subtitle: 'Try a different batch name or teacher.',
                      )
                    else
                      for (final b in filtered) ...[
                        _BatchCard(
                          batch: b,
                          studentCount: state.batchStudentCount(b),
                          onTap: () => context.push(
                            '${SkyoreRoutes.batchDetail}?batchId=${Uri.encodeComponent(b.id)}',
                          ),
                          onEdit: () => context.push(
                            '${SkyoreRoutes.batchCreate}?batchId=${Uri.encodeComponent(b.id)}',
                          ),
                          onClose: () =>
                              openCloseBatchDialog(context, state, b),
                        ),
                        const SizedBox(height: SkyoreSpacing.md),
                      ],
                  ],
                ),
              ),
              const AdminTabBar(currentIndex: 2),
            ],
          ),
        ),
      ),
    );
  }
}

class _BatchCard extends StatelessWidget {
  const _BatchCard({
    required this.batch,
    required this.studentCount,
    required this.onTap,
    required this.onEdit,
    required this.onClose,
  });

  final Batch batch;
  final int studentCount;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ScheduleCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  batch.name,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    height: 24 / 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                ScheduleMetaRow(schedule: batch.schedule),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: SkyoreColors.slate.withOpacity(0.15)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionPill(
                icon: Icons.edit_outlined,
                label: 'Edit',
                onTap: onEdit,
              ),
              ActionPill(
                icon: Icons.archive_outlined,
                label: 'Close batch',
                onTap: onClose,
              ),
              CountPill(
                label:
                    '$studentCount ${studentCount == 1 ? 'student' : 'students'}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
