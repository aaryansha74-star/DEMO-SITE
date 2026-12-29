import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_models.dart';
import '../services/payment_apps.dart';
import '../services/payment_launcher.dart';
import '../state/app_state.dart';
import '../theme/skyore_theme.dart';
import '../utils/validators.dart';
import 'skyore_widgets.dart';

Future<void> openParentQrModal(
  BuildContext context,
  AppState state,
  FeeRecord fee,
) async {
  final due = (fee.amount - fee.paid).clamp(0, fee.amount);
  final qr = state.paymentQr;
  final allApps = getActivePaymentApps();
  final popularApps = allApps.where((a) => a.isPopular).toList();
  final otherApps = allApps.where((a) => !a.isPopular).toList();
  final paymentNote = '${state.institutionName} ${fee.month}'.trim();

  late Future<void> Function(PaymentAppInfo?, [String]) openQrFallbackSheet;

  Future<void> showReturnPrompt(PaymentAppInfo? app) async {
    final appLabel = app?.displayName ?? 'your payment app';
    await openSkyoreDialogCard(
      context,
      title: 'Completed payment?',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'If your payment in $appLabel went through, submit your transaction reference ID and screenshot for verification.',
            style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                ),
          ),
          const SizedBox(height: SkyoreSpacing.md),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              openParentSubmitModal(context, state, fee);
            },
            child: const Text('Yes, submit proof'),
          ),
          const SizedBox(height: SkyoreSpacing.sm),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              openQrFallbackSheet(
                app,
                'Save the QR to your gallery and scan it inside the app, or copy the payment ID below.',
              );
            },
            child: const Text("Didn't work · Show QR"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: SkyoreColors.onSurfaceMuted),
            ),
          ),
        ],
      ),
    );
  }

  openQrFallbackSheet = (
    PaymentAppInfo? selectedApp, [
    String noteText = '',
  ]) async {
    final isNepal = selectedApp?.country == 'NP';
    final primaryId = isNepal
        ? (qr.walletId.isNotEmpty ? qr.walletId : qr.upiId)
        : (qr.upiId.isNotEmpty ? qr.upiId : qr.walletId);
    final idLabel = isNepal
        ? (qr.walletId.isNotEmpty ? 'Wallet / Bank ID' : 'Payment ID')
        : 'UPI ID';
    final hasId = primaryId.isNotEmpty;
    final canOpenApp = selectedApp != null &&
        (selectedApp.launchMethod == 'qr_and_app_launch' ||
            (selectedApp.launchMethod == 'upi_intent' &&
                PaymentLauncher.isAndroid &&
                qr.upiId.isNotEmpty));

    await openSkyoreSheet(
      context,
      title: selectedApp != null
          ? 'Pay with ${selectedApp.displayName}'
          : 'Pay via QR / ID',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (noteText.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: SkyoreSpacing.md,
                vertical: SkyoreSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: SkyoreColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(SkyoreRadii.button),
                border: Border.all(color: SkyoreColors.slate.withOpacity(0.20)),
              ),
              child: Text(
                noteText,
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: SkyoreColors.onSurfaceMuted,
                    ),
              ),
            ),
            const SizedBox(height: SkyoreSpacing.md),
          ],
          Container(
            padding: const EdgeInsets.all(SkyoreSpacing.md),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(SkyoreRadii.card),
              border: Border.all(color: SkyoreColors.slate.withOpacity(0.15)),
            ),
            child: Column(
              children: [
                if (qr.imageDataUrl.isNotEmpty)
                  buildDataUrlImage(
                    qr.imageDataUrl,
                    width: 176,
                    height: 176,
                    borderRadius: BorderRadius.circular(8),
                  )
                else
                  const DefaultQrView(size: 176),
                const SizedBox(height: SkyoreSpacing.sm),
                Text(
                  qr.payeeName.isNotEmpty ? qr.payeeName : state.institutionName,
                  style: Theme.of(ctx).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  hasId
                      ? '$idLabel: $primaryId'
                      : 'Payment ID not configured yet',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  'Amount: ${due.toStringAsFixed(2)}',
                  style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const SizedBox(height: SkyoreSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () async {
                    if (qr.imageDataUrl.isNotEmpty) {
                      try {
                        final comma = qr.imageDataUrl.indexOf(',');
                        final b64 = comma >= 0
                            ? qr.imageDataUrl.substring(comma + 1)
                            : qr.imageDataUrl;
                        final bytes = base64Decode(b64);
                        final dir = await getTemporaryDirectory();
                        final file = File(
                          '${dir.path}/tuition-qr-${fee.id}.png',
                        );
                        await file.writeAsBytes(bytes);
                        await Share.shareXFiles(
                          [XFile(file.path)],
                          text: 'Tuition Payment QR',
                        );
                        return;
                      } catch (_) {}
                    }
                    await Clipboard.setData(ClipboardData(
                      text: hasId ? primaryId : '${due.toStringAsFixed(2)}',
                    ));
                    if (ctx.mounted) {
                      showSkyoreToast(
                        ctx,
                        'QR details ready — open your app and scan or paste ID',
                        tone: SkyoreToastTone.success,
                      );
                    }
                  },
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Save QR for Gallery Scan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: SkyoreSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    if (!hasId) {
                      showSkyoreToast(
                        ctx,
                        'No $idLabel configured',
                        tone: SkyoreToastTone.error,
                      );
                      return;
                    }
                    await Clipboard.setData(ClipboardData(text: primaryId));
                    if (ctx.mounted) {
                      showSkyoreToast(
                        ctx,
                        '$idLabel copied',
                        tone: SkyoreToastTone.success,
                      );
                    }
                  },
                  child: Text('Copy $idLabel'),
                ),
              ),
              const SizedBox(width: SkyoreSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: due.toStringAsFixed(2)),
                    );
                    if (ctx.mounted) {
                      showSkyoreToast(
                        ctx,
                        'Amount copied',
                        tone: SkyoreToastTone.success,
                      );
                    }
                  },
                  child: const Text('Copy Amount'),
                ),
              ),
            ],
          ),
          const SizedBox(height: SkyoreSpacing.sm),
          Row(
            children: [
              if (canOpenApp) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      if (selectedApp.launchMethod == 'qr_and_app_launch') {
                        final ok =
                            await PaymentLauncher.openExternalPaymentApp(
                          selectedApp,
                        );
                        if (ctx.mounted) {
                          if (ok) {
                            Navigator.pop(ctx);
                            showReturnPrompt(selectedApp);
                          } else {
                            showSkyoreToast(
                              ctx,
                              'Could not open ${selectedApp.displayName} directly. Use the saved QR or copied ID.',
                            );
                          }
                        }
                      } else {
                        await PaymentLauncher.launchPayment(
                          app: selectedApp,
                          paymentDetails: qr,
                          amount: due,
                          invoiceRef: fee.id,
                          note: paymentNote,
                          onLaunched: (app) {
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              showReturnPrompt(app);
                            }
                          },
                          onFallback: (msg) {
                            if (ctx.mounted) showSkyoreToast(ctx, msg);
                          },
                        );
                      }
                    },
                    child: Text('Open ${selectedApp.displayName}'),
                  ),
                ),
                const SizedBox(width: SkyoreSpacing.sm),
              ],
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    openParentSubmitModal(context, state, fee);
                  },
                  child: const Text('Submit Proof'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  };

  await openSkyoreSheet(
    context,
    title: 'Choose payment app',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: SkyoreSpacing.md,
            vertical: SkyoreSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: SkyoreColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(SkyoreRadii.card),
            border: Border.all(color: SkyoreColors.slate.withOpacity(0.20)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paying to ${qr.payeeName.isNotEmpty ? qr.payeeName : state.institutionName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                            color: SkyoreColors.onSurfaceMuted,
                          ),
                    ),
                    Text(
                      'Amount due: ${due.toStringAsFixed(2)}',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  openQrFallbackSheet(null);
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.qr_code_2, size: 18),
                label: const Text('QR'),
              ),
            ],
          ),
        ),
        const SizedBox(height: SkyoreSpacing.md),
        Text(
          'Popular apps',
          style: Theme.of(ctx)
              .textTheme
              .labelSmall
              ?.copyWith(color: SkyoreColors.onSurfaceMuted),
        ),
        const SizedBox(height: SkyoreSpacing.xs),
        _PaymentAppGrid(
          apps: popularApps,
          onSelect: (app) async {
            Navigator.pop(ctx);
            await PaymentLauncher.launchPayment(
              app: app,
              paymentDetails: qr,
              amount: due,
              invoiceRef: fee.id,
              note: paymentNote,
              onLaunched: (launchedApp) => showReturnPrompt(launchedApp),
              onFallback: (reason) => openQrFallbackSheet(app, reason),
            );
          },
        ),
        if (otherApps.isNotEmpty) ...[
          const SizedBox(height: SkyoreSpacing.md),
          Text(
            'Other supported apps',
            style: Theme.of(ctx)
                .textTheme
                .labelSmall
                ?.copyWith(color: SkyoreColors.onSurfaceMuted),
          ),
          const SizedBox(height: SkyoreSpacing.xs),
          _PaymentAppGrid(
            apps: otherApps,
            onSelect: (app) async {
              Navigator.pop(ctx);
              await PaymentLauncher.launchPayment(
                app: app,
                paymentDetails: qr,
                amount: due,
                invoiceRef: fee.id,
                note: paymentNote,
                onLaunched: (launchedApp) => showReturnPrompt(launchedApp),
                onFallback: (reason) => openQrFallbackSheet(app, reason),
              );
            },
          ),
        ],
        const SizedBox(height: SkyoreSpacing.md),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.pop(ctx);
            openQrFallbackSheet(null);
          },
          icon: const Icon(Icons.qr_code_scanner, size: 18),
          label: const Text('Show QR & Copy Payment ID'),
        ),
      ],
    ),
  );
}

