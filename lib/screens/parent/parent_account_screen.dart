import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/legal_sheet.dart';
import '../../widgets/skyore_widgets.dart';

class ParentAccountScreen extends StatelessWidget {
  const ParentAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;
    final parent = state.parents.cast<ParentAccount?>().firstWhere(
          (p) => p?.id == state.session.parentId,
          orElse: () => state.parents.firstOrNull,
        );

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Container(
                width: double.infinity,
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
                child: Text('Account', style: textTheme.headlineLarge),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SkyoreSpacing.screen,
                    vertical: SkyoreSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Profile Card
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
                                initials(parent?.name ?? 'PA'),
                                style: textTheme.labelLarge,
                              ),
                            ),
                            const SizedBox(width: SkyoreSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    parent?.name ?? 'Parent account',
                                    style: textTheme.titleMedium,
                                  ),
                                  Text(
                                    parent != null
                                        ? parent.phone
                                        : state.institutionName,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: SkyoreColors.onSurfaceMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: SkyoreSpacing.lg),

                      // Settings Links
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
                                    Text('Log out', style: textTheme.bodyLarge),
                                    const Icon(
                                      Icons.logout,
                                      size: 20,
                                      color: SkyoreColors.onSurfaceMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      // Destructive Action Isolated at Bottom
                      OutlinedButton(
                        onPressed: () =>
                            context.push(SkyoreRoutes.deleteAccount),
                        style: OutlinedButton.styleFrom(
                          backgroundColor:
                              SkyoreColors.statusOverdue.withOpacity(0.15),
                          foregroundColor: SkyoreColors.statusOverdue,
                          side: BorderSide(
                            color: SkyoreColors.statusOverdue.withOpacity(0.30),
                          ),
                        ),
                        child: const Text('Delete account'),
                      ),
                    ],
                  ),
                ),
              ),
              const ParentTabBar(currentIndex: 3),
            ],
          ),
        ),
      ),
    );
  }
}
