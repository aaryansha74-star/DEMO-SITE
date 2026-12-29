import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../models/app_models.dart';
import '../router/app_router.dart';
import '../state/app_state.dart';
import '../theme/skyore_theme.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import 'skyore_widgets.dart';

Future<void> openBatchRequiredDialog(
  BuildContext context, {
  String entity = 'student',
}) {
  final detail = entity == 'parent'
      ? 'Create at least one batch and enrol a student before adding a parent or guardian.'
      : (entity == 'teacher'
          ? 'Create at least one batch before adding a teacher. Teachers are linked to one or more batches.'
          : 'Create at least one batch before adding or importing students. Every student belongs to a batch.');

  return openSkyoreDialogCard(
    context,
    title: 'Create a batch first',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          detail,
          style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(
                color: SkyoreColors.onSurfaceMuted,
              ),
        ),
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
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push(SkyoreRoutes.batchCreate);
                },
                child: const Text('+ Create batch'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Future<void> openSwitchChildSheet(
  BuildContext context, {
  required List<Student> kids,
  required String activeChildId,
  required ValueChanged<Student> onSelect,
}) {
  if (kids.isEmpty) return Future.value();
  return openSkyoreSheet(
    context,
    title: 'Switch child',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final k in kids) ...[
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onSelect(k);
            },
            style: OutlinedButton.styleFrom(
              alignment: Alignment.centerLeft,
              backgroundColor: k.id == activeChildId
                  ? SkyoreColors.slate.withOpacity(0.15)
                  : SkyoreColors.surfaceContainerHigh,
              side: BorderSide(
                color: k.id == activeChildId
                    ? SkyoreColors.slate
                    : SkyoreColors.slate.withOpacity(0.20),
              ),
              foregroundColor: k.id == activeChildId
                  ? SkyoreColors.primary
                  : SkyoreColors.onSurface,
            ),
            child: Text('${k.name} · ${k.grade}'),
          ),
          const SizedBox(height: SkyoreSpacing.xs),
        ],
      ],
    ),
  );
}

