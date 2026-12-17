import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/palette.dart' show AppColorAccess;

/// Warm Lumen desktop backdrop: butter → peach → orange gradient with soft
/// glowing orbs, thin decorative rings and a deep espresso wave at the bottom.
///
/// Pass [dark] to force the dark palette (used by the fullscreen focus view
/// whose local theme toggle is independent of the app theme).
class LumenBackdrop extends StatelessWidget {
  final Widget child;
  final bool? dark;
  final bool neutralDark;

  const LumenBackdrop({
    super.key,
    required this.child,
    this.dark,
    this.neutralDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = dark ?? Theme.of(context).brightness == Brightness.dark;
    final palette = !isDark
        ? _BackdropPalette.light
        : neutralDark
        ? _BackdropPalette.neutralDark
        : _BackdropPalette.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: palette.gradient,
              stops: const [0.0, 0.35, 0.72, 1.0],
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(painter: _BackdropPainter(palette)),
        ),
        child,
      ],
    );
  }
}

class _BackdropPalette {
  final bool isDark;
  final List<Color> gradient;
  final Color sunInner;
  final Color sunMid;
  final Color glowInner;
  final Color glowMid;
  final Color wave;
  final Color ring;
  final Color ringAccent;

  const _BackdropPalette({
    required this.isDark,
    required this.gradient,
    required this.sunInner,
    required this.sunMid,
    required this.glowInner,
    required this.glowMid,
    required this.wave,
    required this.ring,
    required this.ringAccent,
  });

  static const light = _BackdropPalette(
    isDark: false,
    gradient: [
      AppColors.backdropTop,
      AppColors.backdropMid,
      AppColors.backdropPeach,
      AppColors.backdropOrange,
    ],
    sunInner: Color(0xFFF6A76E),
    sunMid: Color(0xFFF8BE8A),
    glowInner: Color(0xFFFFF1D9),
    glowMid: Color(0xFFFFE3BE),
    wave: AppColors.espresso,
    ring: AppColors.paper,
    ringAccent: AppColors.brand,
  );

  static const dark = _BackdropPalette(
    isDark: true,
    gradient: [
      Color(0xFF19120F),
      Color(0xFF231712),
      Color(0xFF2C1B13),
      Color(0xFF19110E),
    ],
    sunInner: Color(0xFFC96732),
    sunMid: Color(0xFF8A4524),
    glowInner: Color(0xFF5A3320),
    glowMid: Color(0xFF3A2117),
    wave: Color(0xFF080605),
    ring: Color(0xFFFBF2E9),
    ringAccent: AppColors.brand,
  );

  static const neutralDark = _BackdropPalette(
    isDark: true,
    gradient: [
      Color(0xFF09090B),
      Color(0xFF0E0E10),
      Color(0xFF131315),
      Color(0xFF09090B),
    ],
    sunInner: Color(0xFF2A2A2F),
    sunMid: Color(0xFF1F1F23),
    glowInner: Color(0xFF232327),
    glowMid: Color(0xFF18181B),
    wave: Color(0xFF000000),
    ring: Color(0xFFFAFAFA),
    ringAccent: Color(0xFFA1A1AA),
  );
}

class _BackdropPainter extends CustomPainter {
  final _BackdropPalette palette;

  const _BackdropPainter(this.palette);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final isDark = palette.isDark;

    // Large warm sun glow upper-right.
    canvas.drawCircle(
      Offset(w * 0.95, h * 0.08),
      w * 0.62,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.sunInner.withValues(alpha: isDark ? 0.42 : 0.78),
            palette.sunMid.withValues(alpha: isDark ? 0.22 : 0.38),
            palette.sunMid.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(w * 0.95, h * 0.08), radius: w * 0.62),
        ),
    );

    // Soft cream glow lower-left (deep amber glow in dark mode).
    canvas.drawCircle(
      Offset(w * 0.05, h * 0.86),
      w * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.glowInner.withValues(alpha: isDark ? 0.38 : 0.9),
            palette.glowMid.withValues(alpha: isDark ? 0.16 : 0.25),
            palette.glowMid.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(w * 0.05, h * 0.86), radius: w * 0.55),
        ),
    );

    // Deep espresso wave along the bottom edge.
    final wave = Path()
      ..moveTo(0, h * 0.94)
      ..quadraticBezierTo(w * 0.25, h * 0.87, w * 0.52, h * 0.92)
      ..quadraticBezierTo(w * 0.78, h * 0.97, w, h * 0.9)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = palette.wave.withValues(alpha: isDark ? 0.78 : 0.94),
    );

    // Thin translucent rings echoing the design's orbit arcs.
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = palette.ring.withValues(alpha: isDark ? 0.08 : 0.28);
    canvas.drawCircle(Offset(w * 0.04, h * 0.12), w * 0.62, ringPaint);
    canvas.drawCircle(Offset(w * 0.04, h * 0.12), w * 0.78, ringPaint);
    canvas.drawCircle(
      Offset(w * 0.96, h * 0.78),
      w * 0.35,
      ringPaint..color = palette.ringAccent.withValues(alpha: isDark ? 0.22 : 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) =>
      oldDelegate.palette != palette;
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
