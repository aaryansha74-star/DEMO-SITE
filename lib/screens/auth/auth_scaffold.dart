import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/skyore_theme.dart';

/// Shared full-bleed Stormy Waters layout for all Auth screens.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.cardChild,
    this.showBackButton = false,
    this.onBrandDoubleTap,
    this.footer,
  });

  final String title;
  final String subtitle;
  final Widget cardChild;
  final bool showBackButton;
  final VoidCallback? onBrandDoubleTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: StormyFullBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: SingleChildScrollView(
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
                        if (showBackButton)
                          IconButton(
                            onPressed: () => context.pop(),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withOpacity(0.15),
                              side: BorderSide(
                                color: Colors.white.withOpacity(0.30),
                              ),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.arrow_back, size: 20),
                          )
                        else
                          GestureDetector(
                            onDoubleTap: onBrandDoubleTap,
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  'assets/skyore-mark.png',
                                  width: 22,
                                  height: 22,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Skyore',
                                  style: textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (showBackButton)
                          Text(
                            'Skyore',
                            style: textTheme.labelSmall?.copyWith(
                              color: Colors.white.withOpacity(0.95),
                              letterSpacing: 0.5,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Text(
                      title,
                      style: textTheme.displayMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: SkyoreSpacing.xs),
                    Text(
                      subtitle,
                      style: textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withOpacity(0.95),
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    StormyGlassCard(child: cardChild),
                    if (footer != null) ...[
                      const SizedBox(height: SkyoreSpacing.lg),
                      footer!,
                    ],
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
