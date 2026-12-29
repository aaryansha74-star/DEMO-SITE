import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/user_role.dart';
import '../router/app_router.dart';
import '../theme/skyore_theme.dart';

enum SkyoreToastTone { info, success, error }

OverlayEntry? _activeTopToast;
OverlayEntry? _activeUndoToast;

void showSkyoreToast(
  BuildContext context,
  String message, {
  SkyoreToastTone tone = SkyoreToastTone.info,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _activeTopToast?.remove();
  _activeTopToast = null;

  final borderColor = switch (tone) {
    SkyoreToastTone.error => SkyoreColors.statusOverdue.withOpacity(0.50),
    SkyoreToastTone.success => SkyoreColors.statusPaid.withOpacity(0.50),
    SkyoreToastTone.info => SkyoreColors.link.withOpacity(0.40),
  };
  final textColor = switch (tone) {
    SkyoreToastTone.error => SkyoreColors.statusOverdue,
    SkyoreToastTone.success => SkyoreColors.statusPaid,
    SkyoreToastTone.info => SkyoreColors.onSurface,
  };

  late OverlayEntry entry;
  Timer? timer;

  entry = OverlayEntry(
    builder: (ctx) => Positioned(
      top: MediaQuery.of(ctx).padding.top + 12,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: SkyoreSpacing.md,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.96),
                borderRadius: BorderRadius.circular(SkyoreRadii.card),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(
                    color: SkyoreColors.primary.withOpacity(0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: Text(
                      message,
                      style: Theme.of(ctx)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: textColor),
                    ),
                  ),
                  if (tone == SkyoreToastTone.error) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        timer?.cancel();
                        entry.remove();
                        if (_activeTopToast == entry) _activeTopToast = null;
                      },
                      child: Text(
                        'Dismiss',
                        style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                              color: textColor,
                              decoration: TextDecoration.underline,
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

  _activeTopToast = entry;
  overlay.insert(entry);
  if (tone != SkyoreToastTone.error) {
    timer = Timer(const Duration(milliseconds: 2800), () {
      if (entry.mounted) entry.remove();
      if (_activeTopToast == entry) _activeTopToast = null;
    });
  }
}

void showSkyoreUndoToast(
  BuildContext context,
  String message, {
  Future<void> Function()? onUndo,
  double bottomOffset = 86,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _activeUndoToast?.remove();
  _activeUndoToast = null;

  late OverlayEntry entry;
  Timer? timer;

  void dismiss() {
    timer?.cancel();
    if (entry.mounted) entry.remove();
    if (_activeUndoToast == entry) _activeUndoToast = null;
  }

  entry = OverlayEntry(
    builder: (ctx) => Positioned(
      bottom: MediaQuery.of(ctx).padding.bottom + bottomOffset,
      left: 20,
      right: 20,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 370),
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: SkyoreSpacing.md,
                vertical: SkyoreSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: SkyoreColors.primary,
                borderRadius: BorderRadius.circular(SkyoreRadii.card),
                boxShadow: [
                  BoxShadow(
                    color: SkyoreColors.primary.withOpacity(0.28),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: Color(0xFF3DD68C),
                  ),
                  const SizedBox(width: SkyoreSpacing.xs),
                  Expanded(
                    child: Text(
                      message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(ctx)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ),
                  if (onUndo != null)
                    TextButton(
                      onPressed: () async {
                        dismiss();
                        await onUndo();
                      },
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 36),
                        foregroundColor: const Color(0xFFA9C6E3),
                      ),
                      child: const Text('Undo'),
                    ),
                  IconButton(
                    onPressed: dismiss,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: Colors.white70,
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

  _activeUndoToast = entry;
  overlay.insert(entry);
  timer = Timer(const Duration(seconds: 5), dismiss);
}

Future<T?> openSkyoreSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext sheetCtx) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: SkyoreColors.primary.withOpacity(0.40),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          maxWidth: 448,
        ),
        child: StormyGlassSheet(
          child: SafeArea(
            top: false,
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
                      child: Text(
                        title,
                        style: Theme.of(ctx).textTheme.headlineMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        backgroundColor: SkyoreColors.surfaceContainerHigh,
                        side: BorderSide(
                          color: SkyoreColors.slate.withOpacity(0.20),
                        ),
                      ),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: SkyoreSpacing.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: builder(ctx),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<T?> openSkyoreDialogCard<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext dialogCtx) builder,
}) {
  return showDialog<T>(
    context: context,
    barrierColor: SkyoreColors.primary.withOpacity(0.40),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: SkyoreSpacing.md),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 448,
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: StormyGlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(ctx).textTheme.headlineMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        backgroundColor: SkyoreColors.surfaceContainerHigh,
                        side: BorderSide(
                          color: SkyoreColors.slate.withOpacity(0.20),
                        ),
                      ),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: SkyoreSpacing.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: builder(ctx),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class SkyoreBrandRow extends StatelessWidget {
  const SkyoreBrandRow({
    super.key,
    required this.text,
    this.light = false,
    this.iconSize = 14,
    this.style,
  });

  final String text;
  final bool light;
  final double iconSize;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          light ? 'assets/skyore-mark.png' : 'assets/skyore-mark-dark.png',
          width: iconSize,
          height: iconSize,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style ??
                Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: light
                          ? Colors.white.withOpacity(0.95)
                          : SkyoreColors.onSurfaceMuted,
                      letterSpacing: 0.5,
                    ),
          ),
        ),
      ],
    );
  }
}

