import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/legal_sheet.dart';
import '../../widgets/skyore_widgets.dart';
import 'auth_scaffold.dart';

class ActivateAccountScreen extends StatefulWidget {
  const ActivateAccountScreen({super.key});

  @override
  State<ActivateAccountScreen> createState() => _ActivateAccountScreenState();
}

class _ActivateAccountScreenState extends State<ActivateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedLegal = false;
  String? _serverCodeError;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverCodeError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedLegal) {
      showSkyoreToast(
        context,
        'Accept the Privacy Policy and Terms of Service to activate',
        tone: SkyoreToastTone.error,
      );
      return;
    }

    final err = await context.read<AppState>().activateAccount(
          email: _emailController.text.trim(),
          accessCode: _codeController.text.trim(),
          password: _passwordController.text,
        );
    if (err != null && mounted) {
      setState(() => _serverCodeError = err);
      _formKey.currentState?.validate();
      showSkyoreToast(context, err, tone: SkyoreToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isLoading = appState.isLoading;
    final textTheme = Theme.of(context).textTheme;

    return AuthScaffold(
      showBackButton: true,
      title: 'Activate account',
      subtitle:
          'Enter the email and one-time access code shared by your tuition centre.',
      cardChild: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Email', style: textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              inputFormatters: SkyoreValidators.noSpaceFormatters(),
              decoration: InputDecoration(
                hintText: 'you@example.com',
                fillColor: Colors.white.withOpacity(0.85),
              ),
              validator: (v) => SkyoreValidators.validateEmail(v, required: true),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('Access code', style: textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: _codeController,
              inputFormatters: SkyoreValidators.accessCodeFormatters(),
              onChanged: (_) {
                if (_serverCodeError != null) {
                  setState(() => _serverCodeError = null);
                }
              },
              decoration: InputDecoration(
                hintText: 'SKY-0000',
                fillColor: Colors.white.withOpacity(0.85),
              ),
              validator: (v) =>
                  _serverCodeError ?? SkyoreValidators.validateAccessCode(v),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('New password', style: textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              inputFormatters:
                  SkyoreValidators.alphanumericPasswordFormatters(),
              decoration: InputDecoration(
                hintText: 'Minimum 8 letters or numbers',
                fillColor: Colors.white.withOpacity(0.85),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: SkyoreColors.onSurfaceMuted,
                  ),
                ),
              ),
              validator: (v) => SkyoreValidators.validatePassword(v),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('Confirm password', style: textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: _confirmController,
              obscureText: _obscureConfirm,
              inputFormatters:
                  SkyoreValidators.alphanumericPasswordFormatters(),
              decoration: InputDecoration(
                hintText: 'Re-enter password',
                fillColor: Colors.white.withOpacity(0.85),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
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
            const SizedBox(height: SkyoreSpacing.md),
            Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _acceptedLegal,
                    onChanged: (v) =>
                        setState(() => _acceptedLegal = v ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () =>
                            setState(() => _acceptedLegal = !_acceptedLegal),
                        child: Text(
                          'I accept the ',
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            color: SkyoreColors.link,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => showLegalSheet(
                          context,
                          isPrivacy: true,
                          legalDocs: appState.legalDocs,
                          institutionName: appState.institutionName,
                        ),
                        child: Text(
                          'Privacy Policy',
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            color: SkyoreColors.link,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            setState(() => _acceptedLegal = !_acceptedLegal),
                        child: Text(
                          ' and ',
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            color: SkyoreColors.link,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => showLegalSheet(
                          context,
                          isPrivacy: false,
                          legalDocs: appState.legalDocs,
                          institutionName: appState.institutionName,
                        ),
                        child: Text(
                          'Terms of Service',
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            color: SkyoreColors.link,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: SkyoreSpacing.lg),
            ElevatedButton(
              onPressed: isLoading ? null : _submit,
              child: Text(isLoading ? 'Activating…' : 'Activate account'),
            ),
          ],
        ),
      ),
    );
  }
}
