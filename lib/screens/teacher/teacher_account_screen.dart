import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/legal_sheet.dart';
import '../../widgets/skyore_widgets.dart';

class TeacherAccountScreen extends StatelessWidget {
  const TeacherAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;
    final teacher = state.teachers.cast<TeacherAccount?>().firstWhere(
          (t) => t?.id == state.session.teacherId,
          orElse: () => state.teachers.firstOrNull,
        );
    final tBatches = state.getTeacherBatches(teacher);

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header matching teacher-account/Account.html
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
                    Text('Account', style: textTheme.headlineLarge),
                    const CountPill(label: 'Teacher'),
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
                    Container(
                      padding: const EdgeInsets.all(SkyoreSpacing.md),
                      decoration: BoxDecoration(
                        color: SkyoreColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(SkyoreRadii.card),
                        border: Border.all(
                          color: SkyoreColors.slate.withOpacity(0.20),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: SkyoreColors.surfaceContainerHigh,
                              border: Border.all(
                                color: SkyoreColors.slate.withOpacity(0.20),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              teacher != null ? initials(teacher.name) : 'TN',
                              style: textTheme.labelLarge,
                            ),
                          ),
                          const SizedBox(width: SkyoreSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  teacher?.name ?? 'Teacher account',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium,
                                ),
                                if (teacher != null) ...[
                                  Text(
                                    '${teacher.username} · ${teacher.phone}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: SkyoreColors.onSurfaceMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    teacher.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: SkyoreColors.onSurfaceMuted,
                                    ),
                                  ),
                                ] else
                                  Text(
                                    state.institutionName,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: SkyoreColors.onSurfaceMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (teacher != null) ...[
                      const SizedBox(height: SkyoreSpacing.md),
                      ScheduleCard(
                        padding: const EdgeInsets.all(SkyoreSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Assigned batches',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: SkyoreColors.onSurfaceMuted,
                                  ),
                                ),
                                CountPill(
                                  label:
                                      '${tBatches.length} ${tBatches.length == 1 ? 'batch' : 'batches'}',
                                ),
                              ],
                            ),
                            const SizedBox(height: SkyoreSpacing.xs),
                            Text(
                              tBatches.isNotEmpty
                                  ? tBatches.map((b) => b.name).join(', ')
                                  : 'No batches assigned yet',
                              style: textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: SkyoreSpacing.md),
                    Container(
                      decoration: BoxDecoration(
                        color: SkyoreColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(SkyoreRadii.card),
                        border: Border.all(
                          color: SkyoreColors.slate.withOpacity(0.20),
                        ),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => showLegalSheet(
                              context,
                              isPrivacy: true,
                              legalDocs: state.legalDocs,
                              institutionName: state.institutionName,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(SkyoreSpacing.md),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Privacy Policy & Terms of Service',
                                    style: textTheme.bodyLarge,
                                  ),
                                  const Icon(
                                    Icons.chevron_right,
                                    size: 20,
                                    color: SkyoreColors.onSurfaceMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Divider(
                            height: 1,
                            color: SkyoreColors.slate.withOpacity(0.15),
                          ),
                          InkWell(
                            onTap: () => state.signOut(),
                            child: Padding(
                              padding: const EdgeInsets.all(SkyoreSpacing.md),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Log out',
                                    style: textTheme.bodyLarge?.copyWith(
                                      color: SkyoreColors.statusOverdue,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.logout,
                                    size: 20,
                                    color: SkyoreColors.statusOverdue,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const TeacherTabBar(currentIndex: 2),
            ],
          ),
        ),
      ),
    );
  }
}