class SkyoreBackButton extends StatelessWidget {
  const SkyoreBackButton({
    super.key,
    required this.onPressed,
    this.light = false,
    this.icon = Icons.arrow_back,
  });

  final VoidCallback onPressed;
  final bool light;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: light
            ? Colors.white.withOpacity(0.15)
            : SkyoreColors.surfaceContainer,
        side: BorderSide(
          color: light
              ? Colors.white.withOpacity(0.30)
              : SkyoreColors.slate.withOpacity(0.25),
        ),
        foregroundColor: light ? Colors.white : SkyoreColors.onSurface,
      ),
      icon: Icon(icon, size: 20),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone,
  });

  final String label;
  final String? tone;

  static (Color bg, Color fg, bool strike) colorsFor(String status) {
    switch (status) {
      case 'Paid':
      case 'Active':
      case 'Approved':
        return (
          SkyoreColors.statusPaid.withOpacity(0.15),
          SkyoreColors.statusPaid,
          false,
        );
      case 'Partial':
      case 'Code pending':
      case 'Pending':
      case 'Review pending':
      case 'Needs approval':
        return (
          SkyoreColors.statusPartial.withOpacity(0.15),
          SkyoreColors.statusPartial,
          false,
        );
      case 'Overdue':
      case 'Rejected':
      case 'Expired':
      case 'Needs resubmission':
        return (
          SkyoreColors.statusOverdue.withOpacity(0.15),
          SkyoreColors.statusOverdue,
          false,
        );
      case 'Voided':
        return (
          SkyoreColors.statusPending.withOpacity(0.15),
          SkyoreColors.statusPending,
          true,
        );
      case 'Homework':
        return (
          SkyoreColors.tabActivePill,
          SkyoreColors.tabActivePillText,
          false,
        );
      case 'Notice':
        return (
          SkyoreColors.statusPartial.withOpacity(0.15),
          SkyoreColors.statusPartial,
          false,
        );
      case 'Material':
        return (
          SkyoreColors.statusPaid.withOpacity(0.15),
          SkyoreColors.statusPaid,
          false,
        );
      case 'Feedback':
        return (
          SkyoreColors.primary.withOpacity(0.10),
          SkyoreColors.primary,
          false,
        );
      default:
        return (
          SkyoreColors.slate.withOpacity(0.15),
          SkyoreColors.onSurfaceMuted,
          false,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, strike) = colorsFor(tone ?? label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              decoration: strike ? TextDecoration.lineThrough : null,
            ),
      ),
    );
  }
}

class FeeStatusBadge extends StatelessWidget {
  const FeeStatusBadge({super.key, required this.status});
  final FeeStatus status;

  @override
  Widget build(BuildContext context) => StatusBadge(label: status.label);
}

class CountPill extends StatelessWidget {
  const CountPill({super.key, required this.label, this.color});
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? SkyoreColors.tabActivePillText;
    final bg = color != null
        ? color!.withOpacity(0.14)
        : SkyoreColors.tabActivePill;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
      ),
    );
  }
}

