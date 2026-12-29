import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  void _openFilterSheet(
    AppState state,
    List<Batch> tBatches,
    List<ClassroomUpdate> allRecentPool,
  ) {
    var tmpType = state.teacherRecentTypeFilter;
    var tmpBatch = state.teacherRecentBatchFilter;
    const types = ['All', 'Homework', 'Notice', 'Material', 'Feedback'];

    int countPreview() => allRecentPool.where((u) {
          if (tmpType != 'All' && u.type != tmpType) return false;
          if (tmpBatch != 'All' && u.batchId != tmpBatch) return false;
          return true;
        }).length;

    openSkyoreSheet(
      context,
      title: 'Filter Recent Updates',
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
                      '$tp (${tp == 'All' ? allRecentPool.length : allRecentPool.where((u) => u.type == tp).length})',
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
                      state.teacherRecentTypeFilter = 'All';
                      state.teacherRecentBatchFilter = 'All';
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
                        state.teacherRecentTypeFilter = tmpType;
                        state.teacherRecentBatchFilter = tmpBatch;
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
    final tIds = tBatches.map((b) => b.id).toSet();

    void openComposer({String defaultType = 'Homework', String defaultBatchId = ''}) {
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
        defaultType: defaultType,
        defaultBatchId: defaultBatchId,
      );
    }

    final allRecentPool = teacher != null
        ? state.classroomUpdates
            .where((u) => u.teacherId == teacher.id || tIds.contains(u.batchId))
            .toList()
        : const <ClassroomUpdate>[];
    final recent = allRecentPool.where((u) {
      if (state.teacherRecentTypeFilter != 'All' &&
          u.type != state.teacherRecentTypeFilter) {
        return false;
      }
      if (state.teacherRecentBatchFilter != 'All' &&
          u.batchId != state.teacherRecentBatchFilter) {
        return false;
      }
      return true;
    }).take(4).toList();

    final activeCount = (state.teacherRecentTypeFilter != 'All' ? 1 : 0) +
        (state.teacherRecentBatchFilter != 'All' ? 1 : 0);

    const quickActions = [
      ('Homework', Icons.assignment_outlined, 'Assign tasks'),
      ('Notice', Icons.campaign_outlined, 'Announce updates'),
      ('Material', Icons.menu_book_outlined, 'Share notes'),
      ('Feedback', Icons.rate_review_outlined, 'Student remarks'),
    ];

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
                    // Header matching TeacherHome.html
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
                                SkyoreBrandRow(
                                  text: 'SKYORE · ${state.institutionName}',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  teacher?.name ?? 'Teacher Name',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.headlineMedium,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: SkyoreSpacing.sm),
                          GestureDetector(
                            onTap: () => context.go(SkyoreRoutes.teacherAccount),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: SkyoreColors.primary,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                teacher != null ? initials(teacher.name) : 'TN',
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
                          // Your batches
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Your batches', style: textTheme.titleMedium),
                              Text(
                                '${tBatches.length} ${tBatches.length == 1 ? 'batch' : 'batches'}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: SkyoreColors.onSurfaceMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          if (tBatches.isEmpty)
                            ScheduleCard(
                              padding: const EdgeInsets.all(SkyoreSpacing.md),
                              child: Text(
                                'No batches assigned yet — Ask your administrator to link you to a batch.',
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: SkyoreColors.onSurfaceMuted,
                                ),
                              ),
                            )
                          else
                            for (final b in tBatches) ...[
                              ScheduleCard(
                                padding: const EdgeInsets.all(SkyoreSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            b.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.titleMedium,
                                          ),
                                        ),
                                        const SizedBox(width: SkyoreSpacing.sm),
                                        CountPill(
                                          label:
                                              '${state.batchStudentCount(b)} students',
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: SkyoreSpacing.sm),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ScheduleMetaRow(
                                            schedule: b.schedule,
                                          ),
                                        ),
                                        const SizedBox(width: SkyoreSpacing.sm),
                                        ActionPill(
                                          label: '+ Post update',
                                          onTap: () => openComposer(
                                            defaultBatchId: b.id,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                            ],
                          const SizedBox(height: SkyoreSpacing.md),

                          // Quick Actions 2x2 Grid
                          Text('Quick actions', style: textTheme.titleMedium),
                          const SizedBox(height: SkyoreSpacing.sm),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: SkyoreSpacing.sm,
                            crossAxisSpacing: SkyoreSpacing.sm,
                            childAspectRatio: 1.35,
                            children: [
                              for (final qa in quickActions)
                                ScheduleCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  onTap: () => openComposer(defaultType: qa.$1),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: SkyoreColors.tabActivePill,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          qa.$2,
                                          size: 20,
                                          color: SkyoreColors.tabActivePillText,
                                        ),
                                      ),
                                      Text(qa.$1, style: textTheme.titleMedium),
                                      Text(
                                        qa.$3,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: SkyoreColors.onSurfaceMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.lg),

                          // Recent Updates
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Recent updates',
                                  style: textTheme.titleMedium,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _openFilterSheet(
                                  state,
                                  tBatches,
                                  allRecentPool,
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
                                  activeCount > 0
                                      ? 'Filter ($activeCount)'
                                      : 'Filter',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: SkyoreSpacing.xs),
                              OutlinedButton(
                                onPressed: () =>
                                    context.go(SkyoreRoutes.teacherNotices),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 36),
                                  backgroundColor: SkyoreColors.surfaceContainer,
                                  foregroundColor: SkyoreColors.link,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                child: const Text(
                                  'View all',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          if (recent.isEmpty)
                            EmptyStateCard(
                              icon: Icons.campaign_outlined,
                              title: 'No updates posted yet',
                              subtitle:
                                  'Share homework, notices, study materials, or feedback.',
                              actionLabel: '+ Post first update',
                              onAction: () => openComposer(),
                            )
                          else
                            for (final u in recent) ...[
                              _TeacherRecentCard(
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
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                            ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const TeacherTabBar(currentIndex: 0),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeacherRecentCard extends StatelessWidget {
  const _TeacherRecentCard({
    required this.update,
    required this.batchName,
    this.studentName,
  });

  final ClassroomUpdate update;
  final String batchName;
  final String? studentName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ScheduleCard(
      padding: const EdgeInsets.all(SkyoreSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          const SizedBox(height: 2),
          Text(
            '$batchName${studentName != null ? ' · $studentName' : ''} · ${update.dueOrLink}',
            style: textTheme.bodyMedium?.copyWith(
              color: SkyoreColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}
