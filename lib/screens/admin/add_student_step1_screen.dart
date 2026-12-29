import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/skyore_widgets.dart';

class AddStudentStep1Screen extends StatefulWidget {
  const AddStudentStep1Screen({super.key, this.batchId});
  final String? batchId;

  @override
  State<AddStudentStep1Screen> createState() => _AddStudentStep1ScreenState();
}

class _AddStudentStep1ScreenState extends State<AddStudentStep1Screen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _gradeCtrl = TextEditingController();
  final _subjCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _selectedBatchId = '';
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final state = context.read<AppState>();
    final quota = state.checkActiveQuota(kind: 'student', extraCount: 1);
    if (!quota.allowed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showSkyoreToast(context, quota.reason, tone: SkyoreToastTone.error);
        context.go(SkyoreRoutes.adminStudents);
      });
      return;
    }
    if (state.batches.isNotEmpty) {
      final draft = state.draftStudent;
      final reqId = widget.batchId ?? state.activeData.selectedBatchId;
      if (draft != null && state.batches.any((b) => b.id == draft.batchId)) {
        _selectedBatchId = draft.batchId;
        _nameCtrl.text = draft.name;
        _gradeCtrl.text = draft.grade;
        _subjCtrl.text = draft.subjects;
        _phoneCtrl.text = draft.phone;
      } else if (reqId.isNotEmpty && state.batches.any((b) => b.id == reqId)) {
        _selectedBatchId = reqId;
      } else {
        _selectedBatchId = state.batches.first.id;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _gradeCtrl.dispose();
    _subjCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final effectiveBatchId = state.batches.any((b) => b.id == _selectedBatchId)
        ? _selectedBatchId
        : (state.batches.isNotEmpty ? state.batches.first.id : '');
    await state.setDraftStudent(
      DraftStudent(
        name: _nameCtrl.text.trim(),
        grade: _gradeCtrl.text.trim(),
        subjects: _subjCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        batchId: effectiveBatchId,
      ),
      selectedBatchId: effectiveBatchId,
    );
    if (mounted) context.push(SkyoreRoutes.studentAddStep2);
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
                              context.go(SkyoreRoutes.adminStudents);
                            }
                          },
                        ),
                        Text(
                          'Step 1 of 2',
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
                            widthFactor: 0.5,
                            child: ColoredBox(color: SkyoreColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: SkyoreSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Batch ready · Student details next',
                            style: textTheme.bodyMedium?.copyWith(
                              color: SkyoreColors.onSurfaceMuted,
                            ),
                          ),
                          Text(
                            '50%',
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
                      Text('Add student', style: textTheme.displayMedium),
                      const SizedBox(height: SkyoreSpacing.sm),
                      Text(
                        'Enter student details to enrol in the batch.',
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
                              Text('Batch', style: textTheme.labelSmall),
                              const SizedBox(height: SkyoreSpacing.sm),
                              DropdownButtonFormField<String>(
                                value: _selectedBatchId.isNotEmpty
                                    ? _selectedBatchId
                                    : state.batches.first.id,
                                items: state.batches
                                    .map((b) => DropdownMenuItem(
                                          value: b.id,
                                          child: Text(
                                            '${b.name} (${fmtINR(b.fee)}/mo)',
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (v) => setState(
                                  () => _selectedBatchId = v ?? '',
                                ),
                                validator: (v) => (v == null || v.isEmpty)
                                    ? 'Select a batch first'
                                    : null,
                              ),
                              const SizedBox(height: SkyoreSpacing.md),
                              Text('Student name', style: textTheme.labelSmall),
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
                                  label: 'Student name',
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.md),
                              Text('Class', style: textTheme.labelSmall),
                              const SizedBox(height: SkyoreSpacing.sm),
                              TextFormField(
                                controller: _gradeCtrl,
                                decoration: const InputDecoration(
                                  hintText: 'e.g. Class 10',
                                ),
                                validator: (v) =>
                                    SkyoreValidators.validateRequiredText(
                                  v,
                                  'Class',
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.md),
                              Text('Subjects', style: textTheme.labelSmall),
                              const SizedBox(height: SkyoreSpacing.sm),
                              TextFormField(
                                controller: _subjCtrl,
                                decoration: const InputDecoration(
                                  hintText: 'e.g. Physics, Chemistry, Maths',
                                ),
                                validator: (v) =>
                                    SkyoreValidators.validateRequiredText(
                                  v,
                                  'Subjects',
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.md),
                              Text(
                                'Phone (optional)',
                                style: textTheme.labelSmall,
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                              TextFormField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                inputFormatters:
                                    SkyoreValidators.digitsOnlyFormatters(),
                                decoration: const InputDecoration(
                                  hintText: '9820144510',
                                ),
                                validator: (v) => SkyoreValidators.validatePhone(
                                  v,
                                  required: false,
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.lg),
                              ElevatedButton(
                                onPressed: _submit,
                                child: const Text('Continue to parent details'),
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
