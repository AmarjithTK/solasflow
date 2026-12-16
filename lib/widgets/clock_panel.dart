import '../l10n/app_localizations.dart';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/app_settings.dart';
import '../theme/palette.dart' show AppColorAccess;
import 'settings_row.dart';
import 'shadcn_primitives.dart';

/// Clock panel — all options inline, no bottom sheet.
///
/// Layout: Hero time display → Announce row → Sound/Noise/Quotes toggles → Options
class ClockPanel extends StatelessWidget {
  final VoidCallback onFullscreenPressed;
  final VoidCallback onFullscreenImmersivePressed;
  final String currentTimeDisplay;
  final VoidCallback onExitApp;

  final int clockIntervalMins;
  final bool clockShowMilliseconds;
  final bool clockShowSeconds;
  final bool clockSpeakTime;
  final double speakVolume;
  final int clockSpeakRepeatCount;
  final bool clockNoiseOn;
  final bool motivationOn;
  final String motivationCategory;
  final int motivationDelaySeconds;
  final bool backgroundPersistenceOn;
  final List<int> clockIntervalOptions;
  final List<int> clockSpeakRepeatOptions;
  final List<String> motivationCategories;
  final List<int> motivationDelayOptions;
  final ValueChanged<int?> onClockIntervalChanged;
  final ValueChanged<bool?> onClockShowMillisecondsChanged;
  final ValueChanged<bool?> onClockShowSecondsChanged;
  final ValueChanged<bool?> onClockSpeakTimeChanged;
  final ValueChanged<double?> onSpeakVolumeChanged;
  final ValueChanged<int?> onClockSpeakRepeatCountChanged;
  final ValueChanged<bool?> onClockNoiseOnChanged;
  final ValueChanged<bool?> onMotivationChanged;
  final ValueChanged<String?> onMotivationCategoryChanged;
  final ValueChanged<int?> onMotivationDelayChanged;
  final ValueChanged<bool?> onBackgroundPersistenceChanged;

  const ClockPanel({
    super.key,
    required this.onFullscreenPressed,
    required this.onFullscreenImmersivePressed,
    required this.currentTimeDisplay,
    required this.onExitApp,
    required this.clockIntervalMins,
    required this.clockShowMilliseconds,
    required this.clockShowSeconds,
    required this.clockSpeakTime,
    required this.speakVolume,
    required this.clockSpeakRepeatCount,
    required this.clockNoiseOn,
    required this.motivationOn,
    required this.motivationCategory,
    required this.motivationDelaySeconds,
    required this.clockIntervalOptions,
    required this.clockSpeakRepeatOptions,
    required this.motivationCategories,
    required this.motivationDelayOptions,
    required this.onClockIntervalChanged,
    required this.onClockShowMillisecondsChanged,
    required this.onClockShowSecondsChanged,
    required this.onClockSpeakTimeChanged,
    required this.onSpeakVolumeChanged,
    required this.onClockSpeakRepeatCountChanged,
    required this.onClockNoiseOnChanged,
    required this.onMotivationChanged,
    required this.onMotivationCategoryChanged,
    required this.onMotivationDelayChanged,
    required this.backgroundPersistenceOn,
    required this.onBackgroundPersistenceChanged,
  });

