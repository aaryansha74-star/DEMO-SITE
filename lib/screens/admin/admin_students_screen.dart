import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class AdminStudentsScreen extends StatefulWidget {
  const AdminStudentsScreen({super.key});

  @override
  State<AdminStudentsScreen> createState() => _AdminStudentsScreenState();
}

class _AdminStudentsScreenState extends State<AdminStudentsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = 'all'; // 'all' | 'overdue' | 'archived'
  String _batchFilter = 'all'; // 'all' | 'none' | batchId
  bool _selectMode = false;
  final Set<String> _selectedIds = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _studentStatus(AppState state, Student s) {
    if (s.archived) return 'Archived';
    final fee = state.fees.cast<FeeRecord?>().firstWhere(
          (f) =>
              f?.studentId == s.id &&
              f?.month == state.selectedMonth &&
              f?.status != FeeStatus.voided,
          orElse: () => state.fees.cast<FeeRecord?>().firstWhere(
                (f) => f?.studentId == s.id && f?.status != FeeStatus.voided,
                orElse: () => null,
              ),
        );
    return fee?.status.label ?? 'Pending';
  }

  bool _matchesSearch(AppState state, Student s, String q) {
    if (q.isEmpty) return true;
    final b = state.batches.cast<Batch?>().firstWhere(
          (x) => x?.id == s.batchId,
          orElse: () => null,
        );
    return s.name.toLowerCase().contains(q) ||
        (b?.name.toLowerCase().contains(q) ?? false) ||
        s.archivedReason.toLowerCase().contains(q);
  }

  bool _matchesStatus(AppState state, Student s, String st) {
    if (st == 'archived') return s.archived;
    if (s.archived) return false;
    if (st == 'overdue') return _studentStatus(state, s) == 'Overdue';
    return true;
  }

  bool _matchesBatch(Student s, String bKey) {
    if (bKey == 'all') return true;
    if (bKey == 'none') return s.batchId.isEmpty;
    return s.batchId == bKey;
  }

  void _openFilterSheet(AppState state) {
    final q = _query.trim().toLowerCase();
    final searchPool =
        state.students.where((s) => _matchesSearch(state, s, q)).toList();
    final basePool = searchPool
        .where((s) => _matchesStatus(state, s, _statusFilter))
        .toList();
    const statuses = [
      ('all', 'All active'),
      ('overdue', 'Overdue'),
      ('archived', 'Archived'),
    ];

    openSkyoreSheet(
      context,
      title: 'Filter students',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Status',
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
              for (final st in statuses)
                ChoiceChip(
                  label: Text(
                    '${st.$2} (${searchPool.where((s) => _matchesStatus(state, s, st.$1)).length})',
                  ),
                  selected: _statusFilter == st.$1,
                  selectedColor: SkyoreColors.primary,
                  labelStyle: TextStyle(
                    color: _statusFilter == st.$1
                        ? Colors.white
                        : SkyoreColors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    Navigator.pop(ctx);
                    setState(() {
                      _statusFilter = st.$1;
                      _selectedIds.clear();
                    });
                  },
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
                label: Text('All batches (${basePool.length})'),
                selected: _batchFilter == 'all',
                selectedColor: SkyoreColors.primary,
                labelStyle: TextStyle(
                  color: _batchFilter == 'all'
                      ? Colors.white
                      : SkyoreColors.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) {
                  Navigator.pop(ctx);
                  setState(() {
                    _batchFilter = 'all';
                    _selectedIds.clear();
                  });
                },
              ),
              for (final b in state.batches)
                ChoiceChip(
                  label: Text(
                    '${b.name} (${basePool.where((s) => s.batchId == b.id).length})',
                  ),
                  selected: _batchFilter == b.id,
                  selectedColor: SkyoreColors.primary,
                  labelStyle: TextStyle(
                    color: _batchFilter == b.id
                        ? Colors.white
                        : SkyoreColors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    Navigator.pop(ctx);
                    setState(() {
                      _batchFilter = b.id;
                      _selectedIds.clear();
                    });
                  },
                ),
              ChoiceChip(
                label: Text(
                  'No batch (${basePool.where((s) => s.batchId.isEmpty).length})',
                ),
                selected: _batchFilter == 'none',
                selectedColor: SkyoreColors.primary,
                labelStyle: TextStyle(
                  color: _batchFilter == 'none'
                      ? Colors.white
                      : SkyoreColors.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) {
                  Navigator.pop(ctx);
                  setState(() {
                    _batchFilter = 'none';
                    _selectedIds.clear();
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openMoveDialog(AppState state) async {
    if (_selectedIds.isEmpty) return;
    var target = state.batches.first.id;
    await openSkyoreDialogCard(
      context,
      title: 'Move ${_selectedIds.length} students',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Target batch', style: Theme.of(ctx).textTheme.labelSmall),
            const SizedBox(height: 4),
            DropdownButtonFormField<String>(
              value: target,
              items: [
                for (final b in state.batches)
                  DropdownMenuItem(value: b.id, child: Text(b.name)),
                const DropdownMenuItem(
                  value: '',
                  child: Text('No batch (unassigned)'),
                ),
              ],
              onChanged: (v) => setDlgState(() => target = v ?? ''),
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
                      final count = _selectedIds.length;
                      await state.moveStudentsToBatch(_selectedIds, target);
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectedIds.clear();
                          _selectMode = false;
                        });
                        showSkyoreToast(
                          context,
                          'Moved $count ${count == 1 ? 'student' : 'students'}',
                        );
                      }
                    },
                    child: const Text('Move students'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openArchiveDialog(AppState state) async {
    if (_selectedIds.isEmpty) return;
    final ids = {..._selectedIds};
    final linkedPids = <String>{};
    for (final s in state.students) {
      if (ids.contains(s.id)) linkedPids.addAll(s.effectiveParentIds);
    }
    final orphanParents = state.activeParents.where((p) {
      if (!linkedPids.contains(p.id)) return false;
      return !state.activeStudents.any(
        (s) => !ids.contains(s.id) && s.effectiveParentIds.contains(p.id),
      );
    }).length;
    var alsoParents = true;

    await openSkyoreDialogCard(
      context,
      title: 'Archive ${ids.length} ${ids.length == 1 ? 'student' : 'students'}?',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Archived students are hidden from active lists and can be restored anytime from the Archived tab.',
              style: Theme.of(ctx)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: SkyoreColors.onSurfaceMuted),
            ),
            if (orphanParents > 0) ...[
              const SizedBox(height: SkyoreSpacing.sm),
              CheckboxListTile(
                value: alsoParents,
                onChanged: (v) => setDlgState(() => alsoParents = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'Also archive $orphanParents ${orphanParents == 1 ? 'parent' : 'parents'} with no other active students',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
              ),
            ],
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
                      await state.archiveStudents(
                        ids,
                        alsoArchiveOrphanParents: alsoParents,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectedIds.clear();
                          _selectMode = false;
                        });
                        showSkyoreToast(
                          context,
                          'Archived ${ids.length} ${ids.length == 1 ? 'student' : 'students'}',
                        );
                      }
                    },
                    child: const Text('Archive'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDeleteDialog(AppState state) async {
    if (_selectedIds.isEmpty) return;
    final ids = {..._selectedIds};
    final linkedPids = <String>{};
    for (final s in state.students) {
      if (ids.contains(s.id)) linkedPids.addAll(s.effectiveParentIds);
    }
    final orphanParents = state.parents.where((p) {
      if (!linkedPids.contains(p.id)) return false;
      return !state.students.any(
        (s) => !ids.contains(s.id) && s.effectiveParentIds.contains(p.id),
      );
    }).length;
    var alsoParents = true;

    await openSkyoreDialogCard(
      context,
      title:
          'Delete ${ids.length} ${ids.length == 1 ? 'student' : 'students'} permanently?',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'This permanently removes the selected ${ids.length == 1 ? 'student' : 'students'} and their fee entries. Past payment receipts are kept.',
              style: Theme.of(ctx)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: SkyoreColors.onSurfaceMuted),
            ),
            if (orphanParents > 0) ...[
              const SizedBox(height: SkyoreSpacing.sm),
              CheckboxListTile(
                value: alsoParents,
                onChanged: (v) => setDlgState(() => alsoParents = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'Also remove $orphanParents ${orphanParents == 1 ? 'parent' : 'parents'} with no remaining students',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
              ),
            ],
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
                      backgroundColor:
                          SkyoreColors.statusOverdue.withOpacity(0.15),
                      foregroundColor: SkyoreColors.statusOverdue,
                      side: BorderSide(
                        color: SkyoreColors.statusOverdue.withOpacity(0.40),
                      ),
                    ),
                    onPressed: () async {
                      await state.deleteStudentsPermanently(
                        ids,
                        alsoDeleteOrphanParents: alsoParents,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectedIds.clear();
                          _selectMode = false;
                        });
                        showSkyoreToast(
                          context,
                          'Deleted ${ids.length} ${ids.length == 1 ? 'student' : 'students'}',
                        );
                      }
                    },
                    child: const Text('Delete'),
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
    final batchesById = {for (final b in state.batches) b.id: b};

    final q = _query.trim().toLowerCase();
    final items = state.students
        .where((s) =>
            _matchesSearch(state, s, q) &&
            _matchesStatus(state, s, _statusFilter) &&
            _matchesBatch(s, _batchFilter))
        .toList();

    final hasFilter =
        q.isNotEmpty || _statusFilter != 'all' || _batchFilter != 'all';
    final noBatchesYet = !hasFilter && state.batches.isEmpty;
    final isArchivedView = _statusFilter == 'archived';
    final allSelected =
        items.isNotEmpty && items.every((s) => _selectedIds.contains(s.id));

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header matching Students.html + admin-students.js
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
                    Text('Students', style: textTheme.headlineLarge),
                    Row(
                      children: [
                        if (state.students.isNotEmpty) ...[
                          OutlinedButton(
                            onPressed: items.isEmpty && !_selectMode
                                ? null
                                : () => setState(() {
                                      _selectMode = !_selectMode;
                                      if (!_selectMode) _selectedIds.clear();
                                    }),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: SkyoreSpacing.md,
                              ),
                              backgroundColor: _selectMode
                                  ? SkyoreColors.link.withOpacity(0.15)
                                  : SkyoreColors.surfaceContainerHigh,
                              foregroundColor: _selectMode
                                  ? SkyoreColors.link
                                  : SkyoreColors.onSurface,
                              side: BorderSide(
                                color: _selectMode
                                    ? SkyoreColors.link.withOpacity(0.40)
                                    : SkyoreColors.slate.withOpacity(0.25),
                              ),
                            ),
                            child: Text(_selectMode ? 'Done' : 'Select'),
                          ),
                          const SizedBox(width: SkyoreSpacing.xs),
                        ],
                        ElevatedButton.icon(
                          onPressed: () {
                            if (state.batches.isEmpty) {
                              openBatchRequiredDialog(
                                context,
                                entity: 'student',
                              );
                              return;
                            }
                            context.push(SkyoreRoutes.studentAddStep1);
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: SkyoreSpacing.md,
                            ),
                          ),
                          icon: const Icon(Icons.add, size: 20),
                          label: const Text('Add'),
                        ),
                      ],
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
                      hintText: 'Search by student or batch',
                      onChanged: (v) => setState(() => _query = v),
                      onFilterTap: () => _openFilterSheet(state),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    if (items.isEmpty)
                      EmptyStateCard(
                        icon: noBatchesYet
                            ? Icons.layers_outlined
                            : (isArchivedView
                                ? Icons.archive_outlined
                                : Icons.person_search_outlined),
                        title: isArchivedView
                            ? 'No archived students'
                            : (hasFilter
                                ? 'No matching students'
                                : (noBatchesYet
                                    ? 'Create a batch first'
                                    : 'No students yet')),
                        subtitle: isArchivedView
                            ? 'Students you archive individually or when closing a batch will appear here.'
                            : (hasFilter
                                ? 'Try clearing your search or switching batch filter.'
                                : (noBatchesYet
                                    ? 'You need at least one batch before you can add or enrol students.'
                                    : 'Add your first student to a batch to get started.')),
                        actionLabel: hasFilter
                            ? (isArchivedView
                                ? 'View active students'
                                : 'Clear search & filters')
                            : (noBatchesYet
                                ? '+ Create first batch'
                                : 'Add student'),
                        onAction: () {
                          if (hasFilter) {
                            setState(() {
                              _searchCtrl.clear();
                              _query = '';
                              _statusFilter = 'all';
                              _batchFilter = 'all';
                            });
                          } else if (noBatchesYet) {
                            context.push(SkyoreRoutes.batchCreate);
                          } else {
                            context.push(SkyoreRoutes.studentAddStep1);
                          }
                        },
                      )
                    else
                      for (final s in items) ...[
                        _StudentListTile(
                          student: s,
                          batchName:
                              batchesById[s.batchId]?.name ?? 'No batch',
                          statusLabel: _studentStatus(state, s),
                          selectMode: _selectMode,
                          selected: _selectedIds.contains(s.id),
                          onTap: () {
                            if (_selectMode) {
                              setState(() {
                                if (_selectedIds.contains(s.id)) {
                                  _selectedIds.remove(s.id);
                                } else {
                                  _selectedIds.add(s.id);
                                }
                              });
                            } else {
                              context.push(
                                '${SkyoreRoutes.studentDetail}?studentId=${Uri.encodeComponent(s.id)}',
                              );
                            }
                          },
                        ),
                        const SizedBox(height: SkyoreSpacing.sm),
                      ],
                  ],
                ),
              ),
              if (_selectMode && _selectedIds.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SkyoreSpacing.md,
                    vertical: SkyoreSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(
                        color: SkyoreColors.slate.withOpacity(0.20),
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${_selectedIds.length} selected',
                            style: textTheme.labelSmall,
                          ),
                          OutlinedButton(
                            onPressed: () => setState(() {
                              if (allSelected) {
                                for (final s in items) {
                                  _selectedIds.remove(s.id);
                                }
                              } else {
                                for (final s in items) {
                                  _selectedIds.add(s.id);
                                }
                              }
                            }),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              foregroundColor: SkyoreColors.link,
                            ),
                            child: Text(
                              allSelected
                                  ? 'Clear all'
                                  : 'Select all (${items.length})',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SkyoreSpacing.xs),
                      Row(
                        children: isArchivedView
                            ? [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      final count = _selectedIds.length;
                                      await state.restoreStudents(_selectedIds);
                                      if (mounted) {
                                        setState(() {
                                          _selectedIds.clear();
                                          _selectMode = false;
                                        });
                                        showSkyoreToast(
                                          context,
                                          'Restored $count ${count == 1 ? 'student' : 'students'}',
                                        );
                                      }
                                    },
                                    child: const Text('Restore'),
                                  ),
                                ),
                                const SizedBox(width: SkyoreSpacing.xs),
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: SkyoreColors
                                          .statusOverdue
                                          .withOpacity(0.15),
                                      foregroundColor:
                                          SkyoreColors.statusOverdue,
                                    ),
                                    onPressed: () => _openDeleteDialog(state),
                                    child: const Text('Delete forever'),
                                  ),
                                ),
                              ]
                            : [
                                if (state.batches.isNotEmpty) ...[
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _openMoveDialog(state),
                                      child: const Text('Move'),
                                    ),
                                  ),
                                  const SizedBox(width: SkyoreSpacing.xs),
                                ],
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => _openArchiveDialog(state),
                                    child: const Text('Archive'),
                                  ),
                                ),
                                const SizedBox(width: SkyoreSpacing.xs),
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: SkyoreColors
                                          .statusOverdue
                                          .withOpacity(0.15),
                                      foregroundColor:
                                          SkyoreColors.statusOverdue,
                                    ),
                                    onPressed: () => _openDeleteDialog(state),
                                    child: const Text('Delete'),
                                  ),
                                ),
                              ],
                      ),
                    ],
                  ),
                ),
              const AdminTabBar(currentIndex: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentListTile extends StatelessWidget {
  const _StudentListTile({
    required this.student,
    required this.batchName,
    required this.statusLabel,
    required this.selectMode,
    required this.selected,
    required this.onTap,
  });

  final Student student;
  final String batchName;
  final String statusLabel;
  final bool selectMode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sub = student.archived
        ? '${student.grade}${student.archivedReason.isNotEmpty ? ' · ${student.archivedReason}' : (student.archivedAt.isNotEmpty ? ' · Archived ${student.archivedAt}' : ' · Archived')}'
        : '${student.grade} · $batchName';

    return ScheduleCard(
      padding: const EdgeInsets.all(SkyoreSpacing.md),
      borderColor: selected ? SkyoreColors.link : null,
      backgroundColor: selected ? SkyoreColors.link.withOpacity(0.05) : null,
      onTap: onTap,
      child: Row(
        children: [
          if (selectMode) ...[
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: selected
                    ? SkyoreColors.primary
                    : SkyoreColors.surfaceContainer,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: selected
                      ? SkyoreColors.primary
                      : SkyoreColors.slate.withOpacity(0.40),
                ),
              ),
              child: selected
                  ? const Icon(Icons.check, size: 15, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: SkyoreSpacing.sm),
          ],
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
          StatusBadge(label: statusLabel),
        ],
      ),
    );
  }
}
