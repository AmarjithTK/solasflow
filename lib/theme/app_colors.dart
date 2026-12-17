import 'package:flutter/material.dart';

/// Solas Flow "Lumen" design system — warm cream surfaces, deep espresso ink,
/// and the brand orange (#E5622B) sampled from the app icon.
class AppColors {
  AppColors._();

  // Brand + surface constants used directly by the shared design widgets.
  static const Color brand = Color(0xFFE5622B);
  static const Color brandHover = Color(0xFFD85624);
  static const Color brandPressed = Color(0xFFC24B1B);
  static const Color brandSoft = Color(0xFFFCEADF);
  static const Color brandSoftBorder = Color(0xFFF1B99D);
  static const Color paper = Color(0xFFFFF9F4);
  static const Color white = Color(0xFFFFFFFF);
  static const Color cream = Color(0xFFFCF9F3);
  static const Color warmWhite = Color(0xFFFFFDF9);
  static const Color beige = Color(0xFFF5F0E6);
  static const Color beigeDeep = Color(0xFFEEE5D8);
  static const Color ink = Color(0xFF2E241E);
  static const Color inkSoft = Color(0xFF7F7166);
  static const Color inkMuted = Color(0xFFB3A69B);
  static const Color border = Color(0xFFECE4D8);
  static const Color backdropTop = Color(0xFFFFF3D8);
  static const Color backdropMid = Color(0xFFFAD7AE);
  static const Color backdropPeach = Color(0xFFF7B787);
  static const Color backdropOrange = Color(0xFFF1A06A);
  static const Color espresso = Color(0xFF2B1B13);
  static const Color destructive = Color(0xFFD24C3C);

  static const ColorTokens light = _light;
  static const ColorTokens dark = _dark;
  static const ColorTokens fullscreenDark = _fullscreenDark;

  static const ColorTokens _light = ColorTokens(
    background: cream,
    surface: warmWhite,
    surfaceBorder: border,
    surfaceSubtle: beige,
    surfaceStrong: beigeDeep,
    textPrimary: ink,
    textSecondary: inkSoft,
    textMuted: inkMuted,
    accent: brand,
    accentLight: brandSoft,
    accentBorder: brandSoftBorder,
    primaryAction: brand,
    primaryActionOn: paper,
    destructive: destructive,
    destructiveOn: paper,
    divider: Color(0xFFEDE5DA),
    chipBorder: Color(0xFFE6DDD1),
    navBackground: Color(0xFFF6F1E8),
    navActive: brand,
    navInactive: Color(0xFF8C7E72),
    toggleTrackOff: Color(0xFFE6DDD1),
    toggleThumbOff: warmWhite,
    toggleTrackOn: brand,
    toggleThumbOn: paper,
    sheetDragHandle: Color(0xFFCDBFB2),
    shadow: espresso,
  );

  static const ColorTokens _dark = ColorTokens(
    background: Color(0xFF14100E),
    surface: Color(0xFF211915),
    surfaceBorder: Color(0xFF3A2D26),
    surfaceSubtle: Color(0xFF2A201B),
    surfaceStrong: Color(0xFF352921),
    textPrimary: Color(0xFFFBF2E9),
    textSecondary: Color(0xFFC9B9AA),
    textMuted: Color(0xFF8F7E70),
    accent: Color(0xFFF27D47),
    accentLight: Color(0xFF3A2418),
    accentBorder: Color(0xFF6A3E26),
    primaryAction: brand,
    primaryActionOn: Color(0xFFFFF9F4),
    destructive: Color(0xFFF07566),
    destructiveOn: Color(0xFFFFF9F4),
    divider: Color(0xFF332720),
    chipBorder: Color(0xFF44352C),
    navBackground: Color(0xFF1C1512),
    navActive: Color(0xFFF27D47),
    navInactive: Color(0xFF9C8B7D),
    toggleTrackOff: Color(0xFF4A3C33),
    toggleThumbOff: Color(0xFFFBF2E9),
    toggleTrackOn: brand,
    toggleThumbOn: Color(0xFFFFF9F4),
    sheetDragHandle: Color(0xFF6F5A4C),
    shadow: Color(0xFF000000),
  );

  /// Clean monochrome near-black palette used by the fullscreen focus view:
  /// true-black background, neutral grey controls and no orange wash.
  static const ColorTokens _fullscreenDark = ColorTokens(
    background: Color(0xFF000000),
    surface: Color(0xFF0E0E10),
    surfaceBorder: Color(0xFF27272A),
    surfaceSubtle: Color(0xFF161618),
    surfaceStrong: Color(0xFF202023),
    textPrimary: Color(0xFFE6E6EA),
    textSecondary: Color(0xFFA1A1AA),
    textMuted: Color(0xFF71717A),
    accent: Color(0xFFE4E4E7),
    accentLight: Color(0xFF1C1C1F),
    accentBorder: Color(0xFF34343A),
    primaryAction: Color(0xFFF4F4F5),
    primaryActionOn: Color(0xFF09090B),
    destructive: Color(0xFFF07566),
    destructiveOn: Color(0xFF09090B),
    divider: Color(0xFF27272A),
    chipBorder: Color(0xFF323238),
    navBackground: Color(0xFF0B0B0D),
    navActive: Color(0xFFE4E4E7),
    navInactive: Color(0xFF71717A),
    toggleTrackOff: Color(0xFF3F3F46),
    toggleThumbOff: Color(0xFFE4E4E7),
    toggleTrackOn: Color(0xFFE4E4E7),
    toggleThumbOn: Color(0xFF09090B),
    sheetDragHandle: Color(0xFF52525B),
    shadow: Color(0xFF000000),
  );
}

/// Color token container holding all color values for a theme mode.
class ColorTokens {
  const ColorTokens({
    required this.background,
    required this.surface,
    required this.surfaceBorder,
    required this.surfaceSubtle,
    required this.surfaceStrong,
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
    required this.shadow,
  });

  final Color background;
  final Color surface;
  final Color surfaceBorder;
  final Color surfaceSubtle;
  final Color surfaceStrong;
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
  final Color shadow;
}
