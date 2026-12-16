import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../l10n/app_localizations.dart';

import '../theme/palette.dart' show AppColorAccess;
import 'primary_button.dart';
import 'secondary_button.dart';
import 'preset_grid.dart';
import 'settings_row.dart';
import 'shadcn_primitives.dart';

/// Redesigned Timer panel — the strongest interaction screen.
///
/// Time is the hero. Ring supports the time, doesn't dominate it.
/// Layout: Timer display → Actions → Adjustments → Presets → Options
class TimerPanel extends StatelessWidget {
  final String timerValue;
  final int sliderValue;
  final int durationSeconds;
  final int remainingSeconds;
  final bool isRunning;
  final List<int> presetValues;
  final VoidCallback startTimer;
  final VoidCallback stopTimer;
  final VoidCallback resetTimer;
  final ValueChanged<int> choosePreset;
  final ValueChanged<int> addTimeToRunningTimer;

  final int? armedPresetValue;
  final ValueChanged<int> onPresetTap;

  final bool timerNoiseOn;
  final bool timerSpeakOn;
  final bool timerShowMilliseconds;
  final int timerAnnounceEvery;
  final bool chainModeOn;
  final String chainPresetKey;
  final Map<String, List<int>> chainPresets;
  final int chainIndex;
  final List<int> timerAnnounceOptions;
  final ValueChanged<bool?> onTimerNoiseOnChanged;
  final ValueChanged<bool?> onTimerSpeakOnChanged;
  final ValueChanged<bool?> onTimerShowMillisecondsChanged;
  final ValueChanged<int?> onTimerAnnounceEveryChanged;
  final ValueChanged<bool?> onChainModeChanged;
  final ValueChanged<String?> onChainPresetChanged;
  final bool fullscreenShowClock;
  final ValueChanged<bool?> onFullscreenShowClockChanged;
  final VoidCallback onFullscreenPressed;
  final VoidCallback onFullscreenImmersivePressed;

  // Tagging (study/non-study)
  final bool taggingOn;
  final String sessionTag;
  final ValueChanged<bool> onTaggingOnChanged;
  final ValueChanged<String> onSessionTagChanged;
  final String todaySummary;
  final VoidCallback onDashboardPressed;

  const TimerPanel({
    super.key,
    required this.timerValue,
    required this.sliderValue,
    required this.durationSeconds,
    required this.remainingSeconds,
    required this.isRunning,
    required this.presetValues,
    required this.startTimer,
    required this.stopTimer,
    required this.resetTimer,
    required this.choosePreset,
    required this.addTimeToRunningTimer,
    this.armedPresetValue,
    required this.onPresetTap,
    required this.timerNoiseOn,
    required this.timerSpeakOn,
    required this.timerShowMilliseconds,
    required this.timerAnnounceEvery,
    required this.chainModeOn,
    required this.chainPresetKey,
    required this.chainPresets,
    required this.chainIndex,
    required this.timerAnnounceOptions,
    required this.onTimerNoiseOnChanged,
    required this.onTimerSpeakOnChanged,
    required this.onTimerShowMillisecondsChanged,
    required this.onTimerAnnounceEveryChanged,
    required this.onChainModeChanged,
    required this.onChainPresetChanged,
    required this.fullscreenShowClock,
    required this.onFullscreenShowClockChanged,
    required this.onFullscreenPressed,
    required this.onFullscreenImmersivePressed,
    required this.taggingOn,
    required this.sessionTag,
    required this.onTaggingOnChanged,
    required this.onSessionTagChanged,
    required this.todaySummary,
    required this.onDashboardPressed,
  });

  (String, String, String?) _splitTimer(String value) {
    final dotParts = value.split('.');
    final base = dotParts.first;
    final millis = dotParts.length > 1 ? dotParts[1] : null;
    final parts = base.split(':');
    if (parts.length == 2) return (parts[0], parts[1], millis);
    return ('00', '00', null);
  }

  String _chainPresetLabel(BuildContext context, String preset) {
    final l10n = AppLocalizations.of(context)!;
    return switch (preset) {
      'Pomodoro 25-5x4' => l10n.timerPanelPomodoroPreset,
      'Sprint 50-10x2' => l10n.timerPanelSprintPreset,
      'Quick 15-3x3' => l10n.timerPanelQuickPreset,
      _ => preset,
    };
  }

