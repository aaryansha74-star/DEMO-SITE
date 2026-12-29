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

class ParentFeedbackScreen extends StatefulWidget {
  const ParentFeedbackScreen({super.key});

  @override
  State<ParentFeedbackScreen> createState() => _ParentFeedbackScreenState();
}

class _ParentFeedbackScreenState extends State<ParentFeedbackScreen> {
  final _searchCtrl = TextEditingController();
  String _fbFilter = 'All'; // 'All' | 'Personal' | 'Batch'
  String _fbSearch = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openFilterSheet(
    List<(String key, String label)> opts,
  ) {
    openSkyoreSheet(
      context,
      title: 'Filter Feedback',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Remark scope',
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
              for (final o in opts)
                ChoiceChip(
                  label: Text(o.$2),
                  selected: _fbFilter == o.$1,
                  selectedColor: SkyoreColors.primary,
                  labelStyle: TextStyle(
                    color: _fbFilter == o.$1
                        ? Colors.white
                        : SkyoreColors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    Navigator.pop(ctx);
                    setState(() => _fbFilter = o.$1);
                  },
                ),
            ],
          ),
        ],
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

    final allFeedback = child != null
        ? state.classroomUpdates
            .where((u) =>
                u.type == 'Feedback' &&
                u.batchId == child.batchId &&
                (u.studentId.isEmpty || u.studentId == child.id))
            .toList()
        : const <ClassroomUpdate>[];
    final personalFeedback =
        allFeedback.where((u) => u.studentId.isNotEmpty).toList();
    final batchFeedback =
        allFeedback.where((u) => u.studentId.isEmpty).toList();
    final firstName =
        (child?.name ?? 'Student').trim().split(RegExp(r'\s+')).first;

    final opts = [
      ('All', 'All (${allFeedback.length})'),
      ('Personal', 'For $firstName (${personalFeedback.length})'),
      ('Batch', 'Batch (${batchFeedback.length})'),
    ];

    final scopeFiltered = _fbFilter == 'Personal'
        ? personalFeedback
        : (_fbFilter == 'Batch' ? batchFeedback : allFeedback);
    final q = _fbSearch.trim().toLowerCase();
    final shown = q.isEmpty
        ? scopeFiltered
        : scopeFiltered.where((u) {
            final tObj = state.teachers.cast<TeacherAccount?>().firstWhere(
                  (t) => t?.id == u.teacherId,
                  orElse: () => null,
                );
            return u.title.toLowerCase().contains(q) ||
                u.body.toLowerCase().contains(q) ||
                u.dueOrLink.toLowerCase().contains(q) ||
                (tObj?.name.toLowerCase().contains(q) ?? false);
          }).toList();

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
                    // Header with Child Switcher matching ParentFeedback.html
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
                                const SizedBox(height: SkyoreSpacing.xs),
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
                                    backgroundColor:
                                        SkyoreColors.surfaceContainer,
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
                              ],
                            ),
                          ),
                          const SizedBox(width: SkyoreSpacing.sm),
                          GestureDetector(
                            onTap: () => context.go(SkyoreRoutes.parentAccount),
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
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SkyoreSpacing.screen,
                        vertical: SkyoreSpacing.md,
                      ),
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
                                    Text(
                                      'Teacher Feedback',
                                      style: textTheme.headlineLarge,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      child == null
                                          ? 'No student linked yet'
                                          : 'Remarks for ${child.name}${batch != null ? ' · ${batch.name}' : ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: SkyoreColors.onSurfaceMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  '${shown.length} ${shown.length == 1 ? 'remark' : 'remarks'}',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: SkyoreColors.onSurfaceMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.md),

                          SearchFilterBar(
                            controller: _searchCtrl,
                            hintText: 'Search feedback, teacher, or topic',
                            onChanged: (v) => setState(() => _fbSearch = v),
                            filterLabel:
                                _fbFilter == 'All' ? 'Filter' : 'Filter (1)',
                            onFilterTap: child == null
                                ? null
                                : () => _openFilterSheet(opts),
                          ),
                          const SizedBox(height: SkyoreSpacing.md),

                          if (shown.isEmpty)
                            EmptyStateCard(
                              icon: allFeedback.isNotEmpty
                                  ? Icons.search_off
                                  : Icons.rate_review_outlined,
                              pillIcon: allFeedback.isEmpty,
                              title: allFeedback.isNotEmpty
                                  ? 'No matching feedback'
                                  : 'No teacher feedback yet',
                              subtitle: allFeedback.isNotEmpty
                                  ? 'Try adjusting your search or filter.'
                                  : (child != null
                                      ? "Remarks posted by ${child.name}'s teachers will appear here."
                                      : 'Remarks and progress notes from teachers will appear here.'),
                            )
                          else
                            for (final u in shown) ...[
                              _FeedbackCard(
                                update: u,
                                teacherName: state.teachers
                                        .cast<TeacherAccount?>()
                                        .firstWhere(
                                          (t) => t?.id == u.teacherId,
                                          orElse: () => null,
                                        )
                                        ?.name ??
                                    'Teacher',
                                batchName: state.batches
                                        .cast<Batch?>()
                                        .firstWhere(
                                          (b) => b?.id == u.batchId,
                                          orElse: () => null,
                                        )
                                        ?.name ??
                                    'Batch',
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                            ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const ParentTabBar(currentIndex: 2),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({
    required this.update,
    required this.teacherName,
    required this.batchName,
  });

  final ClassroomUpdate update;
  final String teacherName;
  final String batchName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scopeLabel =
        update.studentId.isNotEmpty ? 'Personal remark' : 'Batch remark';
    return ScheduleCard(
      padding: const EdgeInsets.all(SkyoreSpacing.md),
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
                    Text(
                      teacherName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    Text(
                      '$batchName · $scopeLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: SkyoreColors.link,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SkyoreSpacing.sm),
              CountPill(
                label: update.dueOrLink.isNotEmpty
                    ? update.dueOrLink
                    : 'Remark',
              ),
            ],
          ),
          const SizedBox(height: SkyoreSpacing.sm),
          Text(update.title, style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            update.body,
            style: textTheme.bodyLarge?.copyWith(
              color: SkyoreColors.onSurfaceMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: SkyoreSpacing.sm),
          Divider(height: 1, color: SkyoreColors.slate.withOpacity(0.12)),
          const SizedBox(height: SkyoreSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Posted by $teacherName',
                style: textTheme.bodyMedium?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                ),
              ),
              Text(
                update.createdAt,
                style: textTheme.bodyMedium?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
