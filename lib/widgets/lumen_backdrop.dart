import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/palette.dart' show AppColorAccess;

/// Solid single-color app backdrop.
///
/// [dark] can force the dark color independently of the app theme (used by
/// the fullscreen focus view's local theme toggle).
class LumenBackdrop extends StatelessWidget {
  final Widget child;
  final bool? dark;

  const LumenBackdrop({super.key, required this.child, this.dark});

  static const Color lightBackground = Color(0xFFF3E6D6);
  static const Color darkBackground = Color(0xFF0B0908);

  @override
  Widget build(BuildContext context) {
    final isDark = dark ?? Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: isDark ? darkBackground : lightBackground,
      child: child,
    );
  }
}

/// Main large rounded panel used by the Lumen layout.
class LumenPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  const LumenPanel({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.fromLTRB(12, 8, 12, 12),
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? c.background : AppColors.cream,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark
              ? c.surfaceBorder
              : AppColors.white.withValues(alpha: 0.72),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: c.shadow.withValues(alpha: isDark ? 0.38 : 0.18),
            blurRadius: 44,
            offset: const Offset(0, 20),
          ),
          BoxShadow(
            color: c.shadow.withValues(alpha: isDark ? 0.22 : 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