class _PaymentAppGrid extends StatelessWidget {
  const _PaymentAppGrid({required this.apps, required this.onSelect});

  final List<PaymentAppInfo> apps;
  final ValueChanged<PaymentAppInfo> onSelect;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < apps.length; i += 2) {
      final left = apps[i];
      final right = i + 1 < apps.length ? apps[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(child: _AppTile(app: left, onTap: () => onSelect(left))),
            const SizedBox(width: SkyoreSpacing.sm),
            Expanded(
              child: right != null
                  ? _AppTile(app: right, onTap: () => onSelect(right))
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < apps.length) rows.add(const SizedBox(height: SkyoreSpacing.sm));
    }
    return Column(children: rows);
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({required this.app, required this.onTap});
  final PaymentAppInfo app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SkyoreColors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(SkyoreRadii.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(SkyoreRadii.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(SkyoreSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SkyoreRadii.card),
            border: Border.all(color: SkyoreColors.slate.withOpacity(0.20)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: app.badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  app.shortLabel,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: app.badgeFg,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(width: SkyoreSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      app.countryLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: SkyoreColors.onSurfaceMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> openParentSubmitModal(
  BuildContext context,
  AppState state,
  FeeRecord fee,
) async {
  var shotDataUrl = fee.paymentRequest?.screenshotDataUrl ?? '';
  var shotName = fee.paymentRequest?.fileName ?? '';
  String? shotErr;
  final refCtrl = TextEditingController(text: fee.paymentRequest?.refId ?? '');
  final formKey = GlobalKey<FormState>();
  final picker = ImagePicker();

  await openSkyoreDialogCard(
    context,
    title: fee.paymentRequest?.status == 'Rejected'
        ? 'Re-submit payment proof'
        : 'Submit payment for verification',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Transaction / reference ID',
              style: Theme.of(ctx).textTheme.labelSmall,
            ),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: refCtrl,
              inputFormatters: SkyoreValidators.noSpaceFormatters(),
              decoration: const InputDecoration(
                hintText: 'e.g. 634819204512',
              ),
              validator: (v) => SkyoreValidators.validateRequiredText(
                v,
                'Transaction / reference ID',
              ),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text(
              'Payment screenshot',
              style: Theme.of(ctx).textTheme.labelSmall,
            ),
            const SizedBox(height: SkyoreSpacing.xs),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 1280,
                  maxHeight: 1280,
                  imageQuality: 75,
                );
                if (picked == null) return;
                final bytes = await picked.readAsBytes();
                if (bytes.length > 500 * 1024) {
                  setDlgState(() {
                    shotDataUrl = '';
                    shotName = '';
                    shotErr = 'Image size must not exceed 500 KB.';
                  });
                  if (ctx.mounted) {
                    showSkyoreToast(
                      ctx,
                      'Image size must not exceed 500 KB',
                      tone: SkyoreToastTone.error,
                    );
                  }
                  return;
                }
                setDlgState(() {
                  shotName = picked.name;
                  shotDataUrl = 'data:image/png;base64,${base64Encode(bytes)}';
                  shotErr = null;
                });
              },
              icon: const Icon(Icons.upload_file, color: SkyoreColors.link),
              label: Text(
                shotName.isNotEmpty ? shotName : 'Upload screenshot',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (shotDataUrl.isNotEmpty) ...[
              const SizedBox(height: SkyoreSpacing.sm),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: SkyoreColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(SkyoreRadii.card),
                  border: Border.all(
                    color: SkyoreColors.slate.withOpacity(0.20),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 160),
                  child: buildDataUrlImage(
                    shotDataUrl,
                    fit: BoxFit.contain,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
            if (shotErr != null) ...[
              const SizedBox(height: 6),
              Text(
                shotErr!,
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: SkyoreColors.statusOverdue,
                    ),
              ),
            ],
            const SizedBox(height: SkyoreSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: SkyoreSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      if (shotDataUrl.isEmpty) {
                        setDlgState(() {
                          shotErr =
                              'Upload a screenshot of your payment confirmation';
                        });
                        showSkyoreToast(
                          ctx,
                          'Please upload a payment screenshot',
                          tone: SkyoreToastTone.error,
                        );
                        return;
                      }
                      await state.submitParentPaymentProof(
                        fee: fee,
                        refId: refCtrl.text.trim(),
                        screenshotDataUrl: shotDataUrl,
                        fileName: shotName,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        showSkyoreToast(
                          context,
                          'Submitted for admin verification',
                          tone: SkyoreToastTone.success,
                        );
                      }
                    },
                    child: const Text('Submit proof'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
