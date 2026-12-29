import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../router/app_router.dart';
import '../../theme/skyore_theme.dart';

/// Matches `screens/auth-parent-help/ParentResetHelp.html`.
class ParentResetHelpScreen extends StatelessWidget {
  const ParentResetHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: StormyHalfBackground(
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
                        IconButton(
                          onPressed: () => context.go(SkyoreRoutes.login),
                          style: IconButton.styleFrom(
                            backgroundColor: SkyoreColors.surfaceContainer,
                            side: BorderSide(
                              color: SkyoreColors.slate.withOpacity(0.25),
                            ),
                            foregroundColor: SkyoreColors.onSurface,
                          ),
                          icon: const Icon(Icons.arrow_back, size: 20),
                        ),
                        Text(
                          'Skyore',
                          style: textTheme.labelSmall?.copyWith(
                            color: SkyoreColors.onSurfaceMuted,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      'Parent access',
                      style: textTheme.displayMedium?.copyWith(
                        color: SkyoreColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Text(
                      'Ask your institution to reset your access.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    StormyGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: SkyoreColors.surfaceContainer,
                                  border: Border.all(
                                    color: SkyoreColors.slate
                                        .withOpacity(0.25),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.help_outline,
                                  color: SkyoreColors.link,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: SkyoreSpacing.md),
                              Expanded(
                                child: Text(
                                  'Once they generate a new one-time access code for you, use “First time? Use your access code” on the login screen.',
                                  style: textTheme.bodyLarge?.copyWith(
                                    color: SkyoreColors.onSurfaceMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SkyoreSpacing.lg),
                          ElevatedButton(
                            onPressed: () => context.go(SkyoreRoutes.login),
                            child: const Text('Back to log in'),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Center(
                      child: Text(
                        'Skyore',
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
