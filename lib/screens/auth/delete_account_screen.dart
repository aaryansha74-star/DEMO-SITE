import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';

class DeleteAccountScreen extends StatelessWidget {
  const DeleteAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final instName = context.watch<AppState>().institutionName;

    return Scaffold(
      body: StormyHalfBackground(
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                color: SkyoreColors.primary.withOpacity(0.40),
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SkyoreSpacing.screen,
                    ),
                    child: StormyGlassCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Delete account?',
                            style: textTheme.headlineMedium,
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          Text(
                            'Your login and personal profile will be removed. $instName will keep existing payment records and receipts for accounting.',
                            style: textTheme.bodyLarge?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.lg),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () =>
                                      context.go(SkyoreRoutes.parentAccount),
                                  child: const Text('Cancel'),
                                ),
                              ),
                              const SizedBox(width: SkyoreSpacing.sm),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    await context
                                        .read<AppState>()
                                        .deleteCurrentParentAccount();
                                    if (context.mounted) {
                                      context.go(SkyoreRoutes.login);
                                    }
                                  },
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: SkyoreColors.statusOverdue
                                        .withOpacity(0.15),
                                    foregroundColor: SkyoreColors.statusOverdue,
                                    side: BorderSide(
                                      color: SkyoreColors.statusOverdue
                                          .withOpacity(0.30),
                                    ),
                                  ),
                                  child: const Text('Delete account'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
