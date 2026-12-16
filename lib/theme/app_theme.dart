import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// shadcn/ui-style black ("zinc") theme built on Inter and flat hairline
/// borders. No gradients, no colored accents, no elevation.
class AppTheme {
  AppTheme._();

  static const _radiusSm = 4.0;
  static const _radiusMd = 6.0;
  static const _radiusLg = 8.0;
  static const _radiusXl = 12.0;

  static ThemeData light() => _build(AppColors.light, Brightness.light);

  static ThemeData dark() => _build(AppColors.light, Brightness.light);

  static ThemeData _build(ColorTokens c, Brightness brightness) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.primaryAction,
      onPrimary: c.primaryActionOn,
      primaryContainer: c.surfaceSubtle,
      onPrimaryContainer: c.textPrimary,
      secondary: c.surfaceSubtle,
      onSecondary: c.textPrimary,
      secondaryContainer: c.surfaceSubtle,
      onSecondaryContainer: c.textPrimary,
      tertiary: c.surfaceSubtle,
      onTertiary: c.textPrimary,
      tertiaryContainer: c.surfaceSubtle,
      onTertiaryContainer: c.textPrimary,
      error: c.destructive,
      onError: c.destructiveOn,
      errorContainer: const Color(0xFFFEF2F2),
      onErrorContainer: c.destructive,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      outline: c.surfaceBorder,
      outlineVariant: c.divider,
      shadow: Colors.black,
      scrim: Colors.black,
      surfaceContainerLowest: c.background,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceSubtle,
      surfaceContainerHighest: c.surfaceSubtle,
      surfaceTint: Colors.transparent,
      inverseSurface: c.textPrimary,
      onInverseSurface: c.background,
      inversePrimary: c.surfaceSubtle,
    );

    final baseText = GoogleFonts.interTextTheme(
      ThemeData(brightness: brightness).textTheme,
    ).apply(
      bodyColor: c.textPrimary,
      displayColor: c.textPrimary,
    );

    final textTheme = baseText.copyWith(
      displayLarge: baseText.displayLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.04,
      ),
      displayMedium: baseText.displayMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.03,
      ),
      displaySmall: baseText.displaySmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.02,
      ),
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.02,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.015,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.01,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.01,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: baseText.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: c.textSecondary,
        height: 1.4,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: c.textSecondary,
      ),
    );

    const buttonTextStyle = TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      height: 1.2,
    );

    WidgetStateProperty<Color?> stateColor({
      required Color enabled,
      required Color disabled,
      Color? pressed,
      Color? hovered,
    }) =>
        WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return disabled;
          if (states.contains(WidgetState.pressed)) return pressed ?? enabled;
          if (states.contains(WidgetState.hovered)) return hovered ?? enabled;
          return enabled;
        });

    final filledButtonStyle = ButtonStyle(
      backgroundColor: stateColor(
        enabled: c.primaryAction,
        disabled: c.surfaceSubtle,
      ),
      foregroundColor: stateColor(
        enabled: c.primaryActionOn,
        disabled: c.textMuted,
      ),
      overlayColor: stateColor(
        enabled: Colors.transparent,
        disabled: Colors.transparent,
        pressed: const Color(0x2EFFFFFF),
        hovered: const Color(0x17FFFFFF),
      ),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      iconSize: const WidgetStatePropertyAll(16),
      iconColor: stateColor(
        enabled: c.primaryActionOn,
        disabled: c.textMuted,
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(_radiusMd)),
        ),
      ),
      textStyle: const WidgetStatePropertyAll(buttonTextStyle),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      animationDuration: const Duration(milliseconds: 120),
    );

    final outlinedButtonStyle = ButtonStyle(
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: stateColor(
        enabled: c.textPrimary,
        disabled: c.textMuted,
      ),
      overlayColor: stateColor(
        enabled: Colors.transparent,
        disabled: Colors.transparent,
        pressed: const Color(0x1F000000),
        hovered: const Color(0x0D000000),
      ),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      iconSize: const WidgetStatePropertyAll(16),
      iconColor: stateColor(
        enabled: c.textPrimary,
        disabled: c.textMuted,
      ),
      side: WidgetStateProperty.resolveWith((states) {
        return BorderSide(
          color: states.contains(WidgetState.disabled)
              ? c.surfaceBorder.withValues(alpha: 0.5)
              : c.surfaceBorder,
          width: 1,
        );
      }),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(_radiusMd)),
        ),
      ),
      textStyle: const WidgetStatePropertyAll(buttonTextStyle),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      animationDuration: const Duration(milliseconds: 120),
    );

    final textButtonStyle = ButtonStyle(
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: stateColor(
        enabled: c.textPrimary,
        disabled: c.textMuted,
      ),
      overlayColor: stateColor(
        enabled: Colors.transparent,
        disabled: Colors.transparent,
        pressed: const Color(0x1F000000),
        hovered: const Color(0x0D000000),
      ),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      iconSize: const WidgetStatePropertyAll(16),
      iconColor: stateColor(
        enabled: c.textPrimary,
        disabled: c.textMuted,
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(_radiusMd)),
        ),
      ),
      textStyle: const WidgetStatePropertyAll(buttonTextStyle),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      animationDuration: const Duration(milliseconds: 120),
    );

    final iconButtonStyle = ButtonStyle(
      foregroundColor: stateColor(
        enabled: c.textSecondary,
        disabled: c.textMuted.withValues(alpha: 0.5),
        hovered: c.textPrimary,
      ),
      overlayColor: stateColor(
        enabled: Colors.transparent,
        disabled: Colors.transparent,
        pressed: const Color(0x1F000000),
        hovered: const Color(0x0D000000),
      ),
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      iconSize: const WidgetStatePropertyAll(18),
      minimumSize: const WidgetStatePropertyAll(Size(36, 36)),
      padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(_radiusMd)),
        ),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      cardColor: c.surface,
      dividerColor: c.divider,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: const Color(0x0A000000),
      fontFamily: GoogleFonts.inter().fontFamily,
      fontFamilyFallback: const ['Arial', 'sans-serif'],
      textTheme: textTheme,
      iconTheme: IconThemeData(color: c.textSecondary, size: 18),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 52,
        iconTheme: IconThemeData(color: c.textSecondary, size: 18),
        actionsIconTheme: IconThemeData(color: c.textSecondary, size: 18),
        titleTextStyle: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: c.textPrimary,
          letterSpacing: -0.01,
        ),
        shape: const Border(
          bottom: BorderSide(color: Color(0xFFE4E4E7), width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.divider,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusLg),
          side: BorderSide(color: c.surfaceBorder),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        disabledColor: c.surfaceSubtle,
        selectedColor: c.surfaceSubtle,
        labelStyle: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: c.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          side: BorderSide(color: c.chipBorder),
        ),
        side: BorderSide(color: c.chipBorder),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return c.toggleThumbOn;
          }
          return c.toggleThumbOff;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return c.toggleTrackOn;
          }
          return c.toggleTrackOff;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.textPrimary,
        inactiveTrackColor: c.surfaceBorder,
        disabledActiveTrackColor: c.textMuted,
        disabledInactiveTrackColor: c.surfaceBorder,
        thumbColor: c.surface,
        disabledThumbColor: c.surface,
        overlayColor: c.textPrimary.withValues(alpha: 0.08),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 8,
          elevation: 1,
          pressedElevation: 1,
          disabledThumbRadius: 8,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        showValueIndicator: ShowValueIndicator.never,
        trackShape: const RoundedRectSliderTrackShape(),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        rangeThumbShape: const RoundRangeSliderThumbShape(
          enabledThumbRadius: 8,
          elevation: 1,
          pressedElevation: 1,
          disabledThumbRadius: 8,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: filledButtonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(style: outlinedButtonStyle),
      textButtonTheme: TextButtonThemeData(style: textButtonStyle),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.surfaceSubtle,
          foregroundColor: c.textPrimary,
          elevation: 0,
          minimumSize: const Size(0, 36),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radiusMd),
          ),
          textStyle: buttonTextStyle,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: iconButtonStyle),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          side: BorderSide(color: c.surfaceBorder),
        ),
        textStyle: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: c.textPrimary,
        ),
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: c.textPrimary,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.surface,
        modalBarrierColor: Colors.black.withValues(alpha: 0.7),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(_radiusXl),
          ),
          side: BorderSide(color: c.surfaceBorder),
        ),
        showDragHandle: true,
        dragHandleColor: c.sheetDragHandle,
        dragHandleSize: const Size(36, 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        barrierColor: Colors.black.withValues(alpha: 0.45),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusLg),
          side: BorderSide(color: c.surfaceBorder),
        ),
        titleTextStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: c.textPrimary,
          letterSpacing: -0.01,
        ),
        contentTextStyle: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: c.textSecondary,
          height: 1.45,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.background,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          borderSide: BorderSide(color: c.surfaceBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          borderSide: BorderSide(color: c.surfaceBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          borderSide: BorderSide(color: c.textPrimary, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          borderSide: BorderSide(color: c.destructive),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          borderSide: BorderSide(color: c.destructive, width: 1.2),
        ),
        labelStyle: GoogleFonts.inter(
          fontSize: 13,
          color: c.textSecondary,
        ),
        floatingLabelStyle: GoogleFonts.inter(
          fontSize: 12,
          color: c.textSecondary,
        ),
        hintStyle: GoogleFonts.inter(fontSize: 13, color: c.textMuted),
        errorStyle: GoogleFonts.inter(fontSize: 12, color: c.destructive),
        prefixIconColor: c.textMuted,
        suffixIconColor: c.textMuted,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
        minVerticalPadding: 8,
        shape: const RoundedRectangleBorder(),
        titleTextStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: c.textPrimary,
        ),
        subtitleTextStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: c.textSecondary,
        ),
        leadingAndTrailingTextStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: c.textSecondary,
        ),
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: const RoundedRectangleBorder(side: BorderSide.none),
        collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        iconColor: c.textSecondary,
        collapsedIconColor: c.textSecondary,
        textColor: c.textPrimary,
        collapsedTextColor: c.textPrimary,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.surfaceSubtle,
        contentTextStyle: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: c.textPrimary,
        ),
        actionTextColor: c.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          side: BorderSide(color: c.surfaceBorder),
        ),
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.surfaceSubtle,
          borderRadius: BorderRadius.circular(_radiusMd),
          border: Border.all(color: c.surfaceBorder),
        ),
        textStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: c.textPrimary,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.textPrimary,
        linearTrackColor: c.surfaceBorder,
        circularTrackColor: c.surfaceBorder,
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.textPrimary;
          return c.textMuted;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.textPrimary;
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(Color(0xFF09090B)),
        side: BorderSide(color: c.surfaceBorder, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusSm),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(c.surfaceBorder),
        radius: const Radius.circular(999),
        thickness: const WidgetStatePropertyAll(6),
      ),
    );
  }
}


