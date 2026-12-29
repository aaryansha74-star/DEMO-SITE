import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../widgets/skyore_widgets.dart';

/// Matches `screens/manager-login/ManagerLogin.html` & `js/manager.js`.
class ManagerLoginScreen extends StatefulWidget {
  const ManagerLoginScreen({super.key});

  @override
  State<ManagerLoginScreen> createState() => _ManagerLoginScreenState();
}

class _ManagerLoginScreenState extends State<ManagerLoginScreen> {
  String? _statusMessage;
  bool _signingIn = false;

  Future<void> _signInWithProvider(String provider) async {
    if (_signingIn) return;
    setState(() {
      _signingIn = true;
      _statusMessage = null;
    });
    try {
      await context.read<AppState>().signInAsManager(provider);
      if (!mounted) return;
      showSkyoreToast(
        context,
        'Signed in via $provider (local session)',
        tone: SkyoreToastTone.success,
      );
      context.go(SkyoreRoutes.managerHome);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Sign-in failed: $e';
      });
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: StormyFullBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: SkyoreSpacing.screen,
                vertical: SkyoreSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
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
                        const SkyoreBrandRow(text: 'SKYORE', light: true),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    StormyGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: SkyoreColors.tabActivePill,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.admin_panel_settings_outlined,
                                  size: 14,
                                  color: SkyoreColors.tabActivePillText,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Platform Manager',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: SkyoreColors.tabActivePillText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          Text(
                            'Manager Portal',
                            style: textTheme.headlineLarge,
                          ),
                          const SizedBox(height: SkyoreSpacing.xs),
                          Text(
                            'Sign in to review tuition centre registrations, manage subscription quotas, and publish legal policies.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                            ),
                          ),
                          if (_statusMessage != null) ...[
                            const SizedBox(height: SkyoreSpacing.md),
                            Container(
                              padding: const EdgeInsets.all(SkyoreSpacing.sm),
                              decoration: BoxDecoration(
                                color: SkyoreColors.statusOverdue
                                    .withOpacity(0.10),
                                borderRadius:
                                    BorderRadius.circular(SkyoreRadii.md),
                                border: Border.all(
                                  color: SkyoreColors.statusOverdue
                                      .withOpacity(0.35),
                                ),
                              ),
                              child: Text(
                                _statusMessage!,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: SkyoreColors.statusOverdue,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: SkyoreSpacing.lg),
                          SizedBox(
                            height: 50,
                            child: OutlinedButton(
                              onPressed: _signingIn
                                  ? null
                                  : () => _signInWithProvider('Google'),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: SkyoreColors.onSurface,
                                side: BorderSide(
                                  color: SkyoreColors.slate.withOpacity(0.28),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(SkyoreRadii.button),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _GoogleLogo(),
                                  const SizedBox(width: 10),
                                  Text(
                                    _signingIn
                                        ? 'Signing in...'
                                        : 'Continue with Google',
                                    style: textTheme.labelLarge,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.sm),
                          SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _signingIn
                                  ? null
                                  : () => _signInWithProvider('GitHub'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SkyoreColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(SkyoreRadii.button),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.code, size: 18),
                                  const SizedBox(width: 10),
                                  Text(
                                    _signingIn
                                        ? 'Signing in...'
                                        : 'Continue with GitHub',
                                    style: textTheme.labelLarge
                                        ?.copyWith(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 14,
                                color: SkyoreColors.onSurfaceMuted,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Authenticated via Firebase Auth',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: SkyoreColors.onSurfaceMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    Text(
                      'Note: Firebase Auth project credentials are not bundled yet; choosing a provider opens a local Manager session.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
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

class _GoogleLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFF3F4F6),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: const Text(
        'G',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: Color(0xFF4285F4),
          height: 1,
        ),
      ),
    );
  }
}
