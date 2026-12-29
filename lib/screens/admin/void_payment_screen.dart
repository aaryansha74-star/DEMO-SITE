import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';

class VoidPaymentScreen extends StatefulWidget {
  const VoidPaymentScreen({super.key, this.receiptId});
  final String? receiptId;

  @override
  State<VoidPaymentScreen> createState() => _VoidPaymentScreenState();
}

class _VoidPaymentScreenState extends State<VoidPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;
    final id = (widget.receiptId?.isNotEmpty ?? false)
        ? widget.receiptId!
        : state.activeData.selectedReceiptId;
    final rcp = id.isNotEmpty
        ? state.receipts.cast<PaymentReceipt?>().firstWhere(
              (r) => r?.id == id,
              orElse: () => null,
            )
        : state.receipts.firstOrNull;

    return Scaffold(
      body: StormyHalfBackground(
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: SkyoreColors.primary.withOpacity(0.40)),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SkyoreSpacing.screen,
                    ),
                    child: StormyGlassCard(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Void payment?',
                              style: textTheme.headlineMedium,
                            ),
                            const SizedBox(height: SkyoreSpacing.xs),
                            Text(
                              rcp == null
                                  ? 'No receipt selected to void.'
                                  : 'Receipt #${rcp.id} for ${fmtINR(rcp.amount)} will be marked Voided and the balance will be restored.',
                              style: textTheme.bodyLarge?.copyWith(
                                color: SkyoreColors.onSurfaceMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (rcp != null) ...[
                              const SizedBox(height: SkyoreSpacing.md),
                              Text(
                                'Reason (required)',
                                style: textTheme.labelSmall,
                              ),
                              const SizedBox(height: SkyoreSpacing.sm),
                              TextFormField(
                                controller: _reasonCtrl,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  hintText: 'e.g. Entered against wrong student',
                                ),
                                validator: (v) =>
                                    SkyoreValidators.validateRequiredText(
                                  v,
                                  'Reason',
                                ),
                              ),
                              const SizedBox(height: SkyoreSpacing.md),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        if (context.canPop()) {
                                          context.pop();
                                        } else {
                                          context.go(
                                            '${SkyoreRoutes.receipt}?receiptId=${Uri.encodeComponent(rcp.id)}',
                                          );
                                        }
                                      },
                                      child: const Text('Cancel'),
                                    ),
                                  ),
                                  const SizedBox(width: SkyoreSpacing.sm),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () async {
                                        if (!(_formKey.currentState
                                                ?.validate() ??
                                            false)) {
                                          return;
                                        }
                                        await state.voidReceipt(
                                          receipt: rcp,
                                          reason: _reasonCtrl.text.trim(),
                                        );
                                        if (context.mounted) {
                                          context.go(SkyoreRoutes.adminFees);
                                        }
                                      },
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: SkyoreColors
                                            .statusOverdue
                                            .withOpacity(0.15),
                                        foregroundColor:
                                            SkyoreColors.statusOverdue,
                                        side: BorderSide(
                                          color: SkyoreColors.statusOverdue
                                              .withOpacity(0.30),
                                        ),
                                      ),
                                      child: const Text('Void payment'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
