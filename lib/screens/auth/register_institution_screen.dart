import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/legal_sheet.dart';
import '../../widgets/skyore_widgets.dart';
import 'auth_scaffold.dart';

class RegisterInstitutionScreen extends StatefulWidget {
  const RegisterInstitutionScreen({super.key});

  @override
  State<RegisterInstitutionScreen> createState() =>
      _RegisterInstitutionScreenState();
}

class _RegisterInstitutionScreenState extends State<RegisterInstitutionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _instController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedLegal = false;
  String? _serverEmailError;

  @override
  void dispose() {
    _instController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverEmailError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedLegal) {
      showSkyoreToast(
        context,
        'Accept the Privacy Policy and Terms of Service to register',
        tone: SkyoreToastTone.error,
      );
      return;
    }

    final res = await context.read<AppState>().registerInstitution(
          institutionName: _instController.text.trim(),
          adminName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    if (!mounted) return;
    if (res.error != null) {
      setState(() => _serverEmailError = res.error);
      _formKey.currentState?.validate();
      showSkyoreToast(context, 'Email already registered', tone: SkyoreToastTone.error);
      return;
    }
    if (res.institution != null) {
      context.go('${SkyoreRoutes.pendingApproval}?instId=${Uri.encodeComponent(res.institution!.id)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isLoading = appState.isLoading;
    final textTheme = Theme.of(context).textTheme;

    return AuthScaffold(
      showBackButton: true,
      title: 'Register your institution',
      subtitle: 'Set up your tuition centre admin account.',
      cardChild: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Institution name', style: textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: _instController,
              inputFormatters: SkyoreValidators.alphaOnlyFormatters(),
              decoration: InputDecoration(
                hintText: 'My Institution',
                fillColor: Colors.white.withOpacity(0.85),
              ),
              validator: (v) =>
                  SkyoreValidators.validateName(v, label: 'Institution name'),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('Your name', style: textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: _nameController,
              inputFormatters: SkyoreValidators.alphaOnlyFormatters(),
              decoration: InputDecoration(
                hintText: 'Full name',
                fillColor: Colors.white.withOpacity(0.85),
              ),
              validator: (v) =>
                  SkyoreValidators.validateName(v, label: 'Your name'),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('Email', style: textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              inputFormatters: SkyoreValidators.noSpaceFormatters(),
              onChanged: (_) {
                if (_serverEmailError != null) {
                  setState(() => _serverEmailError = null);
                }
              },
              decoration: InputDecoration(
                hintText: 'you@example.com',
                fillColor: Colors.white.withOpacity(0.85),
              ),
              validator: (v) =>
                  _serverEmailError ??
                  SkyoreValidators.validateEmail(v, required: true),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('Password', style: textTheme.labelSmall),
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
              child: Text(
                isLoading ? 'Creating account…' : 'Register institution',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
