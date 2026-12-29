import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SkyoreColors {
  static const primary = Color(0xFF1E2733);
  static const onPrimary = Color(0xFFFFFFFF);
  static const slate = Color(0xFF6C7A89);
  static const link = Color(0xFF4B5A6A);

  static const surface = Color(0xFFF6F8FA);
  static const onSurface = Color(0xFF1E2733);
  static const onSurfaceMuted = Color(0xFF5B6876);
  static const surfaceContainer = Color(0xFFFFFFFF);
  static const surfaceContainerHigh = Color(0xFFEDF1F5);
  static const tabActivePill = Color(0xFFD3E1F2);
  static const tabActivePillText = Color(0xFF3A4856);

  static const statusPaid = Color(0xFF15803D);
  static const statusPartial = Color(0xFFB45309);
  static const statusOverdue = Color(0xFFDC2626);
  static const statusPending = Color(0xFF5B6876);
}

class SkyoreSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const screen = 20.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

class SkyoreRadii {
  static const sm = 8.0;
  static const md = 12.0;
  static const button = 16.0;
  static const card = 20.0;
  static const glass = 24.0;
}

class SkyoreGradients {
  static const stormyFullBg = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.30, 0.66, 1.0],
    colors: [
      Color(0xFF6C7A89),
      Color(0xFF8A96A3),
      Color(0xFFCFD6DD),
      Color(0xFFFFFFFF),
    ],
  );

  static const stormyHalfBg = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.16, 0.28, 0.40],
    colors: [
      Color(0x476C7A89),
      Color(0x1F6C7A89),
      Color(0x0A6C7A89),
      Color(0xFFF6F8FA),
    ],
  );
}

/// Frosted glass card matching `.stormy-glass-card` from stormy.css.
class StormyGlassCard extends StatelessWidget {
  const StormyGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(SkyoreSpacing.lg),
    this.radius = SkyoreRadii.glass,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.76),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: Colors.white.withOpacity(0.85),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Frosted glass bottom sheet matching `.stormy-glass-sheet` from stormy.css.
class StormyGlassSheet extends StatelessWidget {
  const StormyGlassSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
      SkyoreSpacing.screen,
      SkyoreSpacing.sm,
      SkyoreSpacing.screen,
      SkyoreSpacing.lg,
    ),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(SkyoreRadii.glass),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.92),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(SkyoreRadii.glass),
            ),
            border: Border(
              top: BorderSide(color: SkyoreColors.slate.withOpacity(0.30)),
              left: BorderSide(color: SkyoreColors.slate.withOpacity(0.30)),
              right: BorderSide(color: SkyoreColors.slate.withOpacity(0.30)),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Full-bleed background matching `.stormy-full-bg`.
class StormyFullBackground extends StatelessWidget {
  const StormyFullBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(gradient: SkyoreGradients.stormyFullBg),
        ),
        Positioned(
          top: -100,
          left: -80,
          right: -80,
          height: 340,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 1.1,
                  stops: const [0.0, 0.55, 1.0],
                  colors: [
                    SkyoreColors.slate.withOpacity(0.70),
                    SkyoreColors.slate.withOpacity(0.25),
                    SkyoreColors.slate.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -110,
          left: -80,
          right: -80,
          height: 360,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.bottomCenter,
                  radius: 1.1,
                  stops: const [0.0, 0.55, 1.0],
                  colors: [
                    Colors.white.withOpacity(0.96),
                    Colors.white.withOpacity(0.50),
                    Colors.white.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Light-surface background matching `.stormy-half-bg` from stormy.css.
class StormyHalfBackground extends StatelessWidget {
  const StormyHalfBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(gradient: SkyoreGradients.stormyHalfBg),
      child: child,
    );
  }
}

/// Card matching `.schedule-card` from stormy.css.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
    this.borderColor,
    this.backgroundColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white.withOpacity(0.90),
        borderRadius: BorderRadius.circular(SkyoreRadii.card),
        border: Border.all(
          color: borderColor ?? SkyoreColors.slate.withOpacity(0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: SkyoreColors.primary.withOpacity(0.04),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: SkyoreColors.primary.withOpacity(0.06),
            blurRadius: 24,
            spreadRadius: -4,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(SkyoreRadii.card),
        onTap: onTap,
        child: box,
      ),
    );
  }
}