class ActionPill extends StatelessWidget {
  const ActionPill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final bg = danger
        ? SkyoreColors.statusOverdue.withOpacity(0.10)
        : SkyoreColors.surfaceContainerHigh;
    final fg = danger ? SkyoreColors.statusOverdue : SkyoreColors.onSurface;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ScheduleMetaRow extends StatelessWidget {
  const ScheduleMetaRow({super.key, required this.schedule});
  final String schedule;

  @override
  Widget build(BuildContext context) {
    final raw = schedule.trim();
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: SkyoreColors.onSurfaceMuted,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    if (raw.isEmpty) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today_outlined,
              size: 15, color: SkyoreColors.onSurfaceMuted),
          const SizedBox(width: 4),
          Text('Schedule not set', style: style),
        ],
      );
    }
    final parts = raw.split(RegExp(r'\s*[·•]\s*'));
    if (parts.length >= 2) {
      final days = parts[0].trim();
      final time = parts.sublist(1).join(' · ').trim();
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 15, color: SkyoreColors.onSurfaceMuted),
              const SizedBox(width: 4),
              Text(days, style: style),
            ],
          ),
          Container(
            width: 1,
            height: 14,
            color: SkyoreColors.slate.withOpacity(0.25),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.access_time_outlined,
                  size: 15, color: SkyoreColors.onSurfaceMuted),
              const SizedBox(width: 4),
              Text(time, style: style),
            ],
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.calendar_today_outlined,
            size: 15, color: SkyoreColors.onSurfaceMuted),
        const SizedBox(width: 4),
        Flexible(child: Text(raw, style: style)),
      ],
    );
  }
}

