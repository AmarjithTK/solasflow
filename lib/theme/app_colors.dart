import 'package:flutter/material.dart';

/// shadcn/ui "zinc" black palette.
///
/// Both brightnesses resolve to the dark monochrome scheme so the app stays
/// black regardless of the saved theme toggle.
class AppColors {
  AppColors._();

  static const ColorTokens light = _black;
  static const ColorTokens dark = _black;

  static const ColorTokens _black = ColorTokens(
    background: Color(0xFF000000),
    surface: Color(0xFF09090B),
    surfaceBorder: Color(0xFF27272A),
    surfaceSubtle: Color(0xFF18181B),
    textPrimary: Color(0xFFFAFAFA),
    textSecondary: Color(0xFFA1A1AA),
    textMuted: Color(0xFF71717A),
    accent: Color(0xFFFAFAFA),
    accentLight: Color(0xFF27272A),
    accentBorder: Color(0xFF3F3F46),
    primaryAction: Color(0xFFFAFAFA),
    primaryActionOn: Color(0xFF09090B),
    destructive: Color(0xFFEF4444),
    destructiveOn: Color(0xFFFAFAFA),
    divider: Color(0xFF27272A),
    chipBorder: Color(0xFF27272A),
    navBackground: Color(0xFF000000),
    navActive: Color(0xFFFAFAFA),
    navInactive: Color(0xFF71717A),
    toggleTrackOff: Color(0xFF27272A),
    toggleThumbOff: Color(0xFFA1A1AA),
    toggleTrackOn: Color(0xFFFAFAFA),
    toggleThumbOn: Color(0xFF09090B),
    sheetDragHandle: Color(0xFF3F3F46),
  );
}

/// Color token container holding all color values for a theme mode.
class ColorTokens {
  const ColorTokens({
    required this.background,
    required this.surface,
    required this.surfaceBorder,
    required this.surfaceSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentLight,
    required this.accentBorder,
    required this.primaryAction,
    required this.primaryActionOn,
    required this.destructive,
    required this.destructiveOn,
    required this.divider,
    required this.chipBorder,
    required this.navBackground,
    required this.navActive,
    required this.navInactive,
    required this.toggleTrackOff,
    required this.toggleThumbOff,
    required this.toggleTrackOn,
    required this.toggleThumbOn,
    required this.sheetDragHandle,
  });

  final Color background;
  final Color surface;
  final Color surfaceBorder;
  final Color surfaceSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentLight;
  final Color accentBorder;
  final Color primaryAction;
  final Color primaryActionOn;
  final Color destructive;
  final Color destructiveOn;
  final Color divider;
  final Color chipBorder;
  final Color navBackground;
  final Color navActive;
  final Color navInactive;
  final Color toggleTrackOff;
  final Color toggleThumbOff;
  final Color toggleTrackOn;
  final Color toggleThumbOn;
  final Color sheetDragHandle;
}
