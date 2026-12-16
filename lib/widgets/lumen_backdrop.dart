import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Warm Lumen desktop backdrop: butter → peach → orange gradient with soft
/// glowing orbs, thin decorative rings and a deep espresso wave at the bottom.
class LumenBackdrop extends StatelessWidget {
  final Widget child;

  const LumenBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.backdropTop,
                AppColors.backdropMid,
                AppColors.backdropPeach,
                AppColors.backdropOrange,
              ],
              stops: [0.0, 0.35, 0.72, 1.0],
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _BackdropPainter())),
        child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Large warm sun glow upper-right.
    canvas.drawCircle(
      Offset(w * 0.95, h * 0.08),
      w * 0.62,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF6A76E).withValues(alpha: 0.78),
            const Color(0xFFF8BE8A).withValues(alpha: 0.38),
            const Color(0xFFF8BE8A).withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(w * 0.95, h * 0.08), radius: w * 0.62),
        ),
    );

    // Soft cream glow lower-left.
    canvas.drawCircle(
      Offset(w * 0.05, h * 0.86),
      w * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF1D9).withValues(alpha: 0.9),
            const Color(0xFFFFE3BE).withValues(alpha: 0.25),
            const Color(0xFFFFE3BE).withValues(alpha: 0.0),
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
      Paint()..color = AppColors.espresso.withValues(alpha: 0.94),
    );

    // Thin translucent rings echoing the design's orbit arcs.
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.paper.withValues(alpha: 0.28);
    canvas.drawCircle(Offset(w * 0.04, h * 0.12), w * 0.62, ringPaint);
    canvas.drawCircle(Offset(w * 0.04, h * 0.12), w * 0.78, ringPaint);
    canvas.drawCircle(
      Offset(w * 0.96, h * 0.78),
      w * 0.35,
      ringPaint..color = AppColors.brand.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) => false;
}

/// Main large rounded cream panel used by the Lumen layout.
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
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.72),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.espresso.withValues(alpha: 0.18),
            blurRadius: 44,
            offset: const Offset(0, 20),
          ),
          BoxShadow(
            color: AppColors.espresso.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
