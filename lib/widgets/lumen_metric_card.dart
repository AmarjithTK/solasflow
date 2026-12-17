import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/palette.dart' show AppColorAccess;
import 'shadcn_primitives.dart';

/// Shared hero metric card used by Clock, Timer and Stopwatch so all three
/// sections have identical size, padding, radius and centered alignment.
class LumenMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? suffix;
  final String semanticLabel;
  final String? hint;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;

  const LumenMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.suffix,
    required this.semanticLabel,
    this.hint,
    this.onTap,
    this.onDoubleTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      hint: hint,
      child: GestureDetector(
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        behavior: HitTestBehavior.opaque,
        child: ShadcnCard(
          radius: 22,
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: double.infinity,
            height: 132,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  label.toUpperCase(),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    color: c.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          value,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: GoogleFonts.plusJakartaSans(
                            color: c.textPrimary,
                            fontSize: 64,
                            height: 0.95,
                            letterSpacing: -2.4,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        if (suffix != null) ...[
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Text(
                              suffix!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                color: c.textSecondary,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
