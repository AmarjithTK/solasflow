import '../l10n/app_localizations.dart';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/app_settings.dart';
import '../theme/palette.dart' show AppColorAccess;
import 'settings_row.dart';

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
    final display = _splitClockDisplay(currentTimeDisplay);

    return SafeArea(
      child: ColoredBox(
        color: c.background,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const SizedBox(height: 16),

            // ── Hero clock display ───────────────────────────────
            Semantics(
              button: true,
              label: AppLocalizations.of(context)!.clockPanelCurrentTime,
              hint: AppLocalizations.of(context)!.timerPanelFullscreenHint,
              child: GestureDetector(
                onTap: onFullscreenPressed,
                onDoubleTap: onFullscreenImmersivePressed,
                child: Center(
                  child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 30,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: c.surfaceBorder),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppLocalizations.of(context)!.clockPanelCurrentTime,
                        style: GoogleFonts.inter(
                          color: c.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              display.time,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                color: c.textPrimary,
                                fontSize: 64,
                                height: 0.9,
                                letterSpacing: -2.2,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (display.suffix != null) ...[
                              const SizedBox(width: 8),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  display.suffix!,
                                  style: GoogleFonts.inter(
                                    color: c.textSecondary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
            const SizedBox(height: 24),

            // ── Sound / Noise / Quotes toggle row ────────────────
            Row(
              children: [
                _FeatureToggle(
                  icon: Icons.volume_up_rounded,
                  label: AppLocalizations.of(context)!.clockPanelSound,
                  active: clockSpeakTime,
                  onTap: () => onClockSpeakTimeChanged(!clockSpeakTime),
                ),
                const SizedBox(width: 10),
                _FeatureToggle(
                  icon: Icons.music_note_rounded,
                  label: AppLocalizations.of(context)!.clockPanelNoise,
                  active: clockNoiseOn,
                  onTap: () => onClockNoiseOnChanged(!clockNoiseOn),
                ),
                const SizedBox(width: 10),
                _FeatureToggle(
                  icon: Icons.format_quote_rounded,
                  label: AppLocalizations.of(context)!.clockPanelQuotes,
                  active: motivationOn,
                  onTap: () => onMotivationChanged(!motivationOn),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // ── Speech volume slider ─────────────────────────────
            _VolumeSlider(
              value: speakVolume,
              onChanged: onSpeakVolumeChanged,
            ),
            const SizedBox(height: 10),
            // ── Background persistence toggle row ──────────────
            Row(
              children: [
                _FeatureToggle(
                  icon: Icons.phonelink_lock_rounded,
                  label: AppLocalizations.of(context)!.clockPanelBackground,
                  active: backgroundPersistenceOn,
                  onTap: () =>
                      onBackgroundPersistenceChanged(!backgroundPersistenceOn),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Inline options (no bottom sheet) ─────────────────
            SettingsRow(
              icon: Icons.timer_outlined,
              label: AppLocalizations.of(context)!.clockPanelAnnounceInterval,
              value: AppLocalizations.of(
                context,
              )!.clockPanelMinutes(clockIntervalMins),
              onTap: () => _showIntSheet(
                context: context,
                title: AppLocalizations.of(context)!.clockPanelAnnounceInterval,
                values: clockIntervalOptions,
                selectedValue: clockIntervalMins,
                labelBuilder: (v) =>
                    AppLocalizations.of(context)!.clockPanelEveryMinutes(v),
                onSelected: onClockIntervalChanged,
              ),
            ),
            SettingsRow(
              icon: Icons.repeat_rounded,
              label: AppLocalizations.of(context)!.clockPanelRepeatCount,
              value: AppLocalizations.of(
                context,
              )!.clockPanelTimes(clockSpeakRepeatCount),
              onTap: () => _showIntSheet(
                context: context,
                title: AppLocalizations.of(context)!.clockPanelRepeatCount,
                values: clockSpeakRepeatOptions,
                selectedValue: clockSpeakRepeatCount,
                labelBuilder: (v) =>
                    AppLocalizations.of(context)!.clockPanelTimes(v),
                onSelected: onClockSpeakRepeatCountChanged,
              ),
            ),
            SettingsRow(
              icon: Icons.format_quote_rounded,
              label: AppLocalizations.of(context)!.clockPanelQuoteCategory,
              value: _motivationCategoryLabel(context, motivationCategory),
              onTap: () => _showStringSheet(
                context: context,
                title: AppLocalizations.of(context)!.clockPanelQuoteCategory,
                values: motivationCategories,
                selectedValue: motivationCategory,
                labelBuilder: (value) =>
                    _motivationCategoryLabel(context, value),
                onSelected: onMotivationCategoryChanged,
              ),
            ),
            SettingsRow(
              icon: Icons.timer_outlined,
              label: AppLocalizations.of(context)!.clockPanelQuoteDelay,
              value: AppLocalizations.of(
                context,
              )!.clockPanelSecondsDelay(motivationDelaySeconds),
              onTap: () => _showIntSheet(
                context: context,
                title: AppLocalizations.of(context)!.clockPanelQuoteDelay,
                values: motivationDelayOptions,
                selectedValue: motivationDelaySeconds,
                labelBuilder: (v) =>
                    AppLocalizations.of(context)!.clockPanelSecondsDelay(v),
                onSelected: onMotivationDelayChanged,
              ),
            ),
            SettingsToggleRow(
              icon: Icons.visibility_rounded,
              label: AppLocalizations.of(context)!.clockPanelShowSeconds,
              value: clockShowSeconds,
              onChanged: (val) => onClockShowSecondsChanged(val),
            ),
            SettingsToggleRow(
              icon: Icons.speed_rounded,
              label: AppLocalizations.of(context)!.clockPanelShowMilliseconds,
              value: clockShowMilliseconds,
              onChanged: (val) => onClockShowMillisecondsChanged(val),
              showDivider: false,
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
    final c = context.appColors;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.65,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ...values.map((value) {
                  final selected = value == selectedValue;
                  return ListTile(
                    selected: selected,
                    selectedTileColor: c.surfaceSubtle,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected ? c.textPrimary : c.textMuted,
                      size: 18,
                    ),
                    title: Text(
                      labelBuilder(value),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: c.textPrimary,
                      ),
                    ),
                    onTap: () {
                      onSelected(value);
                      Navigator.of(context).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showStringSheet({
    required BuildContext context,
    required String title,
    required List<String> values,
    required String selectedValue,
    required String Function(String) labelBuilder,
    required ValueChanged<String?> onSelected,
  }) async {
    final c = context.appColors;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ...values.map((value) {
                final selected = value == selectedValue;
                return ListTile(
                  selected: selected,
                  selectedTileColor: c.surfaceSubtle,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? c.textPrimary : c.textMuted,
                    size: 18,
                  ),
                  title: Text(
                    labelBuilder(value),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: c.textPrimary,
                    ),
                  ),
                  onTap: () {
                    onSelected(value);
                    Navigator.of(context).pop();
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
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

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Row(
              children: [
                Icon(Icons.volume_up_rounded, size: 16, color: c.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${(options[index] * 100).round()}%',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: c.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          SliderTheme(
            data: Theme.of(context).sliderTheme.copyWith(
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 15),
            ),
            child: Slider(
              value: index.toDouble(),
              min: 0,
              max: (options.length - 1).toDouble(),
              divisions: options.length - 1,
              label: '${(options[index] * 100).round()}%',
              semanticFormatterCallback: (v) =>
                  '$label ${(options[v.round()] * 100).round()}%',
              onChanged: (v) => onChanged(options[v.round()]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Feature toggle card — icon + label + active state.
class _FeatureToggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FeatureToggle({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Expanded(
      child: Semantics(
        button: true,
        toggled: active,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            height: 62,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              color: active ? c.surfaceSubtle : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: active ? c.accentBorder : c.surfaceBorder,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: active ? c.textPrimary : c.textSecondary,
                  size: 18,
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: GoogleFonts.inter(
                        color: active ? c.textPrimary : c.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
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