class StormyTabItem {
  const StormyTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class StormyTabBar extends StatelessWidget {
  const StormyTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<StormyTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SkyoreColors.surfaceContainer,
        border: Border(
          top: BorderSide(color: SkyoreColors.slate.withOpacity(0.20)),
        ),
        boxShadow: [
          BoxShadow(
            color: SkyoreColors.primary.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8, left: 4, right: 4),
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final active = i == currentIndex;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? SkyoreColors.tabActivePill
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Icon(
                            active ? item.activeIcon : item.icon,
                            size: 22,
                            color: active
                                ? SkyoreColors.onSurface
                                : SkyoreColors.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                fontSize: 11,
                                height: 14 / 11,
                                fontWeight:
                                    active ? FontWeight.w600 : FontWeight.w500,
                                color: active
                                    ? SkyoreColors.onSurface
                                    : SkyoreColors.onSurfaceMuted,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class AdminTabBar extends StatelessWidget {
  const AdminTabBar({super.key, required this.currentIndex});
  final int currentIndex;

  static const _routes = [
    SkyoreRoutes.adminHome,
    SkyoreRoutes.adminFees,
    SkyoreRoutes.adminBatches,
    SkyoreRoutes.adminTeachers,
    SkyoreRoutes.adminStudents,
    SkyoreRoutes.adminParents,
  ];

  @override
  Widget build(BuildContext context) {
    return StormyTabBar(
      currentIndex: currentIndex,
      onTap: (idx) {
        if (idx != currentIndex) context.go(_routes[idx]);
      },
      items: const [
        StormyTabItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home,
          label: 'Home',
        ),
        StormyTabItem(
          icon: Icons.receipt_long_outlined,
          activeIcon: Icons.receipt_long,
          label: 'Fees',
        ),
        StormyTabItem(
          icon: Icons.layers_outlined,
          activeIcon: Icons.layers,
          label: 'Batches',
        ),
        StormyTabItem(
          icon: Icons.co_present_outlined,
          activeIcon: Icons.co_present,
          label: 'Teachers',
        ),
        StormyTabItem(
          icon: Icons.school_outlined,
          activeIcon: Icons.school,
          label: 'Students',
        ),
        StormyTabItem(
          icon: Icons.family_restroom_outlined,
          activeIcon: Icons.family_restroom,
          label: 'Parents',
        ),
      ],
    );
  }
}

class TeacherTabBar extends StatelessWidget {
  const TeacherTabBar({super.key, required this.currentIndex});
  final int currentIndex;

  static const _routes = [
    SkyoreRoutes.teacherHome,
    SkyoreRoutes.teacherNotices,
    SkyoreRoutes.teacherAccount,
  ];

  @override
  Widget build(BuildContext context) {
    return StormyTabBar(
      currentIndex: currentIndex,
      onTap: (idx) {
        if (idx != currentIndex) context.go(_routes[idx]);
      },
      items: const [
        StormyTabItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home,
          label: 'Home',
        ),
        StormyTabItem(
          icon: Icons.campaign_outlined,
          activeIcon: Icons.campaign,
          label: 'Notices',
        ),
        StormyTabItem(
          icon: Icons.person_outline,
          activeIcon: Icons.person,
          label: 'Account',
        ),
      ],
    );
  }
}

class ParentTabBar extends StatelessWidget {
  const ParentTabBar({super.key, required this.currentIndex});
  final int currentIndex;

  static const _routes = [
    SkyoreRoutes.parentHome,
    SkyoreRoutes.parentFees,
    SkyoreRoutes.parentFeedback,
    SkyoreRoutes.parentAccount,
  ];

  @override
  Widget build(BuildContext context) {
    return StormyTabBar(
      currentIndex: currentIndex,
      onTap: (idx) {
        if (idx != currentIndex) context.go(_routes[idx]);
      },
      items: const [
        StormyTabItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home,
          label: 'Home',
        ),
        StormyTabItem(
          icon: Icons.receipt_long_outlined,
          activeIcon: Icons.receipt_long,
          label: 'Fees',
        ),
        StormyTabItem(
          icon: Icons.rate_review_outlined,
          activeIcon: Icons.rate_review,
          label: 'Feedback',
        ),
        StormyTabItem(
          icon: Icons.person_outline,
          activeIcon: Icons.person,
          label: 'Account',
        ),
      ],
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.pillIcon = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool pillIcon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ScheduleCard(
      padding: const EdgeInsets.all(SkyoreSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: pillIcon
                  ? SkyoreColors.tabActivePill
                  : SkyoreColors.surfaceContainerHigh,
            ),
            child: Icon(
              icon,
              size: 24,
              color: pillIcon
                  ? SkyoreColors.tabActivePillText
                  : SkyoreColors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: SkyoreSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: SkyoreSpacing.xs),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: SkyoreColors.onSurfaceMuted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: SkyoreSpacing.md),
            ElevatedButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class SearchFilterBar extends StatelessWidget {
  const SearchFilterBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.filterLabel,
    this.onFilterTap,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final String? filterLabel;
  final VoidCallback? onFilterTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        TextField(
          controller: controller,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: const Icon(
              Icons.search,
              size: 20,
              color: SkyoreColors.onSurfaceMuted,
            ),
            contentPadding: EdgeInsets.only(
              left: 48,
              right: onFilterTap != null ? 98 : 16,
              top: 13,
              bottom: 13,
            ),
          ),
        ),
        if (onFilterTap != null)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              elevation: 0.5,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onFilterTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: SkyoreColors.slate.withOpacity(0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.tune,
                          size: 16, color: SkyoreColors.onSurface),
                      const SizedBox(width: 4),
                      Text(
                        filterLabel ?? 'Filter',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Renders a base64 `data:image/...;base64,...` string safely.
Widget buildDataUrlImage(
  String dataUrl, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  BorderRadius? borderRadius,
}) {
  try {
    final comma = dataUrl.indexOf(',');
    final b64 = comma >= 0 ? dataUrl.substring(comma + 1) : dataUrl;
    final bytes = base64Decode(b64);
    Widget img = Image.memory(
      bytes,
      width: width,
      height: height,
      fit: fit,
      gaplessPlayback: true,
    );
    if (borderRadius != null) {
      img = ClipRRect(borderRadius: borderRadius, child: img);
    }
    return img;
  } catch (_) {
    return SizedBox(
      width: width,
      height: height,
      child: const Icon(Icons.broken_image_outlined),
    );
  }
}

/// CustomPainter matching `defaultQrSvg()` from `js/modals.js`.
class DefaultQrView extends StatelessWidget {
  const DefaultQrView({super.key, this.size = 176});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: CustomPaint(
        size: Size(size, size),
        painter: _DefaultQrPainter(),
      ),
    );
  }
}

class _DefaultQrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120.0;
    final paint = Paint()..color = const Color(0xFF0B132B);

    void drawFinder(double x, double y) {
      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Rect.fromLTWH(x * s, y * s, 30 * s, 30 * s))
        ..addRect(Rect.fromLTWH((x + 6) * s, (y + 6) * s, 18 * s, 18 * s));
      canvas.drawPath(path, paint);
      canvas.drawRect(
        Rect.fromLTWH((x + 11) * s, (y + 11) * s, 8 * s, 8 * s),
        paint,
      );
    }

    drawFinder(12, 12);
    drawFinder(78, 12);
    drawFinder(12, 78);

    const rects = [
      [48, 14, 6, 6],
      [60, 14, 6, 6],
      [54, 20, 12, 6],
      [48, 30, 12, 6],
      [66, 26, 6, 12],
      [14, 48, 12, 6],
      [32, 48, 6, 12],
      [14, 60, 12, 12],
      [44, 48, 18, 6],
      [48, 54, 6, 18],
      [60, 60, 12, 6],
      [78, 48, 12, 6],
      [96, 48, 12, 12],
      [78, 60, 18, 12],
      [48, 78, 12, 6],
      [66, 78, 12, 12],
      [48, 90, 6, 18],
      [60, 96, 18, 12],
      [84, 84, 12, 6],
      [96, 96, 12, 12],
    ];
    for (final r in rects) {
      canvas.drawRect(
        Rect.fromLTWH(r[0] * s, r[1] * s, r[2] * s, r[3] * s),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
