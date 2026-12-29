import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/file_parsers.dart';
import '../../utils/validators.dart';
import '../../widgets/skyore_widgets.dart';

class ImportStudentsScreen extends StatefulWidget {
  const ImportStudentsScreen({super.key, this.batchId});
  final String? batchId;

  @override
  State<ImportStudentsScreen> createState() => _ImportStudentsScreenState();
}

class _ImportStudentsScreenState extends State<ImportStudentsScreen> {
  List<ImportedStudentRow> _rows = [];
  bool _autoCreateBatches = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final quota =
          context.read<AppState>().checkActiveQuota(kind: 'student', extraCount: 1);
      if (!quota.allowed) {
        showSkyoreToast(context, quota.reason, tone: SkyoreToastTone.error);
        context.go(SkyoreRoutes.adminStudents);
      }
    });
  }

  Future<void> _showRequiredColumnsDisclaimer() async {
    final goPick = await openSkyoreDialogCard<bool>(
      context,
      title: 'Required columns',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            "Include these columns in your CSV, Excel, or PDF. Files without a parent @gmail.com won't be accepted.",
            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                  color: SkyoreColors.onSurfaceMuted,
                ),
          ),
          const SizedBox(height: SkyoreSpacing.md),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: SkyoreSpacing.xs,
            crossAxisSpacing: SkyoreSpacing.xs,
            childAspectRatio: 3.4,
            children: const [
              _ColTag('Parent Gmail *'),
              _ColTag('Parent Name'),
              _ColTag('Student Name'),
              _ColTag('Parent Phone'),
            ],
          ),
          const SizedBox(height: SkyoreSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Return'),
                ),
              ),
              const SizedBox(width: SkyoreSpacing.sm),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Continue'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (goPick == true && mounted) {
      await _pickAndParseFile();
    }
  }

  Future<void> _pickAndParseFile() async {
    final pickedFiles = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'xls', 'pdf', 'txt', 'tsv'],
    );
    if (pickedFiles.isEmpty) return;
    final picked = pickedFiles.first;
    final bytes = await picked.readAsBytes();

    final ext = (picked.extension ?? '').toLowerCase();
    try {
      List<List<String>> matrix = [];
      if (ext == 'csv' || ext == 'txt' || ext == 'tsv') {
        matrix = FileParsers.parseCsvMatrix(utf8.decode(bytes, allowMalformed: true));
      } else if (ext == 'pdf') {
        final rawText = FileParsers.extractPdfText(bytes);
        matrix = rawText
            .split(RegExp(r'\r?\n'))
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .map((l) => l.contains(',')
                ? l.split(',').map((c) => c.trim()).toList()
                : l.split(RegExp(r'\t|\s{2,}|\|')).map((c) => c.trim()).toList())
            .toList();
      } else {
        matrix = FileParsers.parseXlsxMatrix(bytes);
      }

      final parsed = FileParsers.mapMatrixToStudentRows(matrix);
      if (parsed.isEmpty) {
        if (mounted) {
          showSkyoreToast(
            context,
            'No student rows found in file',
            tone: SkyoreToastTone.error,
          );
        }
        return;
      }

      final missingGmail = parsed
          .where((r) =>
              r.email.isEmpty ||
              !RegExp(r'^[^\s@]+@gmail\.com$', caseSensitive: false)
                  .hasMatch(r.email))
          .length;
      if (missingGmail > 0 && mounted) {
        final retry = await openSkyoreDialogCard<bool>(
          context,
          title: 'Missing Parent Gmail',
          builder: (ctx) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                missingGmail == parsed.length
                    ? 'No parent @gmail.com addresses were found. Add them and re-upload.'
                    : '$missingGmail of ${parsed.length} rows are missing a parent @gmail.com address. Add them and re-upload.',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: SkyoreColors.onSurfaceMuted,
                    ),
              ),
              const SizedBox(height: SkyoreSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Return'),
                    ),
                  ),
                  const SizedBox(width: SkyoreSpacing.sm),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Choose file'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
        if (retry == true && mounted) await _pickAndParseFile();
        return;
      }

      if (mounted) {
        setState(() => _rows = parsed);
        showSkyoreToast(
          context,
          'Loaded ${parsed.length} students from ${picked.name}',
          tone: SkyoreToastTone.success,
        );
      }
    } catch (_) {
      if (mounted) {
        showSkyoreToast(
          context,
          'Could not read ${picked.name}. Check file format.',
          tone: SkyoreToastTone.error,
        );
      }
    }
  }

  Future<void> _fixRowPhone(ImportedStudentRow row) async {
    final ctrl = TextEditingController(text: row.phone);
    final formKey = GlobalKey<FormState>();
    await openSkyoreDialogCard(
      context,
      title: 'Fix row · ${row.name.isNotEmpty ? row.name : 'Student'}',
      builder: (ctx) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Parent phone', style: Theme.of(ctx).textTheme.labelSmall),
            const SizedBox(height: SkyoreSpacing.xs),
            TextFormField(
              controller: ctrl,
              keyboardType: TextInputType.phone,
              inputFormatters: SkyoreValidators.digitsOnlyFormatters(),
              decoration: const InputDecoration(
                hintText: '10-digit phone number',
              ),
              validator: (v) =>
                  SkyoreValidators.validatePhone(v, required: true),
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
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setState(() {
                        row.phone = ctrl.text.trim();
                        row.valid = row.name.isNotEmpty &&
                            SkyoreValidators.phoneRe.hasMatch(row.phone);
                      });
                      Navigator.pop(ctx);
                      showSkyoreToast(
                        context,
                        'Updated phone for ${row.name.isNotEmpty ? row.name : 'student'}',
                        tone: SkyoreToastTone.success,
                      );
                    },
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final textTheme = Theme.of(context).textTheme;
    final batch = state.batches.cast<Batch?>().firstWhere(
          (b) =>
              b?.id == (widget.batchId ?? state.activeData.selectedBatchId),
          orElse: () => state.batches.firstOrNull,
        );

    final validCount = _rows.where((r) => r.valid).length;
    final invalidCount = _rows.length - validCount;
    final detectedCounts = <String, int>{};
    for (final r in _rows) {
      final bn = r.batchName.trim();
      if (bn.isNotEmpty) detectedCounts[bn] = (detectedCounts[bn] ?? 0) + 1;
    }

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: SkyoreSpacing.screen,
                  vertical: SkyoreSpacing.xl,
                ),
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
                  if (batch == null)
                    EmptyStateCard(
                      icon: Icons.layers_outlined,
                      title: 'Create a batch first',
                      subtitle:
                          'You need at least one batch before adding or importing students.',
                      actionLabel: '+ Create first batch',
                      onAction: () => context.push(SkyoreRoutes.batchCreate),
                    )
                  else ...[
                    Text('Import students', style: textTheme.displayMedium),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Text(
                      'Upload a CSV or Excel sheet and review rows before saving.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(SkyoreSpacing.md),
                      decoration: BoxDecoration(
                        color: SkyoreColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(SkyoreRadii.card),
                        border: Border.all(
                          color: SkyoreColors.slate.withOpacity(0.20),
                        ),
                      ),
                      child: OutlinedButton.icon(
                        onPressed: _showRequiredColumnsDisclaimer,
                        icon: const Icon(
                          Icons.upload_file,
                          color: SkyoreColors.link,
                        ),
                        label: const Text('Choose CSV or Excel file'),
                      ),
                    ),
                    if (detectedCounts.isNotEmpty) ...[
                      const SizedBox(height: SkyoreSpacing.md),
                      ScheduleCard(
                        padding: const EdgeInsets.all(SkyoreSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Detected Batches',
                                  style: textTheme.titleMedium,
                                ),
                                Text(
                                  '${detectedCounts.length} ${detectedCounts.length == 1 ? 'batch' : 'batches'}',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: SkyoreColors.onSurfaceMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: SkyoreSpacing.sm),
                            Wrap(
                              spacing: SkyoreSpacing.xs,
                              runSpacing: SkyoreSpacing.xs,
                              children: [
                                for (final e in detectedCounts.entries)
                                  Chip(
                                    label: Text(
                                      '${e.key} (${e.value}${state.batches.any((b) => b.name.toLowerCase() == e.key.toLowerCase()) ? '' : ' · New'})',
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                            CheckboxListTile(
                              value: _autoCreateBatches,
                              onChanged: (v) => setState(
                                () => _autoCreateBatches = v ?? true,
                              ),
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Auto-create missing batches',
                                style: textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_rows.isNotEmpty) ...[
                      const SizedBox(height: SkyoreSpacing.md),
                      Container(
                        decoration: BoxDecoration(
                          color: SkyoreColors.surfaceContainer,
                          borderRadius:
                              BorderRadius.circular(SkyoreRadii.card),
                          border: Border.all(
                            color: SkyoreColors.slate.withOpacity(0.20),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: SkyoreSpacing.md,
                                vertical: SkyoreSpacing.sm,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Loaded rows',
                                    style: textTheme.titleMedium,
                                  ),
                                  Text(
                                    invalidCount > 0
                                        ? '$invalidCount ${invalidCount == 1 ? 'row needs' : 'rows need'} fixing'
                                        : '${_rows.length} rows valid',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: invalidCount > 0
                                          ? SkyoreColors.statusOverdue
                                          : SkyoreColors.statusPaid,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Divider(
                              height: 1,
                              color: SkyoreColors.slate.withOpacity(0.20),
                            ),
                            for (var i = 0; i < _rows.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  color: SkyoreColors.slate.withOpacity(0.15),
                                ),
                              InkWell(
                                onTap: _rows[i].valid
                                    ? null
                                    : () => _fixRowPhone(_rows[i]),
                                child: Container(
                                  color: _rows[i].valid
                                      ? null
                                      : SkyoreColors.statusOverdue
                                          .withOpacity(0.12),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: SkyoreSpacing.md,
                                    vertical: SkyoreSpacing.sm,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          _rows[i].name.isNotEmpty
                                              ? _rows[i].name
                                              : 'Missing name',
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: _rows[i].valid
                                                ? SkyoreColors.onSurface
                                                : SkyoreColors.statusOverdue,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          _rows[i].grade,
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: _rows[i].valid
                                                ? SkyoreColors.onSurfaceMuted
                                                : SkyoreColors.statusOverdue,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          _rows[i].valid
                                              ? _rows[i].phone
                                              : 'Invalid phone · Tap',
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: _rows[i].valid
                                                ? SkyoreColors.onSurface
                                                : SkyoreColors.statusOverdue,
                                            fontWeight: _rows[i].valid
                                                ? FontWeight.w400
                                                : FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (validCount > 0) ...[
                        const SizedBox(height: SkyoreSpacing.md),
                        ElevatedButton(
                          onPressed: () async {
                            final qCheck = state.checkActiveQuota(
                              kind: 'student',
                              extraCount: validCount,
                            );
                            if (!qCheck.allowed) {
                              showSkyoreToast(
                                context,
                                qCheck.reason,
                                tone: SkyoreToastTone.error,
                              );
                              return;
                            }
                            final res = await state.importStudents(
                              rows: _rows,
                              defaultBatch: batch,
                              autoCreateBatches: _autoCreateBatches,
                            );
                            if (!mounted) return;
                            if (res.duplicates > 0 || res.missingBatch > 0) {
                              showSkyoreToast(
                                context,
                                'Imported ${res.imported} students (${res.duplicates} dup, ${res.missingBatch} missing batch skipped)',
                              );
                            }
                            context.go(SkyoreRoutes.accessCodesReady);
                          },
                          child: Text('Import students ($validCount valid)'),
                        ),
                      ],
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ColTag extends StatelessWidget {
  const _ColTag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: SkyoreColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(SkyoreRadii.button),
        border: Border.all(color: SkyoreColors.slate.withOpacity(0.20)),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}
