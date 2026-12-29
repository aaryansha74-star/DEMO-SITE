import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../widgets/skyore_widgets.dart';

class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({
    super.key,
    this.instId,
    this.blocked = false,
  });

  final String? instId;
  final bool blocked;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final targetId = (instId?.isNotEmpty ?? false)
        ? instId!
        : appState.session.pendingInstId;
    final matched = appState.institutions
            .where((i) => i.id == targetId)
            .firstOrNull ??
        appState.institutions.firstOrNull;
    final instName = matched?.name ?? 'My Institution';
    final instEmail = matched?.adminEmail ?? 'admin@example.com';
    final status = matched?.status ?? InstitutionStatus.pending;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: StormyFullBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SkyoreSpacing.screen,
                  vertical: SkyoreSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SkyoreBackButton(
                          light: true,
                          onPressed: () => context.go(SkyoreRoutes.login),
                        ),
                        const SkyoreBrandRow(text: 'Skyore', light: true),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      'Approval pending',
                      style:
                          textTheme.displayMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Text(
                      blocked
                          ? 'Access for $instName is currently restricted.'
                          : 'We received your registration for $instName.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withOpacity(0.90),
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    StormyGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(SkyoreSpacing.md),
                            decoration: BoxDecoration(
                              color: SkyoreColors.surfaceContainerHigh
                                  .withOpacity(0.85),
                              borderRadius:
                                  BorderRadius.circular(SkyoreRadii.button),
                              border: Border.all(
                                color: SkyoreColors.slate.withOpacity(0.20),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Institution',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: SkyoreColors.onSurfaceMuted,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        instName,
                                        textAlign: TextAlign.right,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodyLarge?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: Divider(
                                    height: 1,
                                    color:
                                        SkyoreColors.slate.withOpacity(0.15),
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Admin email',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: SkyoreColors.onSurfaceMuted,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        instEmail,
                                        textAlign: TextAlign.right,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodyMedium,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.md),
                          ElevatedButton(
                            onPressed: () {
                              if (status == InstitutionStatus.approved) {
                                showSkyoreToast(
                                  context,
                                  'Your institute is approved! You can log in now.',
                                  tone: SkyoreToastTone.success,
                                );
                                context.go(SkyoreRoutes.login);
                              } else if (status == InstitutionStatus.rejected) {
                                showSkyoreToast(
                                  context,
                                  'Request was declined by the manager.',
                                  tone: SkyoreToastTone.error,
                                );
                              } else {
                                showSkyoreToast(
                                  context,
                                  'Still pending manager review.',
                                );
                              }
                            },
                            child: const Text('Check approval status'),
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          OutlinedButton(
                            onPressed: () => context.go(SkyoreRoutes.login),
                            child: const Text('Back to log in'),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Center(
                      child: Text(
                        'Skyore Platform',
                        style: textTheme.bodyMedium?.copyWith(
                          color: SkyoreColors.onSurfaceMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
