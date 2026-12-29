import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class AdminParentsScreen extends StatefulWidget {
  const AdminParentsScreen({super.key});

  @override
  State<AdminParentsScreen> createState() => _AdminParentsScreenState();
}

class _AdminParentsScreenState extends State<AdminParentsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = 'All';
  String _batchFilter = 'all';
  bool _selectMode = false;
  final Set<String> _selectedIds = {};

  static const _parentStatuses = [
    'All',
    'Active',
    'Code pending',
    'Not activated',
    'No students linked',
    'Archived',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesBatch(AppState state, ParentAccount p, String bf) {
    if (bf == 'all') return true;
    final kids = state.getParentActiveKids(p.id);
    if (bf == 'none') return kids.isEmpty;
    return kids.any((s) => s.batchId == bf);
  }

  bool _matchesSearch(AppState state, ParentAccount p, String q) {
    if (q.isEmpty) return true;
    final kids = state.students
        .where((s) => s.effectiveParentIds.contains(p.id))
        .map((s) => s.name)
        .join(', ');
    return p.name.toLowerCase().contains(q) ||
        p.phone.toLowerCase().contains(q) ||
        p.email.toLowerCase().contains(q) ||
        kids.toLowerCase().contains(q);
  }

  bool _matchesChip(AppState state, ParentAccount p, String st) {
    if (st == 'Archived') return p.archived;
    if (p.archived) return false;
    if (st == 'All') return true;
    if (st == 'No students linked') {
      return state.getParentActiveKids(p.id).isEmpty;
    }
    return p.status == st;
  }

  void _openFilterSheet(AppState state, List<ParentAccount> searchPool) {
    final q = _query.trim().toLowerCase();
    final basePool = state.parents
        .where((p) => _matchesSearch(state, p, q) && !p.archived)
        .toList();

    openSkyoreSheet(
      context,
      title: 'Filter parents',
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
              for (final st in _parentStatuses)
                ChoiceChip(
                  label: Text(
                    '$st (${searchPool.where((p) => _matchesChip(state, p, st)).length})',
                  ),
                  selected: _statusFilter == st,
                  selectedColor: SkyoreColors.primary,
                  labelStyle: TextStyle(
                    color: _statusFilter == st
                        ? Colors.white
                        : SkyoreColors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    Navigator.pop(ctx);
                    setState(() {
                      _statusFilter = st;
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
                    '${b.name} (${basePool.where((p) => state.getParentActiveKids(p.id).any((s) => s.batchId == b.id)).length})',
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
                  'No batch (${basePool.where((p) => state.getParentActiveKids(p.id).isEmpty).length})',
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

  Future<void> _confirmBulkArchive(AppState state) async {
    final ids = {..._selectedIds};
    final sharedCount = ids
        .where((id) => state.getParentActiveKids(id).isNotEmpty)
        .length;
    await openSkyoreDialogCard(
      context,
      title: 'Archive ${ids.length} ${ids.length == 1 ? 'parent' : 'parents'}?',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Archived parents are hidden from active lists and their login is turned off. You can restore them anytime from the Archived tab.',
            style: Theme.of(ctx)
                .textTheme
                .bodyMedium
                ?.copyWith(color: SkyoreColors.onSurfaceMuted),
          ),
          if (sharedCount > 0) ...[
            const SizedBox(height: SkyoreSpacing.sm),
            Container(
              padding: const EdgeInsets.all(SkyoreSpacing.sm),
              decoration: BoxDecoration(
                color: SkyoreColors.statusOverdue.withOpacity(0.10),
                borderRadius: BorderRadius.circular(SkyoreRadii.button),
                border: Border.all(
                  color: SkyoreColors.statusOverdue.withOpacity(0.30),
                ),
              ),
              child: Text(
                '$sharedCount selected ${sharedCount == 1 ? 'parent still has' : 'parents still have'} an active student linked.',
                style: Theme.of(ctx)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: SkyoreColors.statusOverdue),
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
                    await state.archiveParents(ids);
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      setState(() {
                        _selectedIds.clear();
                        _selectMode = false;
                      });
                      showSkyoreToast(
                        context,
                        'Archived ${ids.length} ${ids.length == 1 ? 'parent' : 'parents'}',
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
    );
  }

  Future<void> _confirmBulkDelete(AppState state) async {
    final ids = {..._selectedIds};
    final sharedCount = ids
        .where((id) => state.getParentActiveKids(id).isNotEmpty)
        .length;
    await openSkyoreDialogCard(
      context,
      title:
          'Delete ${ids.length} ${ids.length == 1 ? 'parent' : 'parents'} permanently?',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Their login access will be deleted and they will be unlinked from any students. Existing payment records are kept.',
            style: Theme.of(ctx)
                .textTheme
                .bodyMedium
                ?.copyWith(color: SkyoreColors.onSurfaceMuted),
          ),
          if (sharedCount > 0) ...[
            const SizedBox(height: SkyoreSpacing.sm),
            Container(
              padding: const EdgeInsets.all(SkyoreSpacing.sm),
              decoration: BoxDecoration(
                color: SkyoreColors.statusOverdue.withOpacity(0.10),
                borderRadius: BorderRadius.circular(SkyoreRadii.button),
                border: Border.all(
                  color: SkyoreColors.statusOverdue.withOpacity(0.30),
                ),
              ),
              child: Text(
                '$sharedCount selected ${sharedCount == 1 ? 'parent still has' : 'parents still have'} an active student linked.',
                style: Theme.of(ctx)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: SkyoreColors.statusOverdue),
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
                    await state.deleteParentsPermanently(ids);
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      setState(() {
                        _selectedIds.clear();
                        _selectMode = false;
                      });
                      showSkyoreToast(
                        context,
                        'Deleted ${ids.length} ${ids.length == 1 ? 'parent' : 'parents'}',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;
    final q = _query.trim().toLowerCase();
    final searchPool = state.parents
        .where((p) =>
            _matchesSearch(state, p, q) &&
            _matchesBatch(state, p, _batchFilter))
        .toList();
    final items = searchPool
        .where((p) => _matchesChip(state, p, _statusFilter))
        .toList();

    final hasFilter =
        q.isNotEmpty || _statusFilter != 'All' || _batchFilter != 'all';
    final noBatchesYet = !hasFilter && state.batches.isEmpty;
    final noStudentsYet =
        !hasFilter && state.batches.isNotEmpty && state.activeStudents.isEmpty;
    final isArchivedView = _statusFilter == 'Archived';
    final allSelected =
        items.isNotEmpty && items.every((p) => _selectedIds.contains(p.id));

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header matching Parents.html + admin-parents.js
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
                    Text('Parents', style: textTheme.headlineLarge),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => setState(() {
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
                        ElevatedButton.icon(
                          onPressed: () => openAddParentDialog(context, state),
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
                      hintText: 'Search parent, phone, or child',
                      onChanged: (v) => setState(() => _query = v),
                      onFilterTap: () => _openFilterSheet(state, searchPool),
                    ),
                    if (state.batches.isNotEmpty) ...[
                      const SizedBox(height: SkyoreSpacing.sm),
                      DropdownButtonFormField<String>(
                        value: _batchFilter,
                        items: [
                          DropdownMenuItem(
                            value: 'all',
                            child: Text(
                              'Batch: All batches (${state.parents.where((p) => !p.archived).length})',
                            ),
                          ),
                          for (final b in state.batches)
                            DropdownMenuItem(
                              value: b.id,
                              child: Text(
                                '${b.name} (${state.parents.where((p) => !p.archived && state.getParentActiveKids(p.id).any((s) => s.batchId == b.id)).length})',
                              ),
                            ),
                          DropdownMenuItem(
                            value: 'none',
                            child: Text(
                              'No batch linked (${state.parents.where((p) => !p.archived && state.getParentActiveKids(p.id).isEmpty).length})',
                            ),
                          ),
                        ],
                        onChanged: (v) => setState(() {
                          _batchFilter = v ?? 'all';
                          _selectedIds.clear();
                        }),
                      ),
                    ],
                    const SizedBox(height: SkyoreSpacing.md),
                    if (items.isEmpty)
                      EmptyStateCard(
                        icon: noBatchesYet
                            ? Icons.layers_outlined
                            : (noStudentsYet
                                ? Icons.school_outlined
                                : (isArchivedView
                                    ? Icons.archive_outlined
                                    : Icons.family_restroom)),
                        title: isArchivedView
                            ? 'No archived parents'
                            : (_statusFilter == 'No students linked'
                                ? 'No unlinked parents'
                                : (hasFilter
                                    ? 'No matching parents'
                                    : (noBatchesYet
                                        ? 'Create a batch first'
                                        : (noStudentsYet
                                            ? 'Add a student first'
                                            : 'No parents yet')))),
                        subtitle: isArchivedView
                            ? 'Parents you archive individually or when closing a batch will appear here.'
                            : (_statusFilter == 'No students linked'
                                ? 'Every active parent currently has at least one active student linked.'
                                : (hasFilter
                                    ? 'Try clearing search or switching parent status.'
                                    : (noBatchesYet
                                        ? 'Create a batch and enrol a student before adding parents or guardians.'
                                        : (noStudentsYet
                                            ? 'Add a student to a batch before adding or linking a parent.'
                                            : 'Add a parent or guardian to generate access codes.')))),
                        actionLabel: hasFilter
                            ? 'Reset filters'
                            : (noBatchesYet
                                ? '+ Create first batch'
                                : (noStudentsYet ? null : 'Add parent')),
                        onAction: () {
                          if (hasFilter) {
                            setState(() {
                              _searchCtrl.clear();
                              _query = '';
                              _statusFilter = 'All';
                              _batchFilter = 'all';
                            });
                          } else if (noBatchesYet) {
                            context.push(SkyoreRoutes.batchCreate);
                          } else if (!noStudentsYet) {
                            openAddParentDialog(context, state);
                          }
                        },
                      )
                    else
                      for (final p in items) ...[
                        _ParentListCard(
                          parent: p,
                          kidsLabel: p.archived
                              ? 'Archived${p.archivedAt.isNotEmpty ? ' ${p.archivedAt}' : ''}'
                              : (() {
                                  final kids = state
                                      .getParentActiveKids(p.id)
                                      .map((s) => s.name)
                                      .toList();
                                  return kids.isNotEmpty
                                      ? kids.join(', ')
                                      : 'No child linked';
                                })(),
                          selectMode: _selectMode,
                          selected: _selectedIds.contains(p.id),
                          onTap: () {
                            if (_selectMode) {
                              setState(() {
                                if (_selectedIds.contains(p.id)) {
                                  _selectedIds.remove(p.id);
                                } else {
                                  _selectedIds.add(p.id);
                                }
                              });
                            } else {
                              context.push(
                                '${SkyoreRoutes.parentDetail}?parentId=${Uri.encodeComponent(p.id)}',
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
                                for (final p in items) {
                                  _selectedIds.remove(p.id);
                                }
                              } else {
                                for (final p in items) {
                                  _selectedIds.add(p.id);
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
                                      await state.restoreParents(_selectedIds);
                                      if (mounted) {
                                        setState(() {
                                          _selectedIds.clear();
                                          _selectMode = false;
                                        });
                                        showSkyoreToast(
                                          context,
                                          'Restored $count ${count == 1 ? 'parent' : 'parents'}',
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
                                    onPressed: () => _confirmBulkDelete(state),
                                    child: const Text('Delete forever'),
                                  ),
                                ),
                              ]
                            : [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => _confirmBulkArchive(state),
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
                                    onPressed: () => _confirmBulkDelete(state),
                                    child: const Text('Delete'),
                                  ),
                                ),
                              ],
                      ),
                    ],
                  ),
                ),
              const AdminTabBar(currentIndex: 5),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParentListCard extends StatelessWidget {
  const _ParentListCard({
    required this.parent,
    required this.kidsLabel,
    required this.selectMode,
    required this.selected,
    required this.onTap,
  });

  final ParentAccount parent;
  final String kidsLabel;
  final bool selectMode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
                  parent.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '$kidsLabel · ${parent.phone}',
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
          StatusBadge(label: parent.status),
        ],
      ),
    );
  }
}
