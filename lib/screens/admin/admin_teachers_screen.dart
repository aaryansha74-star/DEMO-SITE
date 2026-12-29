import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class AdminTeachersScreen extends StatefulWidget {
  const AdminTeachersScreen({super.key});

  @override
  State<AdminTeachersScreen> createState() => _AdminTeachersScreenState();
}

class _AdminTeachersScreenState extends State<AdminTeachersScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openFilterSheet(List<TeacherAccount> pool) {
    const statuses = ['All', 'Active', 'Code pending'];
    openSkyoreSheet(
      context,
      title: 'Filter teachers',
      builder: (ctx) => Wrap(
        spacing: SkyoreSpacing.xs,
        runSpacing: SkyoreSpacing.xs,
        children: [
          for (final st in statuses)
            ChoiceChip(
              label: Text(
                '$st (${st == 'All' ? pool.length : pool.where((t) => t.status == st).length})',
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
                setState(() => _statusFilter = st);
              },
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

    final pool = state.teachers.where((t) {
      if (q.isEmpty) return true;
      final bNames = state
          .getTeacherBatches(t)
          .map((b) => b.name.toLowerCase())
          .join(' ');
      return t.name.toLowerCase().contains(q) ||
          t.phone.toLowerCase().contains(q) ||
          t.email.toLowerCase().contains(q) ||
          bNames.contains(q);
    }).toList();

    final items = pool
        .where((t) => _statusFilter == 'All' || t.status == _statusFilter)
        .toList();
    final hasFilter = q.isNotEmpty || _statusFilter != 'All';
    final noBatchesYet = !hasFilter && state.batches.isEmpty;

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header matching Teachers.html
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
                    Text('Teachers', style: textTheme.headlineLarge),
                    ElevatedButton.icon(
                      onPressed: () => openAddTeacherDialog(context, state),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: SkyoreSpacing.md,
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text('Add teacher'),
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
                      hintText: 'Search by name, phone, or batch',
                      onChanged: (v) => setState(() => _query = v),
                      onFilterTap: () => _openFilterSheet(pool),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    if (items.isEmpty)
                      EmptyStateCard(
                        icon: noBatchesYet
                            ? Icons.layers_outlined
                            : Icons.co_present_outlined,
                        title: hasFilter
                            ? 'No matching teachers'
                            : (noBatchesYet
                                ? 'Create a batch first'
                                : 'No teachers yet'),
                        subtitle: hasFilter
                            ? 'Try clearing search or switching status filter.'
                            : (noBatchesYet
                                ? 'Create at least one batch before adding teachers and assigning classes.'
                                : 'Add a teacher and assign them to one or more batches.'),
                        actionLabel: hasFilter
                            ? 'Reset filters'
                            : (noBatchesYet
                                ? '+ Create first batch'
                                : '+ Add teacher'),
                        onAction: () {
                          if (hasFilter) {
                            setState(() {
                              _searchCtrl.clear();
                              _query = '';
                              _statusFilter = 'All';
                            });
                          } else if (noBatchesYet) {
                            context.push(SkyoreRoutes.batchCreate);
                          } else {
                            openAddTeacherDialog(context, state);
                          }
                        },
                      )
                    else
                      for (final t in items) ...[
                        ScheduleCard(
                          padding: const EdgeInsets.all(SkyoreSpacing.md),
                          onTap: () => context.push(
                            '${SkyoreRoutes.teacherDetail}?teacherId=${Uri.encodeComponent(t.id)}',
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${state.getTeacherBatches(t).map((b) => b.name).join(', ').isNotEmpty ? state.getTeacherBatches(t).map((b) => b.name).join(', ') : 'No batch linked'} · ${t.phone}',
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
                              StatusBadge(label: t.status),
                            ],
                          ),
                        ),
                        const SizedBox(height: SkyoreSpacing.sm),
                      ],
                  ],
                ),
              ),
              const AdminTabBar(currentIndex: 3),
            ],
          ),
        ),
      ),
    );
  }
}
