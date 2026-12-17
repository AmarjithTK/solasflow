import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/app_localizations.dart';
import '../models/session_log.dart';
import '../theme/palette.dart' show AppColorAccess;

/// A card showing study/non-study totals for a single day.
///
/// Designed to be modular — an [onTap] callback can be added later
/// to navigate to session detail view.
class DaySummaryCard extends StatelessWidget {
  final DateTime date;
  final DailySummary summary;
  final VoidCallback? onTap;

  const DaySummaryCard({
    super.key,
    required this.date,
    required this.summary,
    this.onTap,
  });

  String _dayLabel(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    final localizations = AppLocalizations.of(context)!;
    if (diff == 0) return localizations.today;
    if (diff == 1) return localizations.yesterday;
    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.surfaceBorder),
          boxShadow: [
            BoxShadow(
              color: c.shadow.withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: c.accent.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Day header
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _dayLabel(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.accentLight,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: c.accentBorder),
                        ),
                        child: Text(
                          summary.totalFormatted,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Study row
                  _SummaryRow(
                    icon: Icons.menu_book_rounded,
                    label: AppLocalizations.of(context)!.daySummaryStudy,
                    time: summary.studyFormatted,
                    color: c.accent,
                    tileColor: c.accentLight,
                    tileBorderColor: c.accentBorder,
                  ),
                  const SizedBox(height: 10),
                  // Non-study row
                  _SummaryRow(
                    icon: Icons.hourglass_top_rounded,
                    label: AppLocalizations.of(context)!.daySummaryNonStudy,
                    time: summary.nonStudyFormatted,
                    color: c.textSecondary,
                    tileColor: c.surfaceSubtle,
                    tileBorderColor: c.surfaceBorder,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String time;
  final Color color;
  final Color tileColor;
  final Color tileBorderColor;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.time,
    required this.color,
    required this.tileColor,
    required this.tileBorderColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: tileColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: tileBorderColor),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          time,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
