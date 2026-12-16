import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A clean, minimal circular progress ring for the timer display.
///
/// Removed: outer shadow glow, knob highlight/specular, gradient sweep.
/// Kept: track ring, progress arc, small dot at arc end.
/// Thinner stroke for a more refined look.
class TimerRing extends StatelessWidget {
  final double progress;
  final Color primary;
  final Color trackColor;
  final double size;

  const TimerRing({
    super.key,
    required this.progress,
    required this.primary,
    required this.trackColor,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _TimerRingPainter(
          progress: progress,
          primary: primary,
          trackColor: trackColor,
        ),
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  final double progress;
  final Color primary;
  final Color trackColor;

  const _TimerRingPainter({
    required this.progress,
    required this.primary,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Hairline ring, matching shadcn's restrained progress indicator.
    final strokeWidth = math.max(size.width * 0.014, 2.5);
    final halfStroke = strokeWidth / 2;
    final rect = Rect.fromLTWH(
      halfStroke,
      halfStroke,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    // Track ring (subtle background)
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);

    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;
    if (safeProgress > 0) {
      // Progress arc (solid accent color, no gradient)
      final sweep = math.pi * 2 * safeProgress;
      final progressPaint = Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -math.pi / 2, sweep, false, progressPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TimerRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.primary != primary ||
        oldDelegate.trackColor != trackColor;
  }
}