Future<void> openAdminLogoSheet(
  BuildContext context,
  AppState state,
) async {
  var pendingLogo = state.institutionLogo;
  final picker = ImagePicker();

  await openSkyoreSheet(
    context,
    title: 'Institution logo',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final instName = state.institutionName;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(SkyoreSpacing.md),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(SkyoreRadii.card),
                border: Border.all(
                  color: SkyoreColors.slate.withOpacity(0.15),
                ),
              ),
              child: Column(
                children: [
                  if (pendingLogo.isNotEmpty)
                    buildDataUrlImage(
                      pendingLogo,
                      width: 80,
                      height: 80,
                      borderRadius: BorderRadius.circular(999),
                    )
                  else
                    Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: SkyoreColors.primary,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initials(instName),
                        style: Theme.of(ctx)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(color: Colors.white),
                      ),
                    ),
                  const SizedBox(height: SkyoreSpacing.xs),
                  Text(
                    pendingLogo.isNotEmpty
                        ? 'Uploaded institution logo'
                        : 'Default initials (upload your logo below)',
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          color: SkyoreColors.onSurfaceMuted,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 1024,
                  maxHeight: 1024,
                  imageQuality: 88,
                );
                if (picked == null) return;
                final bytes = await picked.readAsBytes();
                if (bytes.length > 1024 * 1024) {
                  if (ctx.mounted) {
                    showSkyoreToast(
                      ctx,
                      'Logo image size must not exceed 1 MB',
                      tone: SkyoreToastTone.error,
                    );
                  }
                  return;
                }
                final dataUrl = 'data:image/png;base64,${base64Encode(bytes)}';
                setSheetState(() => pendingLogo = dataUrl);
                if (ctx.mounted) {
                  showSkyoreToast(
                    ctx,
                    'Logo image loaded',
                    tone: SkyoreToastTone.success,
                  );
                }
              },
              icon: const Icon(Icons.image_outlined, color: SkyoreColors.link),
              label: const Text('Upload logo image'),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      setSheetState(() => pendingLogo = '');
                      await state.updateInstitutionLogo('');
                      if (ctx.mounted) {
                        showSkyoreToast(
                          ctx,
                          'Reverted to default initials',
                          tone: SkyoreToastTone.success,
                        );
                      }
                    },
                    child: const Text('Reset logo'),
                  ),
                ),
                const SizedBox(width: SkyoreSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await state.updateInstitutionLogo(pendingLogo);
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        showSkyoreToast(
                          context,
                          pendingLogo.isNotEmpty
                              ? 'Institution logo updated'
                              : 'Institution logo reset',
                          tone: SkyoreToastTone.success,
                        );
                      }
                    },
                    child: const Text('Save logo'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

Future<void> openAdminQrSheet(
  BuildContext context,
  AppState state,
) async {
  var pendingImg = state.paymentQr.imageDataUrl;
  final payeeCtrl = TextEditingController(text: state.paymentQr.payeeName);
  final upiCtrl = TextEditingController(text: state.paymentQr.upiId);
  final walletCtrl = TextEditingController(text: state.paymentQr.walletId);
  final formKey = GlobalKey<FormState>();
  final picker = ImagePicker();

  await openSkyoreSheet(
    context,
    title: 'Payment QR & UPI',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(SkyoreSpacing.md),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(SkyoreRadii.card),
                border: Border.all(
                  color: SkyoreColors.slate.withOpacity(0.15),
                ),
              ),
              child: Column(
                children: [
                  if (pendingImg.isNotEmpty)
                    buildDataUrlImage(
                      pendingImg,
                      width: 176,
                      height: 176,
                      borderRadius: BorderRadius.circular(8),
                    )
                  else
                    const DefaultQrView(size: 176),
                  const SizedBox(height: SkyoreSpacing.xs),
                  Text(
                    pendingImg.isNotEmpty
                        ? 'Uploaded admin QR'
                        : 'Default sample QR (upload yours below)',
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          color: SkyoreColors.onSurfaceMuted,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await picker.pickImage(
                  source: ImageSource.gallery,
                );
                if (picked == null) return;
                final bytes = await picked.readAsBytes();
                if (bytes.length > 2 * 1024 * 1024) {
                  if (ctx.mounted) {
                    showSkyoreToast(
                      ctx,
                      'QR image size must not exceed 2 MB',
                      tone: SkyoreToastTone.error,
                    );
                  }
                  return;
                }
                if (!ctx.mounted) return;
                final cropped = await _openQrCropDialog(ctx, bytes);
                if (cropped != null) {
                  setSheetState(() => pendingImg = cropped);
                  if (ctx.mounted) {
                    showSkyoreToast(
                      ctx,
                      'QR cropped and ready',
                      tone: SkyoreToastTone.success,
                    );
                  }
                }
              },
              icon: const Icon(Icons.qr_code_2, color: SkyoreColors.link),
              label: const Text('Upload QR image'),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('Payee name', style: Theme.of(ctx).textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: payeeCtrl,
              inputFormatters: SkyoreValidators.alphaOnlyFormatters(),
              validator: (v) =>
                  SkyoreValidators.validateName(v, label: 'Payee name'),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('UPI ID (India)', style: Theme.of(ctx).textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: upiCtrl,
              inputFormatters: SkyoreValidators.noSpaceFormatters(),
              decoration: const InputDecoration(hintText: 'e.g. school@upi'),
              validator: (v) {
                final u = (v ?? '').trim();
                final w = walletCtrl.text.trim();
                if (u.isEmpty && w.isEmpty) {
                  return 'Enter a UPI ID or Nepal Wallet ID';
                }
                if (u.isNotEmpty && !u.contains('@')) {
                  return 'Enter a valid UPI ID (e.g. name@upi)';
                }
                return null;
              },
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text(
              'Nepal Wallet / Bank ID (optional)',
              style: Theme.of(ctx).textTheme.labelSmall,
            ),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: walletCtrl,
              inputFormatters: SkyoreValidators.noSpaceFormatters(),
              decoration: const InputDecoration(
                hintText: 'eSewa / Khalti / Fonepay ID',
              ),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setSheetState(() => pendingImg = '');
                      showSkyoreToast(ctx, 'Reverted to default QR');
                    },
                    child: const Text('Reset QR'),
                  ),
                ),
                const SizedBox(width: SkyoreSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      await state.updatePaymentQr(
                        PaymentQrConfig(
                          payeeName: payeeCtrl.text.trim(),
                          upiId: upiCtrl.text.trim(),
                          walletId: walletCtrl.text.trim(),
                          imageDataUrl: pendingImg,
                        ),
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        showSkyoreToast(
                          context,
                          'Payment QR updated for parents',
                          tone: SkyoreToastTone.success,
                        );
                      }
                    },
                    child: const Text('Save QR'),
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

Future<String?> _openQrCropDialog(
  BuildContext context,
  Uint8List rawBytes,
) async {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) return null;
  const stageSize = 260.0;
  final baseScale = [
    stageSize / decoded.width,
    stageSize / decoded.height,
  ].reduce((a, b) => a > b ? a : b);

  var zoom = 1.0;
  var offsetX = 0.0;
  var offsetY = 0.0;

  void clampOffsets() {
    final drawW = decoded.width * baseScale * zoom;
    final drawH = decoded.height * baseScale * zoom;
    final maxX = ((drawW - stageSize) / 2).clamp(0.0, double.infinity);
    final maxY = ((drawH - stageSize) / 2).clamp(0.0, double.infinity);
    offsetX = offsetX.clamp(-maxX, maxX);
    offsetY = offsetY.clamp(-maxY, maxY);
  }

  return openSkyoreDialogCard<String>(
    context,
    title: 'Center QR scanner',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) {
        clampOffsets();
        final drawW = decoded.width * baseScale * zoom;
        final drawH = decoded.height * baseScale * zoom;
        final left = (stageSize - drawW) / 2 + offsetX;
        final top = (stageSize - drawH) / 2 + offsetY;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Drag to center the QR code inside the square.',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: SkyoreColors.onSurfaceMuted,
                  ),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Center(
              child: GestureDetector(
                onPanUpdate: (d) {
                  setDlgState(() {
                    offsetX += d.delta.dx;
                    offsetY += d.delta.dy;
                    clampOffsets();
                  });
                },
                child: Container(
                  width: stageSize,
                  height: stageSize,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(SkyoreRadii.card),
                    border: Border.all(color: SkyoreColors.link, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(SkyoreRadii.card - 2),
                    child: Stack(
                      children: [
                        Positioned(
                          left: left,
                          top: top,
                          width: drawW,
                          height: drawH,
                          child: Image.memory(
                            rawBytes,
                            fit: BoxFit.fill,
                          ),
                        ),
                        IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.black.withOpacity(0.25),
                                width: 10,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: SkyoreSpacing.sm),
            Row(
              children: [
                const Icon(Icons.zoom_out,
                    size: 18, color: SkyoreColors.onSurfaceMuted),
                Expanded(
                  child: Slider(
                    value: zoom,
                    min: 1.0,
                    max: 3.0,
                    onChanged: (v) => setDlgState(() {
                      zoom = v;
                      clampOffsets();
                    }),
                  ),
                ),
                const Icon(Icons.zoom_in,
                    size: 18, color: SkyoreColors.onSurfaceMuted),
              ],
            ),
            const SizedBox(height: SkyoreSpacing.sm),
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
                    onPressed: () {
                      final totalScale = baseScale * zoom;
                      final sx =
                          (-left / totalScale).clamp(0.0, decoded.width - 1.0);
                      final sy =
                          (-top / totalScale).clamp(0.0, decoded.height - 1.0);
                      final sSize = [
                        decoded.width - sx,
                        decoded.height - sy,
                        stageSize / totalScale,
                      ].reduce((a, b) => a < b ? a : b);

                      final cropped = img.copyCrop(
                        decoded,
                        x: sx.round(),
                        y: sy.round(),
                        width: sSize.round().clamp(1, decoded.width),
                        height: sSize.round().clamp(1, decoded.height),
                      );
                      final resized = img.copyResize(
                        cropped,
                        width: 512,
                        height: 512,
                      );
                      final png = img.encodePng(resized);
                      Navigator.pop(
                        ctx,
                        'data:image/png;base64,${base64Encode(png)}',
                      );
                    },
                    child: const Text('Crop'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

Future<void> openVerifyPaymentDialog(
  BuildContext context,
  AppState state,
  FeeRecord fee, {
  String secondaryLabel = 'Record manual payment instead',
  VoidCallback? onSecondary,
}) async {
  final req = fee.paymentRequest;
  if (req == null) return;
  final student = state.students.cast<Student?>().firstWhere(
        (s) => s?.id == fee.studentId,
        orElse: () => null,
      );
  final batch = state.batches.cast<Batch?>().firstWhere(
        (b) => b?.id == fee.batchId,
        orElse: () => null,
      );
  final due = (fee.amount - fee.paid).clamp(0, fee.amount);

  await openSkyoreDialogCard(
    context,
    title: 'Verify parent payment',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          student?.name ?? 'Student',
          style: Theme.of(ctx).textTheme.titleMedium,
        ),
        Text(
          '${batch?.name ?? ''} · ${fee.month} · Due ${fmtINR(due)}',
          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                color: SkyoreColors.onSurfaceMuted,
              ),
        ),
        const SizedBox(height: SkyoreSpacing.md),
        Container(
          padding: const EdgeInsets.all(SkyoreSpacing.md),
          decoration: BoxDecoration(
            color: SkyoreColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(SkyoreRadii.button),
            border: Border.all(color: SkyoreColors.slate.withOpacity(0.20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'UPI Transaction / Reference ID',
                style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                      color: SkyoreColors.onSurfaceMuted,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                req.refId,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      color: SkyoreColors.link,
                    ),
              ),
              if (req.submittedAt.isNotEmpty)
                Text(
                  'Submitted ${req.submittedAt}',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                ),
            ],
          ),
        ),
        const SizedBox(height: SkyoreSpacing.md),
        if (req.screenshotDataUrl.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(SkyoreSpacing.sm),
            decoration: BoxDecoration(
              color: SkyoreColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(SkyoreRadii.card),
              border: Border.all(color: SkyoreColors.slate.withOpacity(0.20)),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 224),
              child: buildDataUrlImage(
                req.screenshotDataUrl,
                fit: BoxFit.contain,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(SkyoreSpacing.md),
            decoration: BoxDecoration(
              color: SkyoreColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(SkyoreRadii.button),
            ),
            child: Text(
              'Screenshot: ${req.fileName.isNotEmpty ? req.fileName : 'Attached'}',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: SkyoreColors.onSurfaceMuted,
                  ),
            ),
          ),
        const SizedBox(height: SkyoreSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final res = await state.mutateFeeApproval(
                    fee: fee,
                    approve: false,
                  );
                  if (context.mounted) {
                    showSkyoreUndoToast(
                      context,
                      res.message,
                      onUndo: res.undo,
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor:
                      SkyoreColors.statusOverdue.withOpacity(0.15),
                  foregroundColor: SkyoreColors.statusOverdue,
                  side: BorderSide(
                    color: SkyoreColors.statusOverdue.withOpacity(0.30),
                  ),
                ),
                child: const Text('Reject'),
              ),
            ),
            const SizedBox(width: SkyoreSpacing.sm),
            Expanded(
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final res = await state.mutateFeeApproval(
                    fee: fee,
                    approve: true,
                  );
                  if (context.mounted) {
                    showSkyoreUndoToast(
                      context,
                      res.message,
                      onUndo: res.undo,
                    );
                  }
                },
                child: const Text('Approve'),
              ),
            ),
          ],
        ),
        if (onSecondary != null)
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onSecondary();
            },
            child: Text(
              secondaryLabel,
              style: const TextStyle(color: SkyoreColors.link),
            ),
          ),
      ],
    ),
  );
}

