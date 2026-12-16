import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

class HelpPanel extends StatelessWidget {
  final bool muteSpeechAfterMidnight;
  final String nightMuteMode;
  final String sleepStartLabel;
  final String sleepEndLabel;

  const HelpPanel({
    super.key,
    required this.muteSpeechAfterMidnight,
    required this.nightMuteMode,
    required this.sleepStartLabel,
    required this.sleepEndLabel,
  });

  Widget _quickStep(
    BuildContext context,
    int index,
    String title,
    String subtitle,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.warmWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.espresso.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(9),
              boxShadow: [
                BoxShadow(
                  color: AppColors.brand.withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              '$index',
              style: GoogleFonts.plusJakartaSans(
                color: AppColors.paper,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    color: AppColors.inkSoft,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _faqItem(
    BuildContext context, {
    required String title,
    required List<String> points,
    bool initiallyExpanded = false,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: AppColors.warmWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.espresso.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          shape: const RoundedRectangleBorder(side: BorderSide.none),
          collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
          backgroundColor: Colors.transparent,
          collapsedBackgroundColor: Colors.transparent,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          iconColor: AppColors.brand,
          collapsedIconColor: AppColors.inkSoft,
          title: Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 13,
              letterSpacing: -0.1,
            ),
          ),
          children: points
              .map(
                (text) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: AppColors.brand,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          text,
                          style: GoogleFonts.plusJakartaSans(
                            color: AppColors.inkSoft,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final range = '$sleepStartLabel → $sleepEndLabel';
    final sleepModeStatus = !muteSpeechAfterMidnight
        ? l10n.helpPanelSleepModeOff
        : (nightMuteMode == 'manual'
              ? l10n.helpPanelSleepModeManual
              : l10n.helpPanelSleepModeAutomatic);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.brandSoft, AppColors.warmWhite],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.brandSoftBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.brand.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.brand.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: AppColors.brand,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sleepModeStatus,
                      style: GoogleFonts.plusJakartaSans(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (muteSpeechAfterMidnight) ...[
                      const SizedBox(height: 2),
                      Text(
                        l10n.helpPanelCurrentRange(range),
                        style: GoogleFonts.plusJakartaSans(
                          color: AppColors.inkSoft,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          l10n.helpPanelQuickStart,
          style: GoogleFonts.plusJakartaSans(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            letterSpacing: -0.1,
          ),
        ),
        const SizedBox(height: 2),
        _quickStep(
          context,
          1,
          l10n.helpPanelConfigureTimerTitle,
          l10n.helpPanelConfigureTimerDescription,
        ),
        _quickStep(
          context,
          2,
          l10n.helpPanelSetSleepTitle,
          l10n.helpPanelSetSleepDescription,
        ),
        _quickStep(
          context,
          3,
          l10n.helpPanelWidgetControlsTitle,
          l10n.helpPanelWidgetControlsDescription,
        ),
        const SizedBox(height: 14),
        Text(
          l10n.helpPanelFaq,
          style: GoogleFonts.plusJakartaSans(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            letterSpacing: -0.1,
          ),
        ),
        _faqItem(
          context,
          title: l10n.helpPanelSpeakingClockTitle,
          points: [
            l10n.helpPanelSpeakingClockAnnouncements,
            l10n.helpPanelSpeakingClockQuotes,
          ],
        ),
        _faqItem(
          context,
          title: l10n.helpPanelTimerSetupTitle,
          points: [
            l10n.helpPanelTimerSetupPreset,
            l10n.helpPanelTimerSetupSpeech,
            l10n.helpPanelTimerSetupChain,
          ],
        ),
        _faqItem(
          context,
          title: l10n.helpPanelSleepModeTitle,
          initiallyExpanded: true,
          points: [
            l10n.helpPanelSleepModeRange,
            l10n.helpPanelSleepModeManualDescription,
            l10n.helpPanelSleepModeAutomaticDescription,
            l10n.helpPanelSleepModeResumeDescription,
          ],
        ),
        _faqItem(
          context,
          title: l10n.helpPanelHomeWidgetTitle,
          points: [
            l10n.helpPanelHomeWidgetSpeech,
            l10n.helpPanelHomeWidgetTimer,
            l10n.helpPanelHomeWidgetQuickSessions,
            l10n.helpPanelHomeWidgetStatus,
          ],
        ),
        _faqItem(
          context,
          title: l10n.helpPanelTipsTitle,
          points: [
            l10n.helpPanelTipsSync,
            l10n.helpPanelTipsPermissions,
            l10n.helpPanelTipsBackground,
          ],
        ),
      ],
    );
  }
}
