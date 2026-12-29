import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/skyore_widgets.dart';

class AddStudentStep2Screen extends StatefulWidget {
  const AddStudentStep2Screen({super.key});

  @override
  State<AddStudentStep2Screen> createState() => _AddStudentStep2ScreenState();
}

class _AddStudentStep2ScreenState extends State<AddStudentStep2Screen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<AppState>().completeAddStudentWithParent(
          parentName: _nameCtrl.text.trim(),
          parentPhone: _phoneCtrl.text.trim(),
          parentEmail: _emailCtrl.text.trim(),
        );
    if (mounted) context.go(SkyoreRoutes.accessCodesReady);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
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
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(SkyoreRoutes.studentAddStep1);
                            }
                          },
                        ),
                        Text(
                          'Step 2 of 2',
                          style: textTheme.labelSmall?.copyWith(
                            color: SkyoreColors.link,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    if (state.batches.isEmpty)
                      EmptyStateCard(
                        icon: Icons.layers_outlined,
                        title: 'Create a batch first',
                        subtitle:
                            'You need at least one batch before adding or importing students.',
                        actionLabel: '+ Create first batch',
                        onAction: () => context.push(SkyoreRoutes.batchCreate),
                      )
                    else ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: 8,
                          color: SkyoreColors.surfaceContainerHigh,
                          child: const FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: 0.75,
                            child: ColoredBox(color: SkyoreColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: SkyoreSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Student details saved · Almost done',
                            style: textTheme.bodyMedium?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                            ),
                          ),
                          Text(
                            '75%',
                            style: textTheme.labelSmall?.copyWith(
                              color: SkyoreColors.link,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SkyoreSpacing.lg),
                      Text('Parent details', style: textTheme.displayMedium),
                      const SizedBox(height: SkyoreSpacing.sm),
                      Text(
                        'Add the parent or guardian for fee access.',
                        style: textTheme.bodyLarge?.copyWith(
                          color: SkyoreColors.onSurfaceMuted,
                        ),
                      ),
                      const SizedBox(height: SkyoreSpacing.lg),
                      Container(
                        padding: const EdgeInsets.all(SkyoreSpacing.lg),
                        decoration: BoxDecoration(
                          color: SkyoreColors.surfaceContainer,
                          borderRadius:
                              BorderRadius.circular(SkyoreRadii.card),
                          border: Border.all(
                            color: SkyoreColors.slate.withOpacity(0.20),
                          ),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Parent name', style: textTheme.labelSmall),
                              const SizedBox(height: SkyoreSpacing.sm),
                              TextFormField(
                                controller: _nameCtrl,
                                inputFormatters:
                                    SkyoreValidators.alphaOnlyFormatters(),
                                decoration: const InputDecoration(
                                  hintText: 'Full name',
                                ),
                                validator: (v) => SkyoreValidators.validateName(
                                  v,
                                  label: 'Parent name',
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.md),
                              Text('Parent phone', style: textTheme.labelSmall),
                              const SizedBox(height: SkyoreSpacing.sm),
                              TextFormField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                inputFormatters:
                                    SkyoreValidators.digitsOnlyFormatters(),
                                decoration: const InputDecoration(
                                  hintText: '9820144511',
                                ),
                                validator: (v) => SkyoreValidators.validatePhone(
                                  v,
                                  required: true,
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.md),
                              Text('Email', style: textTheme.labelSmall),
                              const SizedBox(height: SkyoreSpacing.sm),
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                inputFormatters:
                                    SkyoreValidators.noSpaceFormatters(),
                                decoration: const InputDecoration(
                                  hintText: 'you@example.com',
                                ),
                                validator: (v) => SkyoreValidators.validateEmail(
                                  v,
                                  required: true,
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.lg),
                              ElevatedButton(
                                onPressed: _submit,
                                child: const Text('Save student'),
                              ),
                            ],
                          ),
                        ),
                      ),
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
