import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/app_models.dart';
import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/skyore_widgets.dart';

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, this.receiptId});
  final String? receiptId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;
    final id = (receiptId?.isNotEmpty ?? false)
        ? receiptId!
        : state.activeData.selectedReceiptId;
    final rcp = id.isNotEmpty
        ? state.receipts.cast<PaymentReceipt?>().firstWhere(
              (r) => r?.id == id,
              orElse: () => null,
            )
        : state.receipts.firstOrNull;
    final isParent = state.session.role == UserRole.parent;

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(isParent ? SkyoreRoutes.parentFees : SkyoreRoutes.adminFees);
      }
    }

    final student = rcp != null
        ? state.students.cast<Student?>().firstWhere(
              (s) => s?.id == rcp.studentId,
              orElse: () => null,
            )
        : null;
    final batch = rcp != null
        ? state.batches.cast<Batch?>().firstWhere(
              (b) => b?.id == rcp.batchId,
              orElse: () => null,
            )
        : null;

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
                        SkyoreBackButton(onPressed: goBack),
                        const SkyoreBrandRow(
                          text: 'SKYORE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SkyoreColors.link,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Text('Receipt', style: textTheme.displayMedium),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Text(
                      'Printable payment confirmation.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.lg),
                    Container(
                      padding: const EdgeInsets.all(SkyoreSpacing.lg),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(SkyoreRadii.card),
                        border: Border.all(
                          color: SkyoreColors.slate.withOpacity(0.18),
                        ),
                      ),
                      child: rcp == null
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: SkyoreSpacing.md,
                              ),
                              child: Text(
                                'No payment receipt found yet.',
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: SkyoreColors.onSurfaceMuted,
                                ),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: const EdgeInsets.only(
                                    bottom: SkyoreSpacing.md,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: SkyoreColors.onSurface
                                            .withOpacity(0.10),
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                if (!isParent &&
                                                    state.institutionLogo
                                                        .isNotEmpty)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      right: 6,
                                                    ),
                                                    child: buildDataUrlImage(
                                                      state.institutionLogo,
                                                      width: 24,
                                                      height: 24,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        999,
                                                      ),
                                                    ),
                                                  )
                                                else
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      right: 6,
                                                    ),
                                                    child: Image.asset(
                                                      'assets/skyore-mark-dark.png',
                                                      width: 18,
                                                      height: 18,
                                                    ),
                                                  ),
                                                Expanded(
                                                  child: Text(
                                                    state.institutionName
                                                        .toUpperCase(),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: textTheme.labelSmall
                                                        ?.copyWith(
                                                      color:
                                                          SkyoreColors.primary,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              fmtINR(rcp.amount),
                                              style: textTheme.headlineMedium
                                                  ?.copyWith(
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              rcp.status == 'Voided'
                                                  ? 'Voided payment'
                                                  : 'Payment received',
                                              style: textTheme.bodyMedium
                                                  ?.copyWith(
                                                color: SkyoreColors.onSurface
                                                    .withOpacity(0.70),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '#${rcp.id}',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: SkyoreColors.onSurface
                                              .withOpacity(0.70),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: SkyoreSpacing.md),
                                _ReceiptRow(
                                  label: 'Student',
                                  value: student?.name ?? 'Student',
                                  bold: true,
                                ),
                                const SizedBox(height: SkyoreSpacing.sm),
                                _ReceiptRow(
                                  label: 'Batch',
                                  value: batch?.name ?? 'Batch',
                                ),
                                const SizedBox(height: SkyoreSpacing.sm),
                                _ReceiptRow(
                                  label: 'Month',
                                  value: rcp.month,
                                ),
                                const SizedBox(height: SkyoreSpacing.sm),
                                _ReceiptRow(
                                  label: 'Method',
                                  value: rcp.method,
                                ),
                                const SizedBox(height: SkyoreSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.only(
                                    top: SkyoreSpacing.sm,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      top: BorderSide(
                                        color: SkyoreColors.onSurface
                                            .withOpacity(0.10),
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Remaining balance',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: SkyoreColors.onSurface
                                              .withOpacity(0.70),
                                        ),
                                      ),
                                      Text(
                                        fmtINR(rcp.remainingAfter),
                                        style: textTheme.titleMedium?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                    if (rcp != null) ...[
                      const SizedBox(height: SkyoreSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final summary =
                                    '${state.institutionName} Receipt #${rcp.id}\nStudent: ${student?.name ?? 'Student'}\nAmount: ${fmtINR(rcp.amount)} (${rcp.method})\nMonth: ${rcp.month}';
                                try {
                                  await Share.share(
                                    summary,
                                    subject: 'Receipt #${rcp.id}',
                                  );
                                } catch (_) {
                                  await Clipboard.setData(
                                    ClipboardData(text: summary),
                                  );
                                  if (context.mounted) {
                                    showSkyoreToast(
                                      context,
                                      'Receipt copied to clipboard',
                                      tone: SkyoreToastTone.success,
                                    );
                                  }
                                }
                              },
                              icon: const Icon(Icons.share, size: 20),
                              label: const Text('Share'),
                            ),
                          ),
                          if (!isParent && rcp.status != 'Voided') ...[
                            const SizedBox(width: SkyoreSpacing.sm),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => context.push(
                                  '${SkyoreRoutes.voidPayment}?receiptId=${Uri.encodeComponent(rcp.id)}',
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: SkyoreColors.statusOverdue
                                      .withOpacity(0.10),
                                  foregroundColor: SkyoreColors.statusOverdue,
                                  side: BorderSide(
                                    color: SkyoreColors.statusOverdue
                                        .withOpacity(0.25),
                                  ),
                                ),
                                icon: const Icon(Icons.block, size: 20),
                                label: const Text('Void payment'),
                              ),
                            ),
                          ],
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
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: SkyoreColors.onSurface.withOpacity(0.70),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: bold ? textTheme.labelLarge : textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }
}
