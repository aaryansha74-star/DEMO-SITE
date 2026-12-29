import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/legal_sheet.dart';
import '../../widgets/skyore_widgets.dart';
import 'auth_scaffold.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  UserRole _selectedRole = UserRole.admin;
  bool _obscurePassword = true;
  bool _acceptedLegal = false;
  String? _formAlert;
  String? _serverIdentifierError;
  String? _serverPasswordError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notice = context.read<AppState>().takePendingRouteNotice();
      if (notice.isNotEmpty) {
        showSkyoreToast(context, notice, tone: SkyoreToastTone.success);
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _formAlert = null;
      _serverIdentifierError = null;
      _serverPasswordError = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedLegal) {
      showSkyoreToast(
        context,
        'Accept the Privacy Policy and Terms of Service to continue',
        tone: SkyoreToastTone.error,
      );
      setState(() {
        _formAlert = 'Please accept the Privacy Policy and Terms of Service';
      });
      return;
    }

    final appState = context.read<AppState>();
    final outcome = await appState.login(
      role: _selectedRole,
      identifier: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;

    if (outcome.success) return;

    if (outcome.multiMatches.isNotEmpty) {
      await _showChooseInstituteSheet(appState, outcome.multiMatches);
      return;
    }

    final err = outcome.error ?? 'Login failed';
    if (outcome.fieldErrorTarget == 'identifier') {
      setState(() => _serverIdentifierError = err);
      _formKey.currentState?.validate();
      showSkyoreToast(context, err, tone: SkyoreToastTone.error);
    } else if (outcome.fieldErrorTarget == 'password') {
      setState(() => _serverPasswordError = err);
      _formKey.currentState?.validate();
      showSkyoreToast(context, err, tone: SkyoreToastTone.error);
    } else {
      setState(() => _formAlert = err);
      showSkyoreToast(context, err, tone: SkyoreToastTone.error);
    }
  }

  Future<void> _showChooseInstituteSheet(
    AppState appState,
    List<LoginMatch> matches,
  ) async {
    await openSkyoreSheet<void>(
      context,
      title: 'Choose your institute',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Your account belongs to multiple institutes. Select which one to open.',
            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                ),
          ),
          const SizedBox(height: SkyoreSpacing.md),
          for (final m in matches) ...[
            Material(
              color: SkyoreColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(SkyoreRadii.button),
              child: InkWell(
                borderRadius: BorderRadius.circular(SkyoreRadii.button),
                onTap: () async {
                  Navigator.pop(ctx);
                  final res = await appState.completeLogin(
                    role: _selectedRole,
                    inst: m.institution,
                    userId: m.userId,
                  );
                  if (!res.success && mounted) {
                    setState(() => _formAlert = res.error);
                    showSkyoreToast(
                      context,
                      res.error ?? 'Unable to open institute',
                      tone: SkyoreToastTone.error,
                    );
                  }
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: SkyoreSpacing.md,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(SkyoreRadii.button),
                    border: Border.all(
                      color: SkyoreColors.slate.withOpacity(0.20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          m.institution.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(width: SkyoreSpacing.sm),
                      StatusBadge(label: m.institution.status.label),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: SkyoreSpacing.xs),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isLoading = appState.isLoading;
    final textTheme = Theme.of(context).textTheme;

    return AuthScaffold(
      title: 'Log in',
      subtitle: 'Sign in to your account.',
      onBrandDoubleTap: () => context.push(SkyoreRoutes.managerLogin),
      cardChild: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: SkyoreColors.slate.withOpacity(0.15),
                borderRadius: BorderRadius.circular(SkyoreRadii.button),
                border: Border.all(
                  color: SkyoreColors.slate.withOpacity(0.20),
                ),
              ),
              child: Row(
                children: [
                  UserRole.parent,
                  UserRole.teacher,
                  UserRole.admin,
                ].map((role) {
                  final active = role == _selectedRole;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _selectedRole = role;
                        _formAlert = null;
                        _serverIdentifierError = null;
                        _serverPasswordError = null;
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        constraints: const BoxConstraints(minHeight: 44),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color:
                              active ? SkyoreColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(SkyoreRadii.md),
                        ),
                        child: Text(
                          role.label,
                          style: textTheme.labelSmall?.copyWith(
                            color: active
                                ? SkyoreColors.onPrimary
                                : const Color(0xFF3B4754),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (_formAlert != null) ...[
              const SizedBox(height: SkyoreSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: SkyoreSpacing.md,
                  vertical: SkyoreSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: SkyoreColors.statusOverdue.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(SkyoreRadii.button),
                  border: Border.all(
                    color: SkyoreColors.statusOverdue.withOpacity(0.25),
                  ),
                ),
                child: Text(
                  _formAlert!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: SkyoreColors.statusOverdue,
                  ),
                ),
              ),
            ],
            const SizedBox(height: SkyoreSpacing.md),
            Text(
              'Email',
              style:
                  textTheme.labelSmall?.copyWith(color: const Color(0xFF2D3844)),
            ),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              inputFormatters: SkyoreValidators.noSpaceFormatters(),
              onChanged: (_) {
                if (_serverIdentifierError != null || _formAlert != null) {
                  setState(() {
                    _serverIdentifierError = null;
                    _formAlert = null;
                  });
                }
              },
              decoration: InputDecoration(
                hintText: 'you@example.com',
                fillColor: Colors.white.withOpacity(0.85),
              ),
              validator: (v) =>
                  _serverIdentifierError ??
                  (_selectedRole == UserRole.admin
                      ? SkyoreValidators.validateEmail(v)
                      : SkyoreValidators.validateEmailOrUsername(v)),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text(
              'Password',
              style:
                  textTheme.labelSmall?.copyWith(color: const Color(0xFF2D3844)),
            ),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              inputFormatters:
                  SkyoreValidators.alphanumericPasswordFormatters(allowAt: true),
              onChanged: (_) {
                if (_serverPasswordError != null || _formAlert != null) {
                  setState(() {
                    _serverPasswordError = null;
                    _formAlert = null;
                  });
                }
              },
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Enter password',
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
              validator: (v) =>
                  _serverPasswordError ??
                  SkyoreValidators.validatePassword(
                    v,
                    minLength: 4,
                    allowAt: true,
                  ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push(SkyoreRoutes.forgotPassword),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF3B4754),
                  minimumSize: const Size(0, 44),
                ),
                child: const Text('Forgot password?'),
              ),
            ),
            Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _acceptedLegal,
                    onChanged: (v) => setState(() {
                      _acceptedLegal = v ?? false;
                      _formAlert = null;
                    }),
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
                            color: const Color(0xFF2D3844),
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
                            color: const Color(0xFF2D3844),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: SkyoreSpacing.md),
            ElevatedButton(
              onPressed: isLoading ? null : _submit,
              child: isLoading
                  ? const Text('Logging in…')
                  : const Text('Log in'),
            ),
          ],
        ),
      ),
      footer: Column(
        children: [
          if (_selectedRole != UserRole.admin)
            TextButton(
              onPressed: () => context.push(SkyoreRoutes.activate),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF3B4754),
                minimumSize: const Size(0, 48),
              ),
              child: const Text('First time? Use your access code'),
            ),
          if (_selectedRole == UserRole.admin)
            TextButton(
              onPressed: () => context.push(SkyoreRoutes.register),
              style: TextButton.styleFrom(
                foregroundColor: SkyoreColors.link,
                minimumSize: const Size(0, 48),
              ),
              child: const Text('Register your institution'),
            ),
        ],
      ),
    );
  }
}
