import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/skyore_widgets.dart';

class SetNewPasswordScreen extends StatefulWidget {
  const SetNewPasswordScreen({super.key, this.sent = false});
  final bool sent;

  @override
  State<SetNewPasswordScreen> createState() => _SetNewPasswordScreenState();
}

class _SetNewPasswordScreenState extends State<SetNewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    if (widget.sent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showSkyoreToast(context, 'Reset link opened');
      });
    }
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _updating = true);
    await context
        .read<AppState>()
        .completePasswordReset(_passwordController.text);
    if (!mounted) return;
    context.go(SkyoreRoutes.login);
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
                          onPressed: () =>
                              context.go(SkyoreRoutes.forgotPassword),
                        ),
                        const SkyoreBrandRow(text: 'Skyore'),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Text('Set new password', style: textTheme.displayMedium),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Text(
                      'Choose a strong new password for your admin account.',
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
                            Text('New password', style: textTheme.labelSmall),
                            const SizedBox(height: SkyoreSpacing.xs),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              inputFormatters: SkyoreValidators
                                  .alphanumericPasswordFormatters(),
                              decoration: InputDecoration(
                                hintText: 'Minimum 8 letters or numbers',
                                fillColor: Colors.white.withOpacity(0.90),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() =>
                                      _obscurePassword = !_obscurePassword),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                    color: SkyoreColors.onSurfaceMuted,
                                  ),
                                ),
                              ),
                              validator: (v) =>
                                  SkyoreValidators.validatePassword(v),
                            ),
                            const SizedBox(height: SkyoreSpacing.md),
                            Text(
                              'Confirm password',
                              style: textTheme.labelSmall,
                            ),
                            const SizedBox(height: SkyoreSpacing.xs),
                            TextFormField(
                              controller: _confirmController,
                              obscureText: _obscureConfirm,
                              inputFormatters: SkyoreValidators
                                  .alphanumericPasswordFormatters(),
                              decoration: InputDecoration(
                                hintText: 'Re-enter password',
                                fillColor: Colors.white.withOpacity(0.90),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                      () => _obscureConfirm = !_obscureConfirm),
                                  icon: Icon(
                                    _obscureConfirm
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                    color: SkyoreColors.onSurfaceMuted,
                                  ),
                                ),
                              ),
                              validator: (v) {
                                final base = SkyoreValidators.validatePassword(
                                  v,
                                  label: 'Confirm password',
                                );
                                if (base != null) return base;
                                if (v != _passwordController.text) {
                                  return 'Passwords do not match';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: SkyoreSpacing.lg),
                            ElevatedButton(
                              onPressed: _updating ? null : _submit,
                              child: Text(
                                _updating ? 'Updating…' : 'Update password',
                              ),
                            ),
                          ],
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
