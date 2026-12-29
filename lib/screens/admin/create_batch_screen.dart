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

class CreateBatchScreen extends StatefulWidget {
  const CreateBatchScreen({super.key, this.batchId});
  final String? batchId;

  @override
  State<CreateBatchScreen> createState() => _CreateBatchScreenState();
}

class _CreateBatchScreenState extends State<CreateBatchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _subjCtrl = TextEditingController();
  final _schedCtrl = TextEditingController();
  final _feeCtrl = TextEditingController();
  final _dueCtrl = TextEditingController();
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (widget.batchId != null && widget.batchId!.isNotEmpty) {
      final state = context.read<AppState>();
      final existing = state.batches.cast<Batch?>().firstWhere(
            (b) => b?.id == widget.batchId,
            orElse: () => null,
          );
      if (existing != null) {
        _nameCtrl.text = existing.name;
        _subjCtrl.text = existing.subject;
        _schedCtrl.text = existing.schedule;
        _feeCtrl.text = '${existing.fee}';
        _dueCtrl.text = '${existing.dueDay.clamp(1, 28)}';
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subjCtrl.dispose();
    _schedCtrl.dispose();
    _feeCtrl.dispose();
    _dueCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final isEdit = widget.batchId != null && widget.batchId!.isNotEmpty;
    final saved = await state.saveBatch(
      batchId: widget.batchId,
      name: _nameCtrl.text.trim(),
      subject: _subjCtrl.text.trim(),
      schedule: _schedCtrl.text.trim(),
      fee: parseINR(_feeCtrl.text),
      dueDay: int.parse(_dueCtrl.text.trim()),
    );
    if (!mounted) return;
    if (isEdit) {
      context.go(SkyoreRoutes.adminBatches);
    } else {
      context.go(
        '${SkyoreRoutes.batchDetail}?batchId=${Uri.encodeComponent(saved.id)}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.batchId != null && widget.batchId!.isNotEmpty;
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
                              context.go(SkyoreRoutes.adminBatches);
                            }
                          },
                        ),
                        const SkyoreBrandRow(text: 'Skyore'),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Text(
                      isEdit ? 'Edit batch' : 'Create batch',
                      style: textTheme.displayMedium,
                    ),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Text(
                      isEdit
                          ? 'Update schedule, monthly fee, or preferred pay day.'
                          : 'Set up schedule, monthly fee, and preferred pay day.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Container(
                      padding: const EdgeInsets.all(SkyoreSpacing.lg),
                      decoration: BoxDecoration(
                        color: SkyoreColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(SkyoreRadii.card),
                        border: Border.all(
                          color: SkyoreColors.slate.withOpacity(0.20),
                        ),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Batch name', style: textTheme.labelSmall),
                            const SizedBox(height: SkyoreSpacing.sm),
                            TextFormField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                hintText: 'e.g. Biology NEET 26',
                              ),
                              validator: (v) =>
                                  SkyoreValidators.validateRequiredText(
                                v,
                                'Batch name',
                              ),
                            ),
                            const SizedBox(height: SkyoreSpacing.md),
                            Text('Subject', style: textTheme.labelSmall),
                            const SizedBox(height: SkyoreSpacing.sm),
                            TextFormField(
                              controller: _subjCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Physics, Chemistry, Biology',
                              ),
                              validator: (v) =>
                                  SkyoreValidators.validateRequiredText(
                                v,
                                'Subjects',
                              ),
                            ),
                            const SizedBox(height: SkyoreSpacing.md),
                            Text('Schedule', style: textTheme.labelSmall),
                            const SizedBox(height: SkyoreSpacing.sm),
                            TextFormField(
                              controller: _schedCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Mon, Wed, Fri · 4:00 PM',
                              ),
                              validator: (v) =>
                                  SkyoreValidators.validateRequiredText(
                                v,
                                'Schedule',
                              ),
                            ),
                            const SizedBox(height: SkyoreSpacing.md),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Monthly fee (₹)',
                                        style: textTheme.labelSmall,
                                      ),
                                      const SizedBox(height: SkyoreSpacing.sm),
                                      TextFormField(
                                        controller: _feeCtrl,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: SkyoreValidators
                                            .digitsOnlyFormatters(maxLen: 7),
                                        decoration: const InputDecoration(
                                          hintText: '2,000',
                                        ),
                                        validator: (v) => parseINR(v) <= 0
                                            ? 'Enter a monthly fee amount'
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: SkyoreSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Preferred pay day',
                                        style: textTheme.labelSmall,
                                      ),
                                      const SizedBox(height: SkyoreSpacing.sm),
                                      TextFormField(
                                        controller: _dueCtrl,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: SkyoreValidators
                                            .digitsOnlyFormatters(maxLen: 2),
                                        decoration: const InputDecoration(
                                          hintText: '5',
                                        ),
                                        validator: (v) {
                                          final d =
                                              int.tryParse((v ?? '').trim());
                                          if (d == null || d < 1 || d > 28) {
                                            return 'Choose 1–28';
                                          }
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: SkyoreSpacing.lg),
                            ElevatedButton(
                              onPressed: _submit,
                              child: Text(
                                isEdit ? 'Save changes' : 'Create batch',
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
