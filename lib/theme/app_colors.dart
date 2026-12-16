import 'package:flutter/material.dart';

/// shadcn/ui light ("zinc") palette.
///
/// White canvas, near-black foreground and black primary buttons. Both
/// brightnesses resolve to this sheet so the app always stays light.
class AppColors {
  AppColors._();

  static const ColorTokens light = _light;
  static const ColorTokens dark = _light;

  static const ColorTokens _light = ColorTokens(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceBorder: Color(0xFFE4E4E7),
    surfaceSubtle: Color(0xFFF4F4F5),
    textPrimary: Color(0xFF09090B),
    textSecondary: Color(0xFF71717A),
    textMuted: Color(0xFFA1A1AA),
    accent: Color(0xFF18181B),
    accentLight: Color(0xFFF4F4F5),
    accentBorder: Color(0xFFD4D4D8),
    primaryAction: Color(0xFF18181B),
    primaryActionOn: Color(0xFFFAFAFA),
    destructive: Color(0xFFEF4444),
    destructiveOn: Color(0xFFFAFAFA),
    divider: Color(0xFFE4E4E7),
    chipBorder: Color(0xFFE4E4E7),
    navBackground: Color(0xFFFFFFFF),
    navActive: Color(0xFF09090B),
    navInactive: Color(0xFF71717A),
    toggleTrackOff: Color(0xFFE4E4E7),
    toggleThumbOff: Color(0xFFFFFFFF),
    toggleTrackOn: Color(0xFF18181B),
    toggleThumbOn: Color(0xFFFFFFFF),
    sheetDragHandle: Color(0xFFA1A1AA),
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