ThemeData buildSkyoreTheme() {
  final baseText = GoogleFonts.interTextTheme();

  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: SkyoreColors.surface,
    colorScheme: const ColorScheme.light(
      primary: SkyoreColors.primary,
      onPrimary: SkyoreColors.onPrimary,
      surface: SkyoreColors.surface,
      onSurface: SkyoreColors.onSurface,
      error: SkyoreColors.statusOverdue,
      onError: Colors.white,
    ),
    textTheme: baseText.copyWith(
      displayLarge: baseText.displayLarge?.copyWith(
        fontSize: 40,
        height: 48 / 40,
        letterSpacing: -0.75,
        fontWeight: FontWeight.w700,
        color: SkyoreColors.onSurface,
      ),
      displayMedium: baseText.displayMedium?.copyWith(
        fontSize: 32,
        height: 38 / 32,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w700,
        color: SkyoreColors.onSurface,
      ),
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontSize: 28,
        height: 34 / 28,
        letterSpacing: -0.4,
        fontWeight: FontWeight.w600,
        color: SkyoreColors.onSurface,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontSize: 22,
        height: 28 / 22,
        letterSpacing: -0.25,
        fontWeight: FontWeight.w600,
        color: SkyoreColors.onSurface,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 17,
        height: 24 / 17,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: SkyoreColors.onSurface,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        fontSize: 15,
        height: 22 / 15,
        letterSpacing: 0,
        fontWeight: FontWeight.w400,
        color: SkyoreColors.onSurface,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 13,
        height: 18 / 13,
        letterSpacing: 0,
        fontWeight: FontWeight.w400,
        color: SkyoreColors.onSurface,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontSize: 15,
        height: 20 / 15,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
        color: SkyoreColors.onSurface,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w600,
        color: SkyoreColors.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      color: SkyoreColors.surfaceContainer,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SkyoreRadii.card),
        side: const BorderSide(color: Color(0x2E6C7A89)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: SkyoreColors.surfaceContainerHigh,
      selectedColor: SkyoreColors.primary,
      secondarySelectedColor: SkyoreColors.primary,
      checkmarkColor: Colors.white,
      side: BorderSide(color: SkyoreColors.slate.withOpacity(0.25)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SkyoreRadii.md),
      ),
      labelStyle: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: SkyoreColors.onSurface,
      ),
      secondaryLabelStyle: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: SkyoreColors.primary,
        foregroundColor: SkyoreColors.onPrimary,
        minimumSize: const Size(double.infinity, 48),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SkyoreRadii.button),
        ),
        textStyle: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: SkyoreColors.surfaceContainerHigh,
        foregroundColor: SkyoreColors.onSurface,
        minimumSize: const Size(0, 48),
        side: BorderSide(color: SkyoreColors.slate.withOpacity(0.20)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SkyoreRadii.button),
        ),
        textStyle: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SkyoreColors.surfaceContainerHigh,
      errorMaxLines: 2,
      hintStyle: const TextStyle(color: SkyoreColors.onSurfaceMuted),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: SkyoreSpacing.md,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SkyoreRadii.button),
        borderSide: BorderSide(color: SkyoreColors.slate.withOpacity(0.20)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SkyoreRadii.button),
        borderSide: BorderSide(color: SkyoreColors.slate.withOpacity(0.20)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SkyoreRadii.button),
        borderSide: const BorderSide(color: SkyoreColors.link, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SkyoreRadii.button),
        borderSide: const BorderSide(color: SkyoreColors.statusOverdue),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SkyoreRadii.button),
        borderSide:
            const BorderSide(color: SkyoreColors.statusOverdue, width: 1.5),
      ),
    ),
  );
}