  ({String time, String? suffix}) _splitClockDisplay(String value) {
    final trimmed = value.trim();
    final suffixMatch = RegExp(r'\s(AM|PM)$').firstMatch(trimmed);
    final suffix = suffixMatch?.group(1);
    final time = suffix == null
        ? trimmed
        : trimmed.substring(0, suffixMatch!.start);
    return (time: time, suffix: suffix);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final l10n = AppLocalizations.of(context)!;
    final display = _splitClockDisplay(currentTimeDisplay);

    return SafeArea(
      child: ColoredBox(
        color: c.background,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // ── Clock display card ───────────────────────────────
            Semantics(
              button: true,
              label: l10n.clockPanelCurrentTime,
              hint: l10n.timerPanelFullscreenHint,
              child: GestureDetector(
                onTap: onFullscreenPressed,
                onDoubleTap: onFullscreenImmersivePressed,
                child: ShadcnCard(
                  radius: 22,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.clockPanelCurrentTime,
                        style: GoogleFonts.plusJakartaSans(
                          color: c.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                display.time,
                                style: GoogleFonts.plusJakartaSans(
                                  color: c.textPrimary,
                                  fontSize: 66,
                                  height: 0.95,
                                  letterSpacing: -2.4,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (display.suffix != null) ...[
                            const SizedBox(width: 8),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Text(
                                display.suffix!,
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
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── ToggleGroup: Sound / Noise / Quotes ─────────────
            ShadcnToggleGroup<String>(
              items: [
                ShadcnToggleItem(
                  value: 'sound',
                  label: l10n.clockPanelSound,
                  icon: Icons.volume_up_rounded,
                ),
                ShadcnToggleItem(
                  value: 'noise',
                  label: l10n.clockPanelNoise,
                  icon: Icons.music_note_rounded,
                ),
                ShadcnToggleItem(
                  value: 'quotes',
                  label: l10n.clockPanelQuotes,
                  icon: Icons.format_quote_rounded,
                ),
              ],
              selected: {
                if (clockSpeakTime) 'sound',
                if (clockNoiseOn) 'noise',
                if (motivationOn) 'quotes',
              },
              onToggle: (value) {
                switch (value) {
                  case 'sound':
                    onClockSpeakTimeChanged(!clockSpeakTime);
                  case 'noise':
                    onClockNoiseOnChanged(!clockNoiseOn);
                  case 'quotes':
                    onMotivationChanged(!motivationOn);
                }
              },
            ),
            const SizedBox(height: 12),

            // ── Volume slider card ──────────────────────────────
            ShadcnCard(
              radius: 16,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: _VolumeSlider(
                value: speakVolume,
                onChanged: onSpeakVolumeChanged,
              ),
            ),
            const SizedBox(height: 12),

            // ── Options card ────────────────────────────────────
            ShadcnCard(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  SettingsToggleRow(
                    icon: Icons.phonelink_lock_rounded,
                    label: l10n.clockPanelBackground,
                    value: backgroundPersistenceOn,
                    onChanged: (val) => onBackgroundPersistenceChanged(val),
                  ),
                  SettingsRow(
                    icon: Icons.timer_outlined,
                    label: l10n.clockPanelAnnounceInterval,
                    value: l10n.clockPanelMinutes(clockIntervalMins),
                    onTap: () => _showIntSheet(
                      context: context,
                      title: l10n.clockPanelAnnounceInterval,
                      values: clockIntervalOptions,
                      selectedValue: clockIntervalMins,
                      labelBuilder: (v) => l10n.clockPanelEveryMinutes(v),
                      onSelected: onClockIntervalChanged,
                    ),
                  ),
                  SettingsRow(
                    icon: Icons.repeat_rounded,
                    label: l10n.clockPanelRepeatCount,
                    value: l10n.clockPanelTimes(clockSpeakRepeatCount),
                    onTap: () => _showIntSheet(
                      context: context,
                      title: l10n.clockPanelRepeatCount,
                      values: clockSpeakRepeatOptions,
                      selectedValue: clockSpeakRepeatCount,
                      labelBuilder: (v) => l10n.clockPanelTimes(v),
                      onSelected: onClockSpeakRepeatCountChanged,
                    ),
                  ),
                  SettingsRow(
                    icon: Icons.format_quote_rounded,
                    label: l10n.clockPanelQuoteCategory,
                    value: _motivationCategoryLabel(context, motivationCategory),
                    onTap: () => _showStringSheet(
                      context: context,
                      title: l10n.clockPanelQuoteCategory,
                      values: motivationCategories,
                      selectedValue: motivationCategory,
                      labelBuilder: (value) =>
                          _motivationCategoryLabel(context, value),
                      onSelected: onMotivationCategoryChanged,
                    ),
                  ),
                  SettingsRow(
                    icon: Icons.timer_outlined,
                    label: l10n.clockPanelQuoteDelay,
                    value: l10n.clockPanelSecondsDelay(motivationDelaySeconds),
                    onTap: () => _showIntSheet(
                      context: context,
                      title: l10n.clockPanelQuoteDelay,
                      values: motivationDelayOptions,
                      selectedValue: motivationDelaySeconds,
                      labelBuilder: (v) => l10n.clockPanelSecondsDelay(v),
                      onSelected: onMotivationDelayChanged,
                    ),
                  ),
                  SettingsToggleRow(
                    icon: Icons.visibility_rounded,
                    label: l10n.clockPanelShowSeconds,
                    value: clockShowSeconds,
                    onChanged: (val) => onClockShowSecondsChanged(val),
                  ),
                  SettingsToggleRow(
                    icon: Icons.speed_rounded,
                    label: l10n.clockPanelShowMilliseconds,
                    value: clockShowMilliseconds,
                    onChanged: (val) => onClockShowMillisecondsChanged(val),
                    showDivider: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _motivationCategoryLabel(BuildContext context, String category) {
    final l10n = AppLocalizations.of(context)!;
    return switch (category) {
      'General' => l10n.clockPanelCategoryGeneral,
      'General Malayalam' => l10n.clockPanelCategoryGeneralMalayalam,
      'Focus' => l10n.clockPanelCategoryFocus,
      'Discipline' => l10n.clockPanelCategoryDiscipline,
      'Calm' => l10n.clockPanelCategoryCalm,
      'Positivity' => l10n.clockPanelCategoryPositivity,
      'Historic Figures' => l10n.clockPanelCategoryHistoricFigures,
      _ => category,
    };
  }

  Future<void> _showIntSheet({
    required BuildContext context,
    required String title,
    required List<int> values,
    required int selectedValue,
    required String Function(int) labelBuilder,
    required ValueChanged<int?> onSelected,
  }) async {
    final picked = await showShadcnSelect<int>(
      context: context,
      title: title,
      currentValue: selectedValue,
      options: [
        for (final value in values)
          ShadcnOption(value: value, label: labelBuilder(value)),
      ],
    );
    if (picked != null) onSelected(picked);
  }

  Future<void> _showStringSheet({
    required BuildContext context,
    required String title,
    required List<String> values,
    required String selectedValue,
    required String Function(String) labelBuilder,
    required ValueChanged<String?> onSelected,
  }) async {
    final picked = await showShadcnSelect<String>(
      context: context,
      title: title,
      currentValue: selectedValue,
      options: [
        for (final value in values)
          ShadcnOption(value: value, label: labelBuilder(value)),
      ],
    );
    if (picked != null) onSelected(picked);
  }

}

/// Volume slider — snaps to the persisted volume ladder.
class _VolumeSlider extends StatelessWidget {
  final double value;
  final ValueChanged<double?> onChanged;

  const _VolumeSlider({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    const options = AppSettings.volumeOptions;
    final rawIndex = options.indexOf(value);
    final index = rawIndex < 0 ? 0 : rawIndex;
    final label = AppLocalizations.of(context)!.settingsPanelSpeechVolume;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.volume_up_rounded, size: 18, color: c.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                  color: c.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${(options[index] * 100).round()}%',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: c.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ShadcnSlider(
          value: index.toDouble(),
          min: 0,
          max: (options.length - 1).toDouble(),
          divisions: options.length - 1,
          semanticLabel: label,
          onChanged: (v) => onChanged(options[v.round()]),
        ),
      ],
    );
  }
}