Future<void> openAddParentDialog(
  BuildContext context,
  AppState state, {
  Student? linkStudent,
}) async {
  if (state.batches.isEmpty) {
    await openBatchRequiredDialog(context, entity: 'parent');
    return;
  }
  if (linkStudent == null && state.students.isEmpty) {
    await openSkyoreDialogCard(
      context,
      title: 'Add a student first',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Enrol at least one student in a batch before adding or linking a parent.',
            style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                ),
          ),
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
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push(SkyoreRoutes.studentAddStep1);
                  },
                  child: const Text('+ Add student'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return;
  }

  final existingCandidates = linkStudent != null
      ? state.parents
          .where((p) => !linkStudent.effectiveParentIds.contains(p.id))
          .toList()
      : const <ParentAccount>[];

  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final stuSearchCtrl = TextEditingController();
  String selectedStuId = linkStudent?.id ?? '';
  String stuQuery = '';

  await openSkyoreDialogCard(
    context,
    title: linkStudent != null ? 'Add parent · ${linkStudent.name}' : 'Add parent',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) {
        final filteredStudents = state.students
            .where((s) =>
                stuQuery.isEmpty ||
                s.name.toLowerCase().contains(stuQuery.toLowerCase()))
            .toList();

        return Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Parent name', style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: SkyoreSpacing.xs),
              TextFormField(
                controller: nameCtrl,
                inputFormatters: SkyoreValidators.alphaOnlyFormatters(),
                decoration: const InputDecoration(hintText: 'Full name'),
                validator: (v) =>
                    SkyoreValidators.validateName(v, label: 'Parent name'),
              ),
              const SizedBox(height: SkyoreSpacing.md),
              Text('Parent phone', style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: SkyoreSpacing.xs),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                inputFormatters: SkyoreValidators.digitsOnlyFormatters(),
                decoration: const InputDecoration(hintText: '10-digit phone number'),
                validator: (v) => SkyoreValidators.validatePhone(v, required: true),
              ),
              const SizedBox(height: SkyoreSpacing.md),
              Text('Email', style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: SkyoreSpacing.xs),
              TextFormField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                inputFormatters: SkyoreValidators.noSpaceFormatters(),
                decoration: const InputDecoration(hintText: 'you@example.com'),
                validator: (v) => SkyoreValidators.validateEmail(v, required: true),
              ),
              if (linkStudent == null) ...[
                const SizedBox(height: SkyoreSpacing.md),
                Text('Link to student', style: Theme.of(ctx).textTheme.labelSmall),
                const SizedBox(height: SkyoreSpacing.xs),
                TextField(
                  controller: stuSearchCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Search student by name…',
                  ),
                  onChanged: (v) => setDlgState(() {
                    stuQuery = v.trim();
                    if (stuQuery.isNotEmpty &&
                        filteredStudents.isNotEmpty &&
                        !filteredStudents.any((s) => s.id == selectedStuId)) {
                      selectedStuId = filteredStudents.first.id;
                    }
                  }),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: filteredStudents.any((s) => s.id == selectedStuId)
                      ? selectedStuId
                      : null,
                  hint: const Text('Select a student'),
                  items: filteredStudents
                      .map((s) => DropdownMenuItem(
                            value: s.id,
                            child: Text('${s.name} (${s.grade})'),
                          ))
                      .toList(),
                  onChanged: (v) => setDlgState(() => selectedStuId = v ?? ''),
                  validator: (v) => (v == null || v.isEmpty)
                      ? 'Select a student to link'
                      : null,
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
                        final targetStu = linkStudent ??
                            state.students.firstWhere(
                              (s) => s.id == selectedStuId,
                            );
                        final created = await state.addParent(
                          name: nameCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                          email: emailCtrl.text.trim(),
                          linkStudent: targetStu,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          showSkyoreToast(
                            context,
                            'Added ${created.name} (${created.accessCode})',
                            tone: SkyoreToastTone.success,
                          );
                        }
                      },
                      child: const Text('Add parent'),
                    ),
                  ),
                ],
              ),
              if (existingCandidates.isNotEmpty) ...[
                const SizedBox(height: SkyoreSpacing.md),
                Divider(color: SkyoreColors.slate.withOpacity(0.20)),
                const SizedBox(height: SkyoreSpacing.xs),
                Text(
                  'Or link existing parent',
                  style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                ),
                const SizedBox(height: SkyoreSpacing.xs),
                for (final p in existingCandidates) ...[
                  OutlinedButton(
                    onPressed: () async {
                      await state.linkParentToStudent(linkStudent!, p.id);
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        showSkyoreToast(
                          context,
                          'Linked ${p.name} to ${linkStudent.name}',
                          tone: SkyoreToastTone.success,
                        );
                      }
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(p.name),
                        const Text(
                          'Link',
                          style: TextStyle(color: SkyoreColors.link),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SkyoreSpacing.xs),
                ],
              ],
            ],
          ),
        );
      },
    ),
  );
}

