import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../router/app_router.dart';
import '../../theme/skyore_theme.dart';

/// Matches `screens/auth-check-email/CheckYourEmail.html`.
class CheckYourEmailScreen extends StatefulWidget {
  const CheckYourEmailScreen({super.key, this.email});

  final String? email;

  @override
  State<CheckYourEmailScreen> createState() => _CheckYourEmailScreenState();
}

class _CheckYourEmailScreenState extends State<CheckYourEmailScreen> {
  bool _resent = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final displayEmail = (widget.email?.trim().isNotEmpty ?? false)
        ? widget.email!.trim()
        : 'your email';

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
                      'Check your email',
                      style: textTheme.displayMedium?.copyWith(
                        color: SkyoreColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Text.rich(
                      TextSpan(
                        text: 'We sent a verification link to ',
                        style: textTheme.bodyLarge?.copyWith(
                          color: SkyoreColors.onSurfaceMuted,
                        ),
                        children: [
                          TextSpan(
                            text: displayEmail,
                            style: const TextStyle(
                              color: SkyoreColors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    StormyGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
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
                                  Icons.mark_email_read_outlined,
                                  color: SkyoreColors.link,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: SkyoreSpacing.md),
                              Expanded(
                                child: Text(
                                  'Open the link in your inbox to finish setting up your institution.',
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
                          const SizedBox(height: SkyoreSpacing.sm),
                          OutlinedButton(
                            onPressed: () {
                              setState(() => _resent = true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Verification link resent to $displayEmail',
                                  ),
                                ),
                              );
                            },
                            child: Text(
                              _resent ? 'Email resent' : 'Resend email',
                            ),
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
