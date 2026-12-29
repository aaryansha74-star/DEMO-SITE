import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/skyore_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _sending = true);
    final found = await context
        .read<AppState>()
        .initiatePasswordReset(_emailController.text.trim());
    if (!mounted) return;
    setState(() => _sending = false);
    if (!found) {
      showSkyoreToast(
        context,
        'If an account exists for this email, a reset link has been sent.',
      );
      return;
    }
    context.push('${SkyoreRoutes.setNewPassword}?sent=1');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: StormyHalfBackground(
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
                        SkyoreBackButton(
                          onPressed: () => context.go(SkyoreRoutes.login),
                        ),
                        const SkyoreBrandRow(text: 'Skyore'),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Text('Reset password', style: textTheme.displayMedium),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Text(
                      'Enter your institution admin email and we will send you a password reset link.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    StormyGlassCard(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Email', style: textTheme.labelSmall),
                            const SizedBox(height: SkyoreSpacing.xs),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              inputFormatters:
                                  SkyoreValidators.noSpaceFormatters(),
                              decoration: InputDecoration(
                                hintText: 'you@example.com',
                                fillColor: Colors.white.withOpacity(0.90),
                              ),
                              validator: (v) => SkyoreValidators.validateEmail(
                                v,
                                required: true,
                              ),
                            ),
                            const SizedBox(height: SkyoreSpacing.lg),
                            ElevatedButton(
                              onPressed: _sending ? null : _submit,
                              child: Text(
                                _sending ? 'Sending link…' : 'Send reset link',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    Center(
                      child: TextButton(
                        onPressed: () =>
                            context.push(SkyoreRoutes.parentResetHelp),
                        style: TextButton.styleFrom(
                          foregroundColor: SkyoreColors.link,
                          minimumSize: const Size(0, 48),
                        ),
                        child: const Text(
                          'Parent or guardian? See how to reset access',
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
