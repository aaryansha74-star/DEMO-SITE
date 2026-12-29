import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../router/app_router.dart';
import '../../state/app_state.dart';
import '../../theme/skyore_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/skyore_widgets.dart';

class AccessCodesReadyScreen extends StatelessWidget {
  const AccessCodesReadyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final codes = context.watch<AppState>().generatedCodes;

    return Scaffold(
      body: StormyHalfBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: Padding(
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
                          icon: Icons.close,
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(SkyoreRoutes.adminParents);
                            }
                          },
                        ),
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 8,
                        color: SkyoreColors.surfaceContainerHigh,
                        child: const FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: 1.0,
                          child: ColoredBox(color: SkyoreColors.statusPaid),
                        ),
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Setup complete · Ready to share',
                          style: textTheme.bodyMedium?.copyWith(
                            color: SkyoreColors.onSurfaceMuted,
                          ),
                        ),
                        Text(
                          '100%',
                          style: textTheme.labelSmall?.copyWith(
                            color: SkyoreColors.statusPaid,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    Text('Access codes ready', style: textTheme.displayMedium),
                    const SizedBox(height: SkyoreSpacing.sm),
                    Text(
                      'Share these one-time codes with parents.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: SkyoreColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    ElevatedButton.icon(
                      onPressed: () async {
                        if (codes.isEmpty) {
                          showSkyoreToast(context, 'No access codes to export yet');
                          return;
                        }
                        final csv = 'Parent,Username,Access Code\n' +
                            codes
                                .map((c) => [c.parentName, c.username, c.code]
                                    .map(csvCell)
                                    .join(','))
                                .join('\n');
                        try {
                          final dir = await getTemporaryDirectory();
                          final file = File(
                            '${dir.path}/skyore_parent_access_codes.csv',
                          );
                          await file.writeAsString(csv);
                          await Share.shareXFiles(
                            [XFile(file.path)],
                            text: 'Skyore Parent Access Codes',
                          );
                        } catch (_) {
                          await Clipboard.setData(ClipboardData(text: csv));
                        }
                        if (context.mounted) {
                          showSkyoreToast(
                            context,
                            'Access codes CSV downloaded',
                            tone: SkyoreToastTone.success,
                          );
                        }
                      },
                      icon: const Icon(Icons.download, size: 20),
                      label: const Text('Download sheet'),
                    ),
                    const SizedBox(height: SkyoreSpacing.md),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: SkyoreColors.surfaceContainer,
                          borderRadius:
                              BorderRadius.circular(SkyoreRadii.card),
                          border: Border.all(
                            color: SkyoreColors.slate.withOpacity(0.20),
                          ),
                        ),
                        child: codes.isEmpty
                            ? Center(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.all(SkyoreSpacing.lg),
                                  child: Text(
                                    'No access codes generated yet.',
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: SkyoreColors.onSurfaceMuted,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                itemCount: codes.length,
                                separatorBuilder: (_, __) => Divider(
                                  height: 1,
                                  color: SkyoreColors.slate.withOpacity(0.15),
                                ),
                                itemBuilder: (ctx, index) {
                                  final entry = codes[index];
                                  return Padding(
                                    padding: const EdgeInsets.all(
                                      SkyoreSpacing.md,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                entry.parentName,
                                                style: textTheme.titleMedium,
                                              ),
                                              Text(
                                                entry.username,
                                                style: textTheme.bodyMedium
                                                    ?.copyWith(
                                                  color: SkyoreColors
                                                      .onSurfaceMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () async {
                                            await Clipboard.setData(
                                              ClipboardData(text: entry.code),
                                            );
                                            if (ctx.mounted) {
                                              showSkyoreToast(
                                                ctx,
                                                'Copied ${entry.code}',
                                                tone: SkyoreToastTone.success,
                                              );
                                            }
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: SkyoreSpacing.sm,
                                              vertical: SkyoreSpacing.xs,
                                            ),
                                            decoration: BoxDecoration(
                                              color: SkyoreColors
                                                  .surfaceContainerHigh,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                SkyoreRadii.sm,
                                              ),
                                              border: Border.all(
                                                color: SkyoreColors.slate
                                                    .withOpacity(0.20),
                                              ),
                                            ),
                                            child: Text(
                                              entry.code,
                                              style: textTheme.labelLarge
                                                  ?.copyWith(
                                                color: SkyoreColors.link,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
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