Future<void> openEditStudentFeeDialog(
  BuildContext context,
  AppState state,
  Student student,
) async {
  final curFee = state.getStudentFee(student);
  final subjCtrl = TextEditingController(text: student.subjects);
  final feeCtrl = TextEditingController(text: '$curFee');
  final formKey = GlobalKey<FormState>();

  await openSkyoreDialogCard(
    context,
    title: 'Personalized fee · ${student.name}',
    builder: (ctx) => Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Subjects', style: Theme.of(ctx).textTheme.labelSmall),
          const SizedBox(height: SkyoreSpacing.xs),
          TextFormField(
            controller: subjCtrl,
            decoration: const InputDecoration(
              hintText: 'e.g. Physics, Chemistry',
            ),
            validator: (v) =>
                SkyoreValidators.validateRequiredText(v, 'Subjects'),
          ),
          const SizedBox(height: SkyoreSpacing.md),
          Text('Monthly fee (₹)', style: Theme.of(ctx).textTheme.labelSmall),
          const SizedBox(height: SkyoreSpacing.xs),
          TextFormField(
            controller: feeCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: SkyoreValidators.digitsOnlyFormatters(maxLen: 7),
            validator: (v) =>
                parseINR(v) <= 0 ? 'Enter a valid monthly fee amount' : null,
          ),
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
                    final newFee = parseINR(feeCtrl.text);
                    await state.updateStudentFeeAndSubjects(
                      student: student,
                      subjects: subjCtrl.text.trim(),
                      newFee: newFee,
                    );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      showSkyoreToast(
                        context,
                        "Updated ${student.name}'s fee to ${fmtINR(newFee)}/mo",
                        tone: SkyoreToastTone.success,
                      );
                    }
                  },
                  child: const Text('Save fee'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Future<void> openCloseBatchDialog(
  BuildContext context,
  AppState state,
  Batch batch,
) async {
  final preview = state.computeBatchClosePreview(batch.id);
  final otherBatches =
      state.batches.where((b) => b.id != batch.id).toList();
  final stuCount = preview.batchStudents.length;
  final onlyCount = preview.onlyThisBatchParents.length;
  final sharedCount = preview.sharedParents.length;

  var stuAction = 'archive';
  var parentAction = 'archive';
  var targetBatchId = otherBatches.isNotEmpty ? otherBatches.first.id : '';
  var removeBatch = true;

  await openSkyoreDialogCard(
    context,
    title: 'Close ${batch.name}?',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) {
        final showMoveTarget = stuAction == 'move' && otherBatches.isNotEmpty;
        final showParentSel =
            onlyCount > 0 && stuAction != 'move' && stuAction != 'keep';
        final isDanger = stuAction == 'delete' ||
            (showParentSel && parentAction == 'delete');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (preview.unpaidTotal > 0) ...[
              Container(
                padding: const EdgeInsets.all(SkyoreSpacing.sm),
                decoration: BoxDecoration(
                  color: SkyoreColors.statusOverdue.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(SkyoreRadii.button),
                  border: Border.all(
                    color: SkyoreColors.statusOverdue.withOpacity(0.30),
                  ),
                ),
                child: Text(
                  '${preview.unpaidCount} ${preview.unpaidCount == 1 ? 'student has' : 'students have'} unpaid fees totaling ${fmtINR(preview.unpaidTotal)}. Archiving keeps their history safe.',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: SkyoreColors.statusOverdue,
                      ),
                ),
              ),
              const SizedBox(height: SkyoreSpacing.sm),
            ],
            if (stuCount > 0) ...[
              Text('Students ($stuCount)',
                  style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                value: stuAction,
                items: [
                  const DropdownMenuItem(
                    value: 'archive',
                    child: Text('Archive students'),
                  ),
                  if (otherBatches.isNotEmpty)
                    const DropdownMenuItem(
                      value: 'move',
                      child: Text('Move students to another batch'),
                    ),
                  const DropdownMenuItem(
                    value: 'keep',
                    child: Text('Keep students without a batch'),
                  ),
                  const DropdownMenuItem(
                    value: 'delete',
                    child: Text('Delete students permanently'),
                  ),
                ],
                onChanged: (v) => setDlgState(() => stuAction = v ?? 'archive'),
              ),
              const SizedBox(height: SkyoreSpacing.sm),
            ],
            if (showMoveTarget) ...[
              Text('Target batch', style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                value: targetBatchId,
                items: otherBatches
                    .map((b) =>
                        DropdownMenuItem(value: b.id, child: Text(b.name)))
                    .toList(),
                onChanged: (v) =>
                    setDlgState(() => targetBatchId = v ?? targetBatchId),
              ),
              const SizedBox(height: SkyoreSpacing.sm),
            ],
            if (showParentSel) ...[
              Text('Batch-only parents ($onlyCount)',
                  style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                value: parentAction,
                items: const [
                  DropdownMenuItem(
                    value: 'archive',
                    child: Text('Archive parents'),
                  ),
                  DropdownMenuItem(
                    value: 'delete',
                    child: Text('Delete parents permanently'),
                  ),
                  DropdownMenuItem(
                    value: 'keep',
                    child: Text('Keep parents in active list'),
                  ),
                ],
                onChanged: (v) =>
                    setDlgState(() => parentAction = v ?? 'archive'),
              ),
              const SizedBox(height: SkyoreSpacing.sm),
            ],
            if (sharedCount > 0) ...[
              Container(
                padding: const EdgeInsets.all(SkyoreSpacing.sm),
                decoration: BoxDecoration(
                  color: SkyoreColors.link.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(SkyoreRadii.button),
                  border: Border.all(color: SkyoreColors.link.withOpacity(0.25)),
                ),
                child: Text(
                  '$sharedCount ${sharedCount == 1 ? 'parent' : 'parents'} also ${sharedCount == 1 ? 'has' : 'have'} a child in another batch and will be kept active automatically.',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: SkyoreSpacing.sm),
            ],
            CheckboxListTile(
              value: removeBatch,
              onChanged: (v) => setDlgState(() => removeBatch = v ?? true),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                'Also remove the batch ${batch.name}',
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: SkyoreSpacing.sm),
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
                    style: isDanger
                        ? ElevatedButton.styleFrom(
                            backgroundColor:
                                SkyoreColors.statusOverdue.withOpacity(0.15),
                            foregroundColor: SkyoreColors.statusOverdue,
                            side: BorderSide(
                              color:
                                  SkyoreColors.statusOverdue.withOpacity(0.40),
                            ),
                          )
                        : null,
                    onPressed: () async {
                      final confirmed = await openSkyoreDialogCard<bool>(
                        ctx,
                        title:
                            'Confirm ${isDanger ? 'deletion' : 'close'}?',
                        builder: (cCtx) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Please confirm closing ${batch.name}.',
                              style: Theme.of(cCtx)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(color: SkyoreColors.onSurfaceMuted),
                            ),
                            const SizedBox(height: SkyoreSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => Navigator.pop(cCtx, false),
                                    child: const Text('Back'),
                                  ),
                                ),
                                const SizedBox(width: SkyoreSpacing.sm),
                                Expanded(
                                  child: ElevatedButton(
                                    style: isDanger
                                        ? ElevatedButton.styleFrom(
                                            backgroundColor: SkyoreColors
                                                .statusOverdue
                                                .withOpacity(0.15),
                                            foregroundColor:
                                                SkyoreColors.statusOverdue,
                                          )
                                        : null,
                                    onPressed: () => Navigator.pop(cCtx, true),
                                    child: const Text('Yes, confirm'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                      final effectiveStu = stuCount > 0 ? stuAction : 'keep';
                      final effectivePar = (onlyCount > 0 &&
                              effectiveStu != 'move' &&
                              effectiveStu != 'keep')
                          ? parentAction
                          : 'keep';
                      final msg = await state.closeBatch(
                        batch: batch,
                        studentAction: effectiveStu,
                        parentAction: effectivePar,
                        targetBatchId: targetBatchId,
                        removeBatch: removeBatch,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        showSkyoreToast(context, msg);
                      }
                    },
                    child: Text(
                      stuAction == 'move'
                          ? 'Move & close'
                          : (isDanger ? 'Confirm delete' : 'Close batch'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

Future<void> openAddTeacherDialog(
  BuildContext context,
  AppState state, {
  TeacherAccount? teacher,
}) async {
  final isEdit = teacher != null;
  if (!isEdit) {
    final quota = state.checkActiveQuota(kind: 'staff', extraCount: 1);
    if (!quota.allowed) {
      showSkyoreToast(context, quota.reason, tone: SkyoreToastTone.error);
      return;
    }
  }
  if (state.batches.isEmpty) {
    await openBatchRequiredDialog(context, entity: 'teacher');
    return;
  }

  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController(text: teacher?.name ?? '');
  final phoneCtrl = TextEditingController(
    text: (teacher?.phone ?? '').replaceAll(RegExp(r'\D'), ''),
  );
  final emailCtrl = TextEditingController(text: teacher?.email ?? '');
  var selectedBatchIds = isEdit && teacher.batchIds.isNotEmpty
      ? [...teacher.batchIds]
      : [state.batches.first.id];
  String? batchErr;

  await openSkyoreDialogCard(
    context,
    title: isEdit ? 'Edit teacher · ${teacher.name}' : 'Add teacher',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Full name', style: Theme.of(ctx).textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: nameCtrl,
              inputFormatters: SkyoreValidators.alphaOnlyFormatters(),
              decoration: const InputDecoration(hintText: 'Full name'),
              validator: (v) =>
                  SkyoreValidators.validateName(v, label: 'Teacher name'),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('Phone number', style: Theme.of(ctx).textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: SkyoreValidators.digitsOnlyFormatters(),
              decoration: const InputDecoration(hintText: '10-digit phone number'),
              validator: (v) {
                final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                return d.length < 10
                    ? 'Enter a valid 10-digit phone number'
                    : null;
              },
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Text('Email', style: Theme.of(ctx).textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              inputFormatters: SkyoreValidators.noSpaceFormatters(),
              decoration: const InputDecoration(hintText: 'you@example.com'),
              validator: (v) => SkyoreValidators.validateEmail(v, required: true),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            Divider(color: SkyoreColors.slate.withOpacity(0.15)),
            const SizedBox(height: SkyoreSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Link to batch(es)',
                  style: Theme.of(ctx).textTheme.labelSmall,
                ),
                Text(
                  'Required',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                ),
              ],
            ),
            const SizedBox(height: SkyoreSpacing.xs),
            Row(
              children: [
                Text(
                  'Batches:',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                ),
                const SizedBox(width: SkyoreSpacing.xs),
                for (final cnt in [1, 2, 3]) ...[
                  ChoiceChip(
                    label: Text(cnt == 3 ? '3+' : '$cnt'),
                    selected: (cnt == 3 && selectedBatchIds.length >= 3) ||
                        selectedBatchIds.length == cnt,
                    onSelected: (_) {
                      setDlgState(() {
                        batchErr = null;
                        while (selectedBatchIds.length < cnt) {
                          final unused = state.batches
                              .cast<Batch?>()
                              .firstWhere(
                                (b) => !selectedBatchIds.contains(b?.id),
                                orElse: () => null,
                              )
                              ?.id;
                          selectedBatchIds.add(unused ?? '');
                        }
                        if (selectedBatchIds.length > cnt && cnt < 3) {
                          selectedBatchIds =
                              selectedBatchIds.sublist(0, cnt);
                        }
                      });
                    },
                  ),
                  const SizedBox(width: 4),
                ],
              ],
            ),
            const SizedBox(height: SkyoreSpacing.xs),
            for (var i = 0; i < selectedBatchIds.length; i++) ...[
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: state.batches
                              .any((b) => b.id == selectedBatchIds[i])
                          ? selectedBatchIds[i]
                          : null,
                      hint: Text('Select batch ${i + 1}'),
                      items: state.batches
                          .map((b) => DropdownMenuItem(
                                value: b.id,
                                child: Text(b.name),
                              ))
                          .toList(),
                      onChanged: (v) => setDlgState(() {
                        selectedBatchIds[i] = v ?? '';
                        batchErr = null;
                      }),
                    ),
                  ),
                  if (selectedBatchIds.length > 1) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: () => setDlgState(() {
                        selectedBatchIds.removeAt(i);
                        batchErr = null;
                      }),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        backgroundColor:
                            SkyoreColors.statusOverdue.withOpacity(0.10),
                        foregroundColor: SkyoreColors.statusOverdue,
                      ),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: SkyoreSpacing.xs),
            ],
            OutlinedButton.icon(
              onPressed: () => setDlgState(() {
                final unused = state.batches
                    .cast<Batch?>()
                    .firstWhere(
                      (b) => !selectedBatchIds.contains(b?.id),
                      orElse: () => null,
                    )
                    ?.id;
                selectedBatchIds.add(unused ?? '');
              }),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add another batch'),
            ),
            if (batchErr != null) ...[
              const SizedBox(height: 6),
              Text(
                batchErr!,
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
                      if (selectedBatchIds.isEmpty ||
                          selectedBatchIds.any((id) => id.isEmpty)) {
                        setDlgState(() {
                          batchErr =
                              'Select a batch for every row (or remove extra rows)';
                        });
                        return;
                      }
                      final uniqueIds = selectedBatchIds.toSet().toList();
                      if (uniqueIds.length != selectedBatchIds.length) {
                        setDlgState(() {
                          batchErr = 'Each assigned batch must be unique';
                        });
                        return;
                      }
                      final saved = await state.saveTeacher(
                        existing: teacher,
                        name: nameCtrl.text.trim(),
                        phoneDigits: phoneCtrl.text.trim(),
                        email: emailCtrl.text.trim(),
                        batchIds: uniqueIds,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        showSkyoreToast(
                          context,
                          isEdit
                              ? 'Updated ${saved.name}'
                              : 'Added ${saved.name} · Code ${saved.accessCode}',
                          tone: SkyoreToastTone.success,
                        );
                      }
                    },
                    child: Text(isEdit ? 'Save changes' : 'Add teacher'),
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

Future<void> openTeacherComposerSheet(
  BuildContext context,
  AppState state,
  TeacherAccount teacher, {
  ClassroomUpdate? editPost,
  String defaultType = 'Homework',
  String defaultBatchId = '',
}) async {
  final tBatches = state.getTeacherBatches(teacher);
  if (tBatches.isEmpty) {
    showSkyoreToast(
      context,
      'No batches assigned to your account yet',
      tone: SkyoreToastTone.error,
    );
    return;
  }

  final isEdit = editPost != null;
  var postType = editPost?.type ?? defaultType;
  var batchId = editPost?.batchId ??
      (defaultBatchId.isNotEmpty && tBatches.any((b) => b.id == defaultBatchId)
          ? defaultBatchId
          : tBatches.first.id);
  var studentId = editPost?.studentId ?? '';
  String stuQuery = '';

  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController(text: editPost?.title ?? '');
  final bodyCtrl = TextEditingController(text: editPost?.body ?? '');
  final extraCtrl = TextEditingController(text: editPost?.dueOrLink ?? '');
  final stuSearchCtrl = TextEditingController();
  const types = ['Homework', 'Notice', 'Material', 'Feedback'];

  await openSkyoreSheet(
    context,
    title: isEdit ? 'Edit classroom post' : 'New classroom post',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final batchStudents = state.students
            .where((s) =>
                s.batchId == batchId &&
                (stuQuery.isEmpty ||
                    s.name.toLowerCase().contains(stuQuery.toLowerCase())))
            .toList();

        return Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Post type', style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: SkyoreSpacing.xs),
              Row(
                children: [
                  for (final tp in types)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: GestureDetector(
                          onTap: () => setSheetState(() => postType = tp),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: postType == tp
                                  ? SkyoreColors.primary
                                  : SkyoreColors.surfaceContainerHigh,
                              borderRadius:
                                  BorderRadius.circular(SkyoreRadii.md),
                              border: Border.all(
                                color: postType == tp
                                    ? SkyoreColors.primary
                                    : SkyoreColors.slate.withOpacity(0.20),
                              ),
                            ),
                            child: Text(
                              tp,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: postType == tp
                                        ? Colors.white
                                        : SkyoreColors.onSurfaceMuted,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: SkyoreSpacing.md),
              Text('Batch', style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: SkyoreSpacing.xs),
              DropdownButtonFormField<String>(
                value: batchId,
                items: tBatches
                    .map((b) =>
                        DropdownMenuItem(value: b.id, child: Text(b.name)))
                    .toList(),
                onChanged: (v) => setSheetState(() {
                  batchId = v ?? batchId;
                  studentId = '';
                }),
              ),
              if (postType == 'Feedback') ...[
                const SizedBox(height: SkyoreSpacing.md),
                Text('Student', style: Theme.of(ctx).textTheme.labelSmall),
                const SizedBox(height: SkyoreSpacing.xs),
                TextField(
                  controller: stuSearchCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Search student by name…',
                  ),
                  onChanged: (v) => setSheetState(() => stuQuery = v.trim()),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: batchStudents.any((s) => s.id == studentId)
                      ? studentId
                      : '',
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Whole batch'),
                    ),
                    ...batchStudents.map(
                      (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                    ),
                  ],
                  onChanged: (v) => setSheetState(() => studentId = v ?? ''),
                ),
              ],
              const SizedBox(height: SkyoreSpacing.md),
              Text('Title', style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: SkyoreSpacing.xs),
              TextFormField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  hintText: 'e.g. Electrostatics Numericals (Ex 4.2)',
                ),
                validator: (v) =>
                    SkyoreValidators.validateRequiredText(v, 'Title'),
              ),
              const SizedBox(height: SkyoreSpacing.md),
              Text('Details', style: Theme.of(ctx).textTheme.labelSmall),
              const SizedBox(height: SkyoreSpacing.xs),
              TextFormField(
                controller: bodyCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText:
                      'Write instructions, notice details, or student remark...',
                ),
                validator: (v) =>
                    SkyoreValidators.validateRequiredText(v, 'Details'),
              ),
              const SizedBox(height: SkyoreSpacing.md),
              Text(
                'Due date or resource label (optional)',
                style: Theme.of(ctx).textTheme.labelSmall,
              ),
              const SizedBox(height: SkyoreSpacing.xs),
              TextFormField(
                controller: extraCtrl,
                decoration: InputDecoration(
                  hintText:
                      'e.g. Due ${formatDueDateForMonth(DateTime.now().day.clamp(1, 28), formatMonthYear())} or PDF · 10 pages',
                ),
              ),
              const SizedBox(height: SkyoreSpacing.lg),
              ElevatedButton(
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  final bName = tBatches
                      .firstWhere((b) => b.id == batchId)
                      .name;
                  await state.saveClassroomUpdate(
                    editPost: editPost,
                    type: postType,
                    batchId: batchId,
                    studentId: studentId,
                    teacherId: teacher.id,
                    title: titleCtrl.text.trim(),
                    body: bodyCtrl.text.trim(),
                    dueOrLink: extraCtrl.text.trim(),
                  );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    showSkyoreToast(
                      context,
                      isEdit
                          ? 'Updated $postType for $bName'
                          : '$postType published to $bName',
                      tone: SkyoreToastTone.success,
                    );
                  }
                },
                child: Text(isEdit ? 'Save changes' : 'Publish $postType'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
