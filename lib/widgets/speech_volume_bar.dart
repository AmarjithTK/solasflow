import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/app_localizations.dart';
import '../models/app_settings.dart';
import '../theme/app_colors.dart';
import '../theme/palette.dart' show AppColorAccess;
import 'shadcn_primitives.dart';

/// Compact speech-volume row shown under the main app-bar header on every
/// tab. Snaps to the persisted volume ladder and shares the same setting as
/// the daemon/UI executor.
class SpeechVolumeBar extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const SpeechVolumeBar({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const options = AppSettings.volumeOptions;
    final rawIndex = options.indexOf(value);
    final index = rawIndex < 0 ? 0 : rawIndex;
    final percent = (options[index] * 100).round();

    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark
            ? c.surface.withValues(alpha: 0.78)
            : AppColors.white.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? c.surfaceBorder
              : AppColors.white.withValues(alpha: 0.82),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: c.shadow.withValues(alpha: isDark ? 0.3 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.record_voice_over_rounded, size: 17, color: c.accent),
          const SizedBox(width: 8),
          Text(
            l10n.settingsPanelSpeechVolume,
            maxLines: 1,
            style: GoogleFonts.plusJakartaSans(
              color: c.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ShadcnSlider(
              value: index.toDouble(),
              min: 0,
              max: (options.length - 1).toDouble(),
              divisions: options.length - 1,
              semanticLabel: l10n.settingsPanelSpeechVolume,
              onChanged: (v) {
                final next = options[v.round()];
                if (next != value) onChanged(next);
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 38,
            child: Text(
              '$percent%',
              textAlign: TextAlign.end,
              style: GoogleFonts.plusJakartaSans(
                color: c.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