  String _endLabel(BuildContext context) {
    if (remainingSeconds <= 0) return '';
    final end = DateTime.now().add(Duration(seconds: remainingSeconds));
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(end));
    return AppLocalizations.of(context)!.timerPanelEndsAt(time);
  }

  double get _progress {
    if (durationSeconds <= 0) return 0;
    return (remainingSeconds / durationSeconds).clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final l10n = AppLocalizations.of(context)!;
    final timerParts = _splitTimer(timerValue);
    final minutes = timerParts.$1;
    final seconds = timerParts.$2;
    final millis = timerParts.$3;
    final displayTime = millis != null
        ? '$minutes:$seconds.$millis'
        : '$minutes:$seconds';

    return SafeArea(
      child: ColoredBox(
        color: c.background,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // ── Timer card ──────────────────────────────────────
            Semantics(
              button: true,
              label: l10n.timerPanelDisplay,
              hint: l10n.timerPanelFullscreenHint,
              child: GestureDetector(
                onTap: onFullscreenPressed,
                onDoubleTap: onFullscreenImmersivePressed,
                child: ShadcnCard(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.timerPanelRemaining,
                              style: GoogleFonts.inter(
                                color: c.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (isRunning && _endLabel(context).isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF4F4F5),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: const Color(0xFFE4E4E7),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _endLabel(context),
                                    style: GoogleFonts.inter(
                                      color: c.textSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          displayTime,
                          style: GoogleFonts.inter(
                            color: c.textPrimary,
                            fontSize: 56,
                            height: 0.95,
                            letterSpacing: -1.8,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ShadcnProgress(value: _progress, height: 6),
                      if (isRunning) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            ShadcnButton(
                              icon: Icons.remove_rounded,
                              size: ShadcnButtonSize.icon,
                              variant: ShadcnButtonVariant.outline,
                              semanticLabel: l10n.timerPanelRemoveMinute,
                              onPressed: () => addTimeToRunningTimer(-60),
                            ),
                            const SizedBox(width: 8),
                            ShadcnButton(
                              icon: Icons.add_rounded,
                              size: ShadcnButtonSize.icon,
                              variant: ShadcnButtonVariant.outline,
                              semanticLabel: l10n.timerPanelAddFiveMinutes,
                              onPressed: () => addTimeToRunningTimer(300),
                            ),
                            if (chainModeOn) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4F4F5),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: const Color(0xFFE4E4E7),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.link_rounded,
                                      size: 12,
                                      color: c.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      l10n.timerPanelStep(chainIndex + 1),
                                      style: GoogleFonts.inter(
                                        color: c.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Actions ─────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: isRunning ? l10n.timerPanelPause : l10n.timerPanelStart,
                    icon: isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    onPressed: isRunning ? stopTimer : startTimer,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SecondaryButton(
                    label: l10n.timerPanelReset,
                    icon: Icons.refresh_rounded,
                    onPressed: resetTimer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            PresetGrid(
              presets: presetValues,
              selectedValue: sliderValue,
              armedValue: armedPresetValue,
              onTap: onPresetTap,
              showCustomButton: true,
              onCustomTap: () => _showCustomTimeDialog(context),
            ),
            const SizedBox(height: 20),

            // ── Toggle rows card ────────────────────────────────
            ShadcnCard(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  SettingsToggleRow(
                    icon: Icons.record_voice_over_rounded,
                    label: l10n.timerPanelSpeech,
                    value: timerSpeakOn,
                    onChanged: (val) => onTimerSpeakOnChanged(val),
                  ),
                  SettingsToggleRow(
                    icon: Icons.music_note_rounded,
                    label: l10n.timerPanelNoise,
                    value: timerNoiseOn,
                    onChanged: (val) => onTimerNoiseOnChanged(val),
                  ),
                  SettingsToggleRow(
                    icon: Icons.link_rounded,
                    label: l10n.timerPanelChain,
                    value: chainModeOn,
                    onChanged: (val) => onChainModeChanged(val),
                  ),
                  SettingsToggleRow(
                    icon: Icons.access_time_rounded,
                    label: l10n.timerPanelClock,
                    value: fullscreenShowClock,
                    onChanged: (val) => onFullscreenShowClockChanged(val),
                  ),
                  SettingsToggleRow(
                    icon: Icons.label_rounded,
                    label: l10n.timerPanelTagging,
                    value: taggingOn,
                    onChanged: onTaggingOnChanged,
                    showDivider: false,
                  ),
                ],
              ),
            ),
            if (taggingOn) ...[
              const SizedBox(height: 12),
              ShadcnTabs<String>(
                items: [
                  ShadcnTabItem(
                    value: 'study',
                    label: l10n.timerPanelStudy,
                    icon: Icons.menu_book_rounded,
                  ),
                  ShadcnTabItem(
                    value: 'non-study',
                    label: l10n.timerPanelNonStudy,
                    icon: Icons.hourglass_top_rounded,
                  ),
                ],
                selected: sessionTag == 'study' ? 'study' : 'non-study',
                onSelected: onSessionTagChanged,
              ),
              const SizedBox(height: 12),
              ShadcnCard(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onDashboardPressed,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.analytics_rounded,
                          color: c.textSecondary,
                          size: 16,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.timerPanelTimeUtilization,
                                style: GoogleFonts.inter(
                                  color: c.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (todaySummary.isNotEmpty)
                                Text(
                                  todaySummary,
                                  style: GoogleFonts.inter(
                                    color: c.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: c.textMuted,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),

            // ── Options card ────────────────────────────────────
            ShadcnCard(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  SettingsToggleRow(
                    icon: Icons.timer_outlined,
                    label: l10n.timerPanelShowMilliseconds,
                    value: timerShowMilliseconds,
                    onChanged: (val) =>
                        onTimerShowMillisecondsChanged(val),
                  ),
                  SettingsRow(
                    icon: Icons.timer_outlined,
                    label: l10n.timerPanelAnnounceEvery,
                    value: l10n.timerPanelMinutes(timerAnnounceEvery),
                    onTap: () => _showAnnounceSheet(context),
                  ),
                  SettingsRow(
                    icon: Icons.link_rounded,
                    label: l10n.timerPanelChainMode,
                    value: chainModeOn
                        ? l10n.timerPanelOn
                        : l10n.timerPanelOff,
                    onTap: () => onChainModeChanged(!chainModeOn),
                    showDivider: chainModeOn,
                  ),
                  if (chainModeOn)
                    SettingsRow(
                      icon: Icons.list_alt_rounded,
                      label: l10n.timerPanelPresetSequence,
                      value: _chainPresetLabel(context, chainPresetKey),
                      onTap: () => _showChainSheet(context),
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

  Future<void> _showAnnounceSheet(BuildContext context) async {
    final picked = await showShadcnSelect<int>(
      context: context,
      title: AppLocalizations.of(context)!.timerPanelAnnouncementInterval,
      currentValue: timerAnnounceEvery,
      options: [
        for (final mins in timerAnnounceOptions)
          ShadcnOption(
            value: mins,
            label: AppLocalizations.of(
              context,
            )!.timerPanelAnnounceEveryMinutes(mins),
          ),
      ],
    );
    if (picked != null) onTimerAnnounceEveryChanged(picked);
  }

  Future<void> _showChainSheet(BuildContext context) async {
    final picked = await showShadcnSelect<String>(
      context: context,
      title: AppLocalizations.of(context)!.timerPanelChainPreset,
      currentValue: chainPresetKey,
      options: [
        for (final entry in chainPresets.entries)
          ShadcnOption(
            value: entry.key,
            label: _chainPresetLabel(context, entry.key),
            description: AppLocalizations.of(
              context,
            )!.timerPanelSequenceMinutes(entry.value.join(' / ')),
          ),
      ],
    );
    if (picked != null) onChainPresetChanged(picked);
  }

  Future<void> _showCustomTimeDialog(BuildContext context) async {
    final c = context.appColors;
    final controller = TextEditingController(text: '25');
    String? inputError;
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            AppLocalizations.of(context)!.timerPanelCustomTimer,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            style: GoogleFonts.inter(fontSize: 16, color: c.textPrimary),
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context)!.timerPanelMinutesLabel,
              hintText: AppLocalizations.of(context)!.timerPanelMinutesHint,
              suffixText: AppLocalizations.of(
                context,
              )!.timerPanelMinuteAbbreviation,
              errorText: inputError,
            ),
            onChanged: (_) {
              if (inputError != null) {
                setDialogState(() => inputError = null);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(AppLocalizations.of(context)!.timerPanelCancel),
            ),
            FilledButton(
              onPressed: () {
                final parsed = int.tryParse(controller.text.trim());
                if (parsed != null && parsed >= 1 && parsed <= 720) {
                  Navigator.of(ctx).pop(parsed);
                } else {
                  setDialogState(
                    () => inputError = AppLocalizations.of(
                      context,
                    )!.timerPanelWholeNumberError,
                  );
                }
              },
              child: Text(AppLocalizations.of(context)!.timerPanelSet),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result != null) {
      choosePreset(result);
    }
  }
}

