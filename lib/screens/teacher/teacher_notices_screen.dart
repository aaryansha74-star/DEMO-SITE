import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class TeacherNoticesScreen extends StatefulWidget {
  const TeacherNoticesScreen({super.key});

  @override
  State<TeacherNoticesScreen> createState() => _TeacherNoticesScreenState();
}

class _TeacherNoticesScreenState extends State<TeacherNoticesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _typeFilter = 'All';
  String _batchFilter = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openFilterSheet(
    AppState state,
    List<Batch> tBatches,
    List<ClassroomUpdate> allUpdates,
  ) {
    var tmpType = _typeFilter;
    var tmpBatch = _batchFilter;
    const types = ['All', 'Homework', 'Notice', 'Material', 'Feedback'];

    int countPreview() => allUpdates.where((u) {
          if (tmpType != 'All' && u.type != tmpType) return false;
          if (tmpBatch != 'All' && u.batchId != tmpBatch) return false;
          return true;
        }).length;

    openSkyoreSheet(
      context,
      title: 'Filter Updates',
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
                for (final tp in types)
                  ChoiceChip(
                    label: Text(
                      '$tp (${tp == 'All' ? allUpdates.length : allUpdates.where((u) => u.type == tp).length})',
                    ),
                    selected: tmpType == tp,
                    selectedColor: SkyoreColors.primary,
                    labelStyle: TextStyle(
                      color: tmpType == tp
                          ? Colors.white
                          : SkyoreColors.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setSheetState(() => tmpType = tp),
                  ),
              ],
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text(
              'Batch',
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
                ChoiceChip(
                  label: const Text('All batches'),
                  selected: tmpBatch == 'All',
                  selectedColor: SkyoreColors.primary,
                  labelStyle: TextStyle(
                    color: tmpBatch == 'All'
                        ? Colors.white
                        : SkyoreColors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setSheetState(() => tmpBatch = 'All'),
                ),
                for (final b in tBatches)
                  ChoiceChip(
                    label: Text(b.name),
                    selected: tmpBatch == b.id,
                    selectedColor: SkyoreColors.primary,
                    labelStyle: TextStyle(
                      color: tmpBatch == b.id
                          ? Colors.white
                          : SkyoreColors.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setSheetState(() => tmpBatch = b.id),
                  ),
              ],
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Row(
              children: [
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _typeFilter = 'All';
                      _batchFilter = 'All';
                    });
                  },
                  child: const Text('Reset'),
                ),
                const SizedBox(width: SkyoreSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _typeFilter = tmpType;
                        _batchFilter = tmpBatch;
                      });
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
    final teacher = state.teachers.cast<TeacherAccount?>().firstWhere(
          (t) => t?.id == state.session.teacherId,
          orElse: () => state.teachers.firstOrNull,
        );
    final tBatches = state.getTeacherBatches(teacher);
    final tBatchIds = tBatches.map((b) => b.id).toSet();
    final q = _query.trim().toLowerCase();

    final allTeacherUpdates = teacher != null
        ? state.classroomUpdates.where((u) {
            if (!(u.teacherId == teacher.id || tBatchIds.contains(u.batchId))) {
              return false;
            }
            if (q.isEmpty) return true;
            final b = state.batches.cast<Batch?>().firstWhere(
                  (x) => x?.id == u.batchId,
                  orElse: () => null,
                );
            final stu = u.studentId.isNotEmpty
                ? state.students.cast<Student?>().firstWhere(
                      (s) => s?.id == u.studentId,
                      orElse: () => null,
                    )
                : null;
            return u.title.toLowerCase().contains(q) ||
                u.body.toLowerCase().contains(q) ||
                (stu?.name.toLowerCase().contains(q) ?? false) ||
                (b?.name.toLowerCase().contains(q) ?? false);
          }).toList()
        : const <ClassroomUpdate>[];

    final shown = allTeacherUpdates.where((u) {
      if (_batchFilter != 'All' && u.batchId != _batchFilter) return false;
      if (_typeFilter != 'All' && u.type != _typeFilter) return false;
      return true;
    }).toList();

    final activeCount =
        (_typeFilter != 'All' ? 1 : 0) + (_batchFilter != 'All' ? 1 : 0);

    void openNewPost() {
      if (teacher == null) {
        showSkyoreToast(
          context,
          'Ask your administrator to add your teacher account first',
        );
        return;
      }
      openTeacherComposerSheet(
        context,
        state,
        teacher,
        defaultType: _typeFilter == 'All' ? 'Homework' : _typeFilter,
      );
    }

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header matching TeacherNotices.html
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Classroom hub',
                            style: textTheme.labelSmall?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                            ),
                          ),
                          Text(
                            'Notices & Homework',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.headlineMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: SkyoreSpacing.sm),
                    ElevatedButton.icon(
                      onPressed: openNewPost,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: SkyoreSpacing.md,
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('New post'),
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
                      hintText: 'Search notice, homework, or student',
                      onChanged: (v) => setState(() => _query = v),
                      filterLabel:
                          activeCount > 0 ? 'Filter ($activeCount)' : 'Filter',
                      onFilterTap: () =>
                          _openFilterSheet(state, tBatches, allTeacherUpdates),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    if (shown.isEmpty)
                      EmptyStateCard(
                        icon: Icons.campaign_outlined,
                        title: 'No posts yet',
                        subtitle:
                            'Share homework, notices, study material, or student feedback.',
                        actionLabel: '+ New post',
                        onAction: openNewPost,
                      )
                    else
                      for (final u in shown) ...[
                        _TeacherNoticeCard(
                          update: u,
                          batchName: state.batches
                                  .cast<Batch?>()
                                  .firstWhere(
                                    (b) => b?.id == u.batchId,
                                    orElse: () => null,
                                  )
                                  ?.name ??
                              'Batch',
                          studentName: u.studentId.isNotEmpty
                              ? state.students
                                  .cast<Student?>()
                                  .firstWhere(
                                    (s) => s?.id == u.studentId,
                                    orElse: () => null,
                                  )
                                  ?.name
                              : null,
                          onEdit: teacher == null
                              ? null
                              : () => openTeacherComposerSheet(
                                    context,
                                    state,
                                    teacher,
                                    editPost: u,
                                  ),
                          onDelete: () async {
                            await state.deleteClassroomUpdate(u.id);
                            if (context.mounted) {
                              showSkyoreToast(context, 'Post deleted');
                            }
                          },
                        ),
                        const SizedBox(height: SkyoreSpacing.sm),
                      ],
                  ],
                ),
              ),
              const TeacherTabBar(currentIndex: 1),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeacherNoticeCard extends StatelessWidget {
  const _TeacherNoticeCard({
    required this.update,
    required this.batchName,
    this.studentName,
    this.onEdit,
    required this.onDelete,
  });

  final ClassroomUpdate update;
  final String batchName;
  final String? studentName;
  final VoidCallback? onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ScheduleCard(
      padding: const EdgeInsets.all(SkyoreSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatusBadge(label: update.type),
              Text(
                update.createdAt,
                style: textTheme.bodyMedium?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: SkyoreSpacing.xs),
          Text(update.title, style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            update.body,
            style: textTheme.bodyLarge?.copyWith(
              color: SkyoreColors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: SkyoreSpacing.sm),
          Divider(height: 1, color: SkyoreColors.slate.withOpacity(0.12)),
          const SizedBox(height: SkyoreSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$batchName${studentName != null ? ' · $studentName' : ''} · ${update.dueOrLink}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: SkyoreColors.onSurfaceMuted,
                  ),
                ),
              ),
              const SizedBox(width: SkyoreSpacing.xs),
              if (onEdit != null) ...[
                ActionPill(
                  icon: Icons.edit_outlined,
                  label: 'Edit',
                  onTap: onEdit!,
                ),
                const SizedBox(width: SkyoreSpacing.xs),
              ],
              ActionPill(
                icon: Icons.delete_outline,
                label: 'Delete',
                danger: true,
                onTap: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
