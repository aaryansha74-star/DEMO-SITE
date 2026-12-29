import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';

class RecordPaymentScreen extends StatefulWidget {
  const RecordPaymentScreen({super.key, this.feeId});
  final String? feeId;

  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends State<RecordPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amtCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _method = 'UPI';
  bool _initialized = false;
  bool _submitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final state = context.read<AppState>();
    final id = (widget.feeId?.isNotEmpty ?? false)
        ? widget.feeId!
        : state.activeData.selectedFeeId;
    final fee = state.fees.cast<FeeRecord?>().firstWhere(
          (f) => f?.id == id,
          orElse: () => state.fees.firstOrNull,
        );
    if (fee != null) {
      final remaining = (fee.amount - fee.paid).clamp(0, fee.amount);
      _amtCtrl.text = '$remaining';
    }
  }

  @override
  void dispose() {
    _amtCtrl.dispose();
    _refCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;
    final id = (widget.feeId?.isNotEmpty ?? false)
        ? widget.feeId!
        : state.activeData.selectedFeeId;
    final fee = state.fees.cast<FeeRecord?>().firstWhere(
          (f) => f?.id == id,
          orElse: () => state.fees.firstOrNull,
        );
    final student = fee != null
        ? state.students.cast<Student?>().firstWhere(
              (s) => s?.id == fee.studentId,
              orElse: () => state.students.firstOrNull,
            )
        : null;
    final batch = fee != null
        ? state.batches.cast<Batch?>().firstWhere(
              (b) => b?.id == fee.batchId,
              orElse: () => state.batches.firstOrNull,
            )
        : null;

    if (fee == null || student == null) {
      return Scaffold(
        body: StormyHalfBackground(
          child: Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(color: SkyoreColors.primary.withOpacity(0.40)),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: StormyGlassSheet(
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: SkyoreColors.slate.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: SkyoreSpacing.md),
                        const Icon(Icons.payments_outlined,
                            size: 28, color: SkyoreColors.onSurfaceMuted),
                        const SizedBox(height: SkyoreSpacing.xs),
                        Text('No fee record selected',
                            style: textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Add a student to a batch first to record payments.',
                          style: textTheme.bodyMedium
                              ?.copyWith(color: SkyoreColors.onSurfaceMuted),
                        ),
                        const SizedBox(height: SkyoreSpacing.md),
                        ElevatedButton(
                          onPressed: () => context.go(SkyoreRoutes.adminFees),
                          child: const Text('Go to Fees'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final remaining = (fee.amount - fee.paid).clamp(0, fee.amount);
    final curAmt = parseINR(_amtCtrl.text);
    final presets = <(String label, int val)>[];
    if (remaining > 0) {
      presets.add(('Full · ${fmtINR(remaining)}', remaining));
      final half = (remaining / 2).round();
      if (half > 0 && half < remaining) {
        presets.add(('50% · ${fmtINR(half)}', half));
      }
      if (remaining > 500 && half != 500) {
        presets.add(('Part · ${fmtINR(500)}', 500));
      }
    }

    return Scaffold(
      body: StormyHalfBackground(
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: SkyoreColors.primary.withOpacity(0.40)),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: StormyGlassSheet(
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 40,
                                height: 4,
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                decoration: BoxDecoration(
                                  color: SkyoreColors.slate.withOpacity(0.35),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Record payment',
                                          style: textTheme.headlineMedium),
                                      Text(
                                        '${student.name} · ${batch?.name ?? 'Batch'} (${fee.month})',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: SkyoreColors.onSurfaceMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.go(SkyoreRoutes.adminFees);
                                    }
                                  },
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    backgroundColor:
                                        SkyoreColors.surfaceContainerHigh,
                                    side: BorderSide(
                                      color:
                                          SkyoreColors.slate.withOpacity(0.20),
                                    ),
                                  ),
                                  icon: const Icon(Icons.close, size: 20),
                                ),
                              ],
                            ),
                            const SizedBox(height: SkyoreSpacing.md),

                            // Fee Breakdown 3-column summary
                            Container(
                              padding: const EdgeInsets.all(SkyoreSpacing.md),
                              decoration: BoxDecoration(
                                color: SkyoreColors.surfaceContainerHigh
                                    .withOpacity(0.80),
                                borderRadius: BorderRadius.circular(
                                  SkyoreRadii.button,
                                ),
                                border: Border.all(
                                  color: SkyoreColors.slate.withOpacity(0.20),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Due',
                                            style: textTheme.labelSmall
                                                ?.copyWith(
                                              color:
                                                  SkyoreColors.onSurfaceMuted,
                                            )),
                                        const SizedBox(height: 4),
                                        Text(
                                          fmtINR(fee.amount),
                                          style: textTheme.titleMedium,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Paid',
                                            style: textTheme.labelSmall
                                                ?.copyWith(
                                              color:
                                                  SkyoreColors.onSurfaceMuted,
                                            )),
                                        const SizedBox(height: 4),
                                        Text(
                                          fmtINR(fee.paid),
                                          style:
                                              textTheme.titleMedium?.copyWith(
                                            color: SkyoreColors.statusPaid,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Remaining',
                                            style: textTheme.labelSmall
                                                ?.copyWith(
                                              color:
                                                  SkyoreColors.onSurfaceMuted,
                                            )),
                                        const SizedBox(height: 4),
                                        Text(
                                          fmtINR(remaining),
                                          style:
                                              textTheme.titleMedium?.copyWith(
                                            color: SkyoreColors.statusPartial,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (presets.isNotEmpty) ...[
                              const SizedBox(height: SkyoreSpacing.md),
                              Text('Quick amount presets',
                                  style: textTheme.labelSmall),
                              const SizedBox(height: SkyoreSpacing.xs),
                              Row(
                                children: [
                                  for (var i = 0; i < presets.length; i++) ...[
                                    if (i > 0)
                                      const SizedBox(width: SkyoreSpacing.xs),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => setState(() {
                                          _amtCtrl.text = '${presets[i].$2}';
                                        }),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                          ),
                                          backgroundColor: curAmt ==
                                                  presets[i].$2
                                              ? SkyoreColors.link
                                                  .withOpacity(0.20)
                                              : SkyoreColors
                                                  .surfaceContainerHigh,
                                          foregroundColor:
                                              curAmt == presets[i].$2
                                                  ? SkyoreColors.link
                                                  : SkyoreColors.onSurfaceMuted,
                                          side: BorderSide(
                                            color: curAmt == presets[i].$2
                                                ? SkyoreColors.link
                                                : SkyoreColors.slate
                                                    .withOpacity(0.20),
                                          ),
                                        ),
                                        child: Text(
                                          presets[i].$1,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                            const SizedBox(height: SkyoreSpacing.md),
                            Text('Amount (₹)', style: textTheme.labelSmall),
                            const SizedBox(height: SkyoreSpacing.sm),
                            TextFormField(
                              controller: _amtCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: SkyoreValidators
                                  .digitsOnlyFormatters(maxLen: 7),
                              onChanged: (_) => setState(() {}),
                              style: textTheme.titleMedium,
                              validator: (v) => parseINR(v) <= 0
                                  ? 'Enter a valid amount greater than ₹0'
                                  : null,
                            ),
                            const SizedBox(height: SkyoreSpacing.md),
                            Text('Payment method', style: textTheme.labelSmall),
                            const SizedBox(height: SkyoreSpacing.sm),
                            Row(
                              children: [
                                for (final m in const ['Cash', 'UPI', 'Bank'])
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            setState(() => _method = m),
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: _method == m
                                              ? SkyoreColors.link
                                                  .withOpacity(0.20)
                                              : SkyoreColors
                                                  .surfaceContainerHigh,
                                          foregroundColor: _method == m
                                              ? SkyoreColors.link
                                              : SkyoreColors.onSurfaceMuted,
                                          side: BorderSide(
                                            color: _method == m
                                                ? SkyoreColors.link
                                                : SkyoreColors.slate
                                                    .withOpacity(0.20),
                                          ),
                                        ),
                                        child: Text(m),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: SkyoreSpacing.md),
                            Text(
                              'Reference (optional)',
                              style: textTheme.labelSmall,
                            ),
                            const SizedBox(height: SkyoreSpacing.sm),
                            TextFormField(
                              controller: _refCtrl,
                              decoration: const InputDecoration(
                                hintText: 'UPI ref / txn ID',
                              ),
                            ),
                            const SizedBox(height: SkyoreSpacing.md),
                            Text('Notes (optional)', style: textTheme.labelSmall),
                            const SizedBox(height: SkyoreSpacing.sm),
                            TextFormField(
                              controller: _noteCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Optional note',
                              ),
                            ),
                            const SizedBox(height: SkyoreSpacing.md),
                            ElevatedButton(
                              onPressed: _submitting
                                  ? null
                                  : () async {
                                      if (!(_formKey.currentState?.validate() ??
                                          false)) {
                                        return;
                                      }
                                      setState(() => _submitting = true);
                                      final payAmt = parseINR(_amtCtrl.text);
                                      final rcp =
                                          await state.recordManualPayment(
                                        fee: fee,
                                        amount: payAmt,
                                        method: _method,
                                        ref: _refCtrl.text.trim(),
                                        note: _noteCtrl.text.trim(),
                                      );
                                      if (mounted) {
                                        context.go(
                                          '${SkyoreRoutes.receipt}?receiptId=${Uri.encodeComponent(rcp.id)}',
                                        );
                                      }
                                    },
                              child: Text(
                                _submitting
                                    ? 'Recording…'
                                    : 'Record ${fmtINR(curAmt)} payment',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
