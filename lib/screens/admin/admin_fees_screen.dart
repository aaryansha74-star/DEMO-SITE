import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/app_models.dart';
import '../../models/user_role.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/file_parsers.dart';
import '../../utils/formatters.dart';
import '../../widgets/skyore_modals.dart';
import '../../widgets/skyore_widgets.dart';

class AdminFeesScreen extends StatefulWidget {
  const AdminFeesScreen({
    super.key,
    this.initialStatus,
    this.verifyFeeId,
  });

  final String? initialStatus;
  final String? verifyFeeId;

  @override
  State<AdminFeesScreen> createState() => _AdminFeesScreenState();
}

class _AdminFeesScreenState extends State<AdminFeesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  Set<String> _selectedStatuses = {};
  Set<String> _selectedBatches = {};
  String _viewMode = 'cards'; // 'cards' | 'list'
  bool _handledInitialVerify = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialStatus != null && widget.initialStatus!.isNotEmpty) {
      _selectedStatuses = {widget.initialStatus!};
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _handledInitialVerify) return;
      _handledInitialVerify = true;
      if (widget.verifyFeeId != null && widget.verifyFeeId!.isNotEmpty) {
        final state = context.read<AppState>();
        final f = state.fees.cast<FeeRecord?>().firstWhere(
              (x) => x?.id == widget.verifyFeeId,
              orElse: () => null,
            );
        if (f != null && f.paymentRequest?.status == 'Pending') {
          _openVerifySheet(state, f);
        }
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openVerifySheet(AppState state, FeeRecord f) {
    openVerifyPaymentDialog(
      context,
      state,
      f,
      secondaryLabel: 'Record manual payment instead',
      onSecondary: () => context.push(
        '${SkyoreRoutes.recordPayment}?feeId=${Uri.encodeComponent(f.id)}',
      ),
    );
  }

  void _openMonthPicker(AppState state) {
    final months = getRecentCalendarMonths(
      selectedMonth: state.selectedMonth,
      feeMonths: state.fees.map((f) => f.month),
      count: 4,
    );
    openSkyoreSheet(
      context,
      title: 'Select month',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final m in months) ...[
            OutlinedButton(
              onPressed: () async {
                await state.setSelectedMonth(m);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                backgroundColor: m == state.selectedMonth
                    ? SkyoreColors.slate.withOpacity(0.15)
                    : SkyoreColors.surfaceContainerHigh,
                side: BorderSide(
                  color: m == state.selectedMonth
                      ? SkyoreColors.slate
                      : SkyoreColors.slate.withOpacity(0.20),
                ),
                foregroundColor: m == state.selectedMonth
                    ? SkyoreColors.primary
                    : SkyoreColors.onSurface,
              ),
              child: Text(m),
            ),
            const SizedBox(height: SkyoreSpacing.xs),
          ],
        ],
      ),
    );
  }

  Future<void> _exportExcel(AppState state) async {
    final m = state.selectedMonth;
    final rows = state.fees.where((f) => f.month == m).toList();
    final headerRow = [
      'Student Name',
      'Batch',
      'Month',
      'Status',
      'Monthly Fee (INR)',
      'Amount Paid (INR)',
      'Balance Due (INR)',
      'Preferred Pay Date',
      'Parent Name',
      'Parent Phone',
      'Parent Email',
      'Payment Method',
      'Receipt ID',
      'UPI Ref',
    ];
    final lines = [headerRow.map(csvCell).join(',')];
    for (final f in rows) {
      final st = state.students.cast<Student?>().firstWhere(
            (s) => s?.id == f.studentId,
            orElse: () => null,
          );
      final b = state.batches.cast<Batch?>().firstWhere(
            (x) => x?.id == f.batchId,
            orElse: () => null,
          );
      final p = state.getStudentParents(st).firstOrNull;
      final bal = (f.amount - f.paid).clamp(0, f.amount);
      lines.add([
        st?.name ?? '',
        b?.name ?? '',
        f.month,
        f.status.label,
        f.amount,
        f.paid,
        bal,
        formatFeeDueDateFull(f.dueDate, f.month, b?.dueDay),
        p?.name ?? '',
        p?.phone ?? '',
        p?.email ?? '',
        f.method ?? '',
        f.receiptId ?? '',
        f.paymentRequest?.refId ?? '',
      ].map(csvCell).join(','));
    }

    final slug = m.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/skyore_fees_$slug.csv');
      await file.writeAsString('\uFEFF${lines.join('\r\n')}');
      await Share.shareXFiles([XFile(file.path)], text: 'Skyore Fees $m');
    } catch (_) {}
    if (mounted) {
      showSkyoreToast(
        context,
        'Downloaded Excel sheet for $m',
        tone: SkyoreToastTone.success,
      );
    }
  }

  Future<void> _openScanPdfDialog(AppState state) async {
    String? pickLabel;
    List<String> approved = [];
    List<String> notApproved = [];
    String? errorMsg;

    await openSkyoreDialogCard(
      context,
      title: 'Scan statement PDF',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Upload your payment app statement (.pdf). Matching UPI reference IDs or parent amounts will be marked Approved automatically.',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: SkyoreColors.onSurfaceMuted,
                  ),
            ),
            const SizedBox(height: SkyoreSpacing.md),
            OutlinedButton.icon(
              onPressed: () async {
                final pickedFiles = await FilePicker.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['pdf'],
                );
                if (pickedFiles.isEmpty) return;
                final picked = pickedFiles.first;
                final bytes = await picked.readAsBytes();
                if (bytes.length > 300 * 1024) {
                  setDlgState(() {
                    pickLabel = null;
                    errorMsg = 'PDF size must not exceed 300 KB.';
                  });
                  if (ctx.mounted) {
                    showSkyoreToast(
                      ctx,
                      'PDF size must not exceed 300 KB',
                      tone: SkyoreToastTone.error,
                    );
                  }
                  return;
                }
                setDlgState(() {
                  pickLabel = 'Scanning ${picked.name}...';
                  errorMsg = null;
                });
                try {
                  final text = FileParsers.extractPdfText(bytes);
                  final out = await state.scanStatementPdf(
                    fileName: picked.name,
                    rawText: text,
                  );
                  setDlgState(() {
                    pickLabel = 'Scanned ${picked.name}';
                    approved = out.approved;
                    notApproved = out.notApproved;
                  });
                  if (ctx.mounted) {
                    showSkyoreToast(
                      ctx,
                      'PDF scanned: ${out.approved.length} approved, ${out.notApproved.length} not approved',
                      tone: out.approved.isNotEmpty
                          ? SkyoreToastTone.success
                          : SkyoreToastTone.info,
                    );
                  }
                } catch (_) {
                  setDlgState(() => errorMsg = 'Could not read PDF file.');
                }
              },
              icon: const Icon(Icons.upload_file, color: SkyoreColors.link),
              label: Text(pickLabel ?? 'Choose statement PDF'),
            ),
            if (errorMsg != null) ...[
              const SizedBox(height: SkyoreSpacing.sm),
              Text(
                errorMsg!,
                style: Theme.of(ctx)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: SkyoreColors.statusOverdue),
              ),
            ],
            if (pickLabel != null && errorMsg == null) ...[
              const SizedBox(height: SkyoreSpacing.md),
              Container(
                padding: const EdgeInsets.all(SkyoreSpacing.sm),
                decoration: BoxDecoration(
                  color: SkyoreColors.statusPaid.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(SkyoreRadii.button),
                  border: Border.all(
                    color: SkyoreColors.statusPaid.withOpacity(0.30),
                  ),
                ),
                child: Text(
                  'Approved (${approved.length}): ${approved.isNotEmpty ? approved.join(', ') : 'None matched'}',
                  style: Theme.of(ctx)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: SkyoreColors.statusPaid),
                ),
              ),
              const SizedBox(height: SkyoreSpacing.xs),
              Container(
                padding: const EdgeInsets.all(SkyoreSpacing.sm),
                decoration: BoxDecoration(
                  color: SkyoreColors.statusOverdue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(SkyoreRadii.button),
                  border: Border.all(
                    color: SkyoreColors.statusOverdue.withOpacity(0.30),
                  ),
                ),
                child: Text(
                  'Not approved (${notApproved.length}): ${notApproved.isNotEmpty ? notApproved.join(', ') : 'None flagged'}',
                  style: Theme.of(ctx)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: SkyoreColors.statusOverdue),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openToolsSheet(AppState state) {
    openSkyoreSheet(
      context,
      title: 'Fee tools',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _exportExcel(state);
            },
            icon: const Icon(Icons.table_view, color: SkyoreColors.link),
            label: const Text('Export Excel (CSV)'),
          ),
          const SizedBox(height: SkyoreSpacing.xs),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _openScanPdfDialog(state);
            },
            icon: const Icon(
              Icons.document_scanner,
              color: SkyoreColors.statusPaid,
            ),
            label: const Text('Scan statement PDF'),
          ),
          const SizedBox(height: SkyoreSpacing.xs),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _viewMode = _viewMode == 'cards' ? 'list' : 'cards';
              });
            },
            icon: Icon(
              _viewMode == 'cards' ? Icons.view_list : Icons.grid_view,
              color: SkyoreColors.onSurfaceMuted,
            ),
            label: Text(
              'Switch to ${_viewMode == 'cards' ? 'compact list' : 'cards'} view',
            ),
          ),
        ],
      ),
    );
  }

  bool _matchesStatus(FeeRecord f, String stKey) {
    if (stKey == 'All status') return true;
    if (stKey == 'Needs approval') {
      return f.paymentRequest?.status == 'Pending';
    }
    return f.status.label == stKey;
  }

  void _openFilterSheet(AppState state, List<FeeRecord> monthSearchPool) {
    const statuses = [
      'All status',
      'Needs approval',
      'Overdue',
      'Partial',
      'Pending',
      'Paid',
    ];
    final tmpStatuses = {..._selectedStatuses};
    final tmpBatches = {..._selectedBatches};

    openSkyoreSheet(
      context,
      title: 'Filter',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final count = monthSearchPool.where((f) {
            final bOk = tmpBatches.isEmpty || tmpBatches.contains(f.batchId);
            final sOk = tmpStatuses.isEmpty ||
                tmpStatuses.any((st) => _matchesStatus(f, st));
            return bOk && sOk;
          }).length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Status (multi-select)',
                style: Theme.of(ctx)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: SkyoreColors.onSurfaceMuted),
              ),
              const SizedBox(height: SkyoreSpacing.xs),
              Wrap(
                spacing: SkyoreSpacing.xs,
                runSpacing: SkyoreSpacing.xs,
                children: [
                  for (final st in statuses)
                    ChoiceChip(
                      label: Text(
                        '$st (${monthSearchPool.where((f) => _matchesStatus(f, st)).length})',
                      ),
                      selected: st == 'All status'
                          ? tmpStatuses.isEmpty
                          : tmpStatuses.contains(st),
                      selectedColor: SkyoreColors.primary,
                      labelStyle: TextStyle(
                        color: (st == 'All status'
                                ? tmpStatuses.isEmpty
                                : tmpStatuses.contains(st))
                            ? Colors.white
                            : SkyoreColors.onSurface,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setSheetState(() {
                        if (st == 'All status') {
                          tmpStatuses.clear();
                        } else if (tmpStatuses.contains(st)) {
                          tmpStatuses.remove(st);
                        } else {
                          tmpStatuses.add(st);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: SkyoreSpacing.md),
              Text(
                'Batch (multi-select)',
                style: Theme.of(ctx)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: SkyoreColors.onSurfaceMuted),
              ),
              const SizedBox(height: SkyoreSpacing.xs),
              Wrap(
                spacing: SkyoreSpacing.xs,
                runSpacing: SkyoreSpacing.xs,
                children: [
                  ChoiceChip(
                    label: const Text('All batches'),
                    selected: tmpBatches.isEmpty,
                    selectedColor: SkyoreColors.primary,
                    labelStyle: TextStyle(
                      color: tmpBatches.isEmpty
                          ? Colors.white
                          : SkyoreColors.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setSheetState(() => tmpBatches.clear()),
                  ),
                  for (final b in state.batches)
                    ChoiceChip(
                      label: Text(b.name),
                      selected: tmpBatches.contains(b.id),
                      selectedColor: SkyoreColors.primary,
                      labelStyle: TextStyle(
                        color: tmpBatches.contains(b.id)
                            ? Colors.white
                            : SkyoreColors.onSurface,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setSheetState(() {
                        if (tmpBatches.contains(b.id)) {
                          tmpBatches.remove(b.id);
                        } else {
                          tmpBatches.add(b.id);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: SkyoreSpacing.md),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _selectedStatuses = tmpStatuses;
                    _selectedBatches = tmpBatches;
                  });
                },
                child: Text('Show $count results'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;
    final m = state.selectedMonth;
    final studentsById = {for (final s in state.students) s.id: s};
    final batchesById = {for (final b in state.batches) b.id: b};

    final monthFees = state.fees
        .where((f) => f.month == m && f.status != FeeStatus.voided)
        .toList();
    final collectedTotal = monthFees.fold<int>(0, (s, f) => s + f.paid);
    final pendingTotal = monthFees
        .where((f) =>
            f.status == FeeStatus.pending || f.status == FeeStatus.partial)
        .fold<int>(0, (s, f) => s + (f.amount - f.paid).clamp(0, f.amount));
    final overdueTotal = monthFees
        .where((f) => f.status == FeeStatus.overdue)
        .fold<int>(0, (s, f) => s + (f.amount - f.paid).clamp(0, f.amount));

    final rawTotal = collectedTotal + pendingTotal + overdueTotal;
    final grandTotal = rawTotal > 0 ? rawTotal : 1;
    final paidPct = rawTotal > 0 ? ((collectedTotal / grandTotal) * 100).round() : 0;
    final pendPct = rawTotal > 0 ? ((pendingTotal / grandTotal) * 100).round() : 0;
    final overPct = rawTotal > 0 ? (100 - paidPct - pendPct).clamp(0, 100) : 0;

    final q = _query.trim().toLowerCase();
    final monthSearchPool = state.fees.where((f) {
      if (f.month != m) return false;
      if (q.isEmpty) return true;
      final st = studentsById[f.studentId];
      final b = batchesById[f.batchId];
      final ref = (f.paymentRequest?.refId ?? '').toLowerCase();
      return (st?.name.toLowerCase().contains(q) ?? false) ||
          (b?.name.toLowerCase().contains(q) ?? false) ||
          ref.contains(q);
    }).toList();

    final filtered = monthSearchPool.where((f) {
      final bOk =
          _selectedBatches.isEmpty || _selectedBatches.contains(f.batchId);
      final sOk = _selectedStatuses.isEmpty ||
          _selectedStatuses.any((st) => _matchesStatus(f, st));
      return bOk && sOk;
    }).toList()
      ..sort((a, b) {
        final ap = a.paymentRequest?.status == 'Pending' ? 1 : 0;
        final bp = b.paymentRequest?.status == 'Pending' ? 1 : 0;
        return bp.compareTo(ap);
      });

    final hasFilter =
        _selectedStatuses.isNotEmpty || _selectedBatches.isNotEmpty || q.isNotEmpty;
    final noBatchesYet = !hasFilter && state.batches.isEmpty;
    final noStudentsYet =
        !hasFilter && state.batches.isNotEmpty && state.students.isEmpty;

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header matching Fees.html + admin-fees.js
              Container(
                padding: const EdgeInsets.fromLTRB(
                  SkyoreSpacing.screen,
                  SkyoreSpacing.lg,
                  SkyoreSpacing.screen,
                  SkyoreSpacing.md,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: SkyoreColors.slate.withOpacity(0.12),
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Fees', style: textTheme.headlineLarge),
                    Row(
                      children: [
                        InkWell(
                          borderRadius:
                              BorderRadius.circular(SkyoreRadii.button),
                          onTap: () => _openMonthPicker(state),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              children: [
                                Text(m, style: textTheme.labelLarge),
                                const SizedBox(width: 2),
                                const Icon(Icons.expand_more, size: 20),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () => openAdminQrSheet(context, state),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            backgroundColor: SkyoreColors.surfaceContainerHigh,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(SkyoreRadii.button),
                              side: BorderSide(
                                color: SkyoreColors.slate.withOpacity(0.20),
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.qr_code_scanner, size: 20),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () => _openToolsSheet(state),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            backgroundColor: SkyoreColors.surfaceContainerHigh,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(SkyoreRadii.button),
                              side: BorderSide(
                                color: SkyoreColors.slate.withOpacity(0.20),
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.more_vert, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SkyoreSpacing.screen,
                    vertical: SkyoreSpacing.md,
                  ),
                  children: [
                    // Collection Health Summary Card
                    ScheduleCard(
                      padding: const EdgeInsets.all(SkyoreSpacing.md),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              height: 8,
                              color: SkyoreColors.surfaceContainerHigh,
                              child: Row(
                                children: [
                                  if (paidPct > 0)
                                    Expanded(
                                      flex: paidPct,
                                      child: const ColoredBox(
                                        color: SkyoreColors.statusPaid,
                                      ),
                                    ),
                                  if (pendPct > 0)
                                    Expanded(
                                      flex: pendPct,
                                      child: const ColoredBox(
                                        color: SkyoreColors.statusPartial,
                                      ),
                                    ),
                                  if (overPct > 0)
                                    Expanded(
                                      flex: overPct,
                                      child: const ColoredBox(
                                        color: SkyoreColors.statusOverdue,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: SkyoreSpacing.md),
                          IntrinsicHeight(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              'Collected',
                                              style: textTheme.bodyMedium?.copyWith(
                                                color:
                                                    SkyoreColors.onSurfaceMuted,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: SkyoreColors
                                                    .surfaceContainerHigh,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '$paidPct%',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: SkyoreColors
                                                      .onSurfaceMuted,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          fmtINR(collectedTotal),
                                          style:
                                              textTheme.titleMedium?.copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                VerticalDivider(
                                  width: 1,
                                  color: SkyoreColors.slate.withOpacity(0.25),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Pending',
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: SkyoreColors.onSurfaceMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          fmtINR(pendingTotal),
                                          style:
                                              textTheme.titleMedium?.copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                VerticalDivider(
                                  width: 1,
                                  color: SkyoreColors.slate.withOpacity(0.25),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Overdue',
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: SkyoreColors.onSurfaceMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          fmtINR(overdueTotal),
                                          style:
                                              textTheme.titleMedium?.copyWith(
                                            color: SkyoreColors.statusOverdue,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),

                    SearchFilterBar(
                      controller: _searchCtrl,
                      hintText: 'Search student or UPI ref',
                      onChanged: (v) => setState(() => _query = v),
                      onFilterTap: () =>
                          _openFilterSheet(state, monthSearchPool),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),

                    if (filtered.isEmpty)
                      EmptyStateCard(
                        icon: noBatchesYet
                            ? Icons.layers_outlined
                            : Icons.receipt_long_outlined,
                        title: hasFilter
                            ? 'No fees match these filters'
                            : (noBatchesYet
                                ? 'Create a batch first'
                                : (noStudentsYet
                                    ? 'No fee records yet'
                                    : 'No fees recorded for $m')),
                        subtitle: hasFilter
                            ? 'Reset search, status, or batch filters to see all student fee records.'
                            : (noBatchesYet
                                ? 'Create a batch first, then add students to start tracking monthly tuition fees.'
                                : (noStudentsYet
                                    ? 'Add students to a batch to start tracking monthly tuition fees.'
                                    : 'Switch month above or add students to generate fee records.')),
                        actionLabel: (!hasFilter && !noBatchesYet && noStudentsYet)
                            ? null
                            : (hasFilter
                                ? 'Reset filters'
                                : (noBatchesYet
                                    ? '+ Create first batch'
                                    : 'Record payment')),
                        onAction: () {
                          if (hasFilter) {
                            setState(() {
                              _searchCtrl.clear();
                              _query = '';
                              _selectedStatuses.clear();
                              _selectedBatches.clear();
                            });
                          } else if (noBatchesYet) {
                            context.push(SkyoreRoutes.batchCreate);
                          }
                        },
                      )
                    else
                      for (final f in filtered) ...[
                        _FeeRowCard(
                          fee: f,
                          studentName:
                              studentsById[f.studentId]?.name ?? 'Student',
                          batchName: batchesById[f.batchId]?.name ?? '',
                          compact: _viewMode == 'list',
                          onTap: () {
                            if (f.paymentRequest?.status == 'Pending') {
                              _openVerifySheet(state, f);
                              return;
                            }
                            if ((f.status == FeeStatus.paid ||
                                    f.status == FeeStatus.voided) &&
                                (f.receiptId?.isNotEmpty ?? false)) {
                              context.push(
                                '${SkyoreRoutes.receipt}?receiptId=${Uri.encodeComponent(f.receiptId!)}',
                              );
                            } else {
                              context.push(
                                '${SkyoreRoutes.recordPayment}?feeId=${Uri.encodeComponent(f.id)}',
                              );
                            }
                          },
                        ),
                        const SizedBox(height: SkyoreSpacing.sm),
                      ],
                  ],
                ),
              ),
              // Sticky Thumb-Zone Primary CTA
              Container(
                padding: const EdgeInsets.fromLTRB(
                  SkyoreSpacing.screen,
                  SkyoreSpacing.sm,
                  SkyoreSpacing.screen,
                  SkyoreSpacing.sm,
                ),
                color: SkyoreColors.surface.withOpacity(0.95),
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (state.batches.isEmpty) {
                      openBatchRequiredDialog(context, entity: 'student');
                      return;
                    }
                    if (state.fees.isEmpty) {
                      showSkyoreToast(
                        context,
                        'Add a student to a batch first before recording fees',
                      );
                      context.push(SkyoreRoutes.studentAddStep1);
                      return;
                    }
                    final firstDue = state.fees.cast<FeeRecord?>().firstWhere(
                          (f) =>
                              f!.month == m &&
                              (f.status == FeeStatus.overdue ||
                                  f.status == FeeStatus.partial ||
                                  f.status == FeeStatus.pending),
                          orElse: () => state.fees.cast<FeeRecord?>().firstWhere(
                                (f) =>
                                    f!.status == FeeStatus.overdue ||
                                    f.status == FeeStatus.partial ||
                                    f.status == FeeStatus.pending,
                                orElse: () => state.fees.first,
                              ),
                        );
                    context.push(
                      '${SkyoreRoutes.recordPayment}?feeId=${Uri.encodeComponent(firstDue!.id)}',
                    );
                  },
                  icon: const Icon(Icons.payments, size: 20),
                  label: const Text('Record payment'),
                ),
              ),
              const AdminTabBar(currentIndex: 1),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeeRowCard extends StatelessWidget {
  const _FeeRowCard({
    required this.fee,
    required this.studentName,
    required this.batchName,
    required this.compact,
    required this.onTap,
  });

  final FeeRecord fee;
  final String studentName;
  final String batchName;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isVoid = fee.status == FeeStatus.voided;
    final hasReq = fee.paymentRequest?.status == 'Pending';

    if (compact) {
      return ScheduleCard(
        padding: const EdgeInsets.symmetric(
          horizontal: SkyoreSpacing.md,
          vertical: SkyoreSpacing.sm,
        ),
        borderColor: hasReq ? SkyoreColors.statusPartial.withOpacity(0.50) : null,
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      studentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isVoid
                            ? SkyoreColors.onSurfaceMuted
                            : SkyoreColors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: SkyoreSpacing.sm),
                  StatusBadge(
                    label: hasReq ? 'Verify' : fee.status.label,
                    tone: fee.status.label,
                  ),
                ],
              ),
            ),
            const SizedBox(width: SkyoreSpacing.sm),
            Text(
              fmtINR(fee.amount),
              style: textTheme.labelLarge?.copyWith(
                color: isVoid
                    ? SkyoreColors.onSurfaceMuted
                    : SkyoreColors.onSurface,
                decoration: isVoid ? TextDecoration.lineThrough : null,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    final sub = fee.status == FeeStatus.voided
        ? (fee.note.isNotEmpty ? fee.note : 'Voided · ${fee.dueDate}')
        : fee.status == FeeStatus.partial
            ? '$batchName · Paid ${fmtINR(fee.paid)}'
            : fee.status == FeeStatus.paid
                ? '$batchName · ${fee.method ?? 'UPI'}'
                : '$batchName · Due ${fee.dueDate}';

    return ScheduleCard(
      padding: const EdgeInsets.all(SkyoreSpacing.md),
      borderColor: hasReq ? SkyoreColors.statusPartial.withOpacity(0.50) : null,
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  studentName,
                  style: textTheme.titleMedium?.copyWith(
                    color: isVoid
                        ? SkyoreColors.onSurfaceMuted
                        : SkyoreColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: textTheme.bodyMedium?.copyWith(
                    color: SkyoreColors.onSurfaceMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (hasReq) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Verification pending · ${fee.paymentRequest!.refId}',
                    style: textTheme.labelSmall?.copyWith(
                      color: SkyoreColors.statusPartial,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: SkyoreSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmtINR(fee.amount),
                style: textTheme.labelLarge?.copyWith(
                  color: isVoid
                      ? SkyoreColors.onSurfaceMuted
                      : SkyoreColors.onSurface,
                  decoration: isVoid ? TextDecoration.lineThrough : null,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              FeeStatusBadge(status: fee.status),
            ],
          ),
        ],
      ),
    );
  }
}
