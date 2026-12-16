import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../l10n/app_localizations.dart';

import '../theme/palette.dart' show AppColorAccess;
import 'primary_button.dart';
import 'secondary_button.dart';
import 'settings_row.dart';
import 'section_header.dart';
import 'shadcn_primitives.dart';

/// Redesigned Stopwatch panel — clean, minimal, time-first.
class StopwatchPanel extends StatelessWidget {
  final VoidCallback onFullscreenPressed;
  final VoidCallback onFullscreenImmersivePressed;
  final String elapsedValue;
  final bool isRunning;
  final VoidCallback startStopwatch;
  final VoidCallback stopStopwatch;
  final VoidCallback resetStopwatch;
  final VoidCallback? onLap;
  final int lapCount;
  final List<String> lapTimes;

  final bool stopwatchSpeakOn;
  final bool stopwatchShowMilliseconds;
  final int stopwatchSpeakDelaySeconds;
  final List<int> stopwatchSpeakDelayOptions;
  final ValueChanged<bool?> onStopwatchSpeakOnChanged;
  final ValueChanged<bool?> onStopwatchShowMillisecondsChanged;
  final ValueChanged<int?> onStopwatchSpeakDelayChanged;

  const StopwatchPanel({
    super.key,
    required this.onFullscreenPressed,
    required this.onFullscreenImmersivePressed,
    required this.elapsedValue,
    required this.isRunning,
    required this.startStopwatch,
    required this.stopStopwatch,
    required this.resetStopwatch,
    this.onLap,
    this.lapCount = 0,
    this.lapTimes = const [],
    required this.stopwatchSpeakOn,
    required this.stopwatchShowMilliseconds,
    required this.stopwatchSpeakDelaySeconds,
    required this.stopwatchSpeakDelayOptions,
    required this.onStopwatchSpeakOnChanged,
    required this.onStopwatchShowMillisecondsChanged,
    required this.onStopwatchSpeakDelayChanged,
  });

  String _formatElapsed(String value) {
    if (value.contains('.') && !stopwatchShowMilliseconds) {
      return value.split('.').first;
    }
    return value;
  }

  String _delayLabel(int seconds, AppLocalizations l10n) {
    if (seconds < 60) return l10n.stopwatchPanelSeconds(seconds);
    if (seconds % 60 == 0) return l10n.stopwatchPanelMinutes(seconds ~/ 60);
    return l10n.stopwatchPanelSeconds(seconds);
  }

  String _lapDelta(int index) {
    if (index < 0 || index >= lapTimes.length - 1) return '';
    final current = _parseSeconds(lapTimes[index]);
    final previous = _parseSeconds(lapTimes[index + 1]);
    if (current == null || previous == null) return '';
    final diff = current - previous;
    if (diff >= 0) return '+${_formatDelta(diff)}';
    return '-${_formatDelta(diff.abs())}';
  }

  int? _parseSeconds(String time) {
    try {
      final value = time.trim().split(RegExp(r'\s+')).last;
      final parts = value.split(':');
      final seconds = int.parse(parts.last.split('.').first);
      if (parts.length == 2) {
        return int.parse(parts[0]) * 60 + seconds;
      }
      if (parts.length == 3) {
        return int.parse(parts[0]) * 3600 + int.parse(parts[1]) * 60 + seconds;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _formatDelta(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final l10n = AppLocalizations.of(context)!;
    final visibleLapCount = math.min(lapTimes.length, 20);
    final display = _formatElapsed(elapsedValue);

    return SafeArea(
      child: ColoredBox(
        color: c.background,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Semantics(
              button: true,
              label: l10n.stopwatchPanelElapsed,
              hint: l10n.timerPanelFullscreenHint,
              child: GestureDetector(
                onTap: onFullscreenPressed,
                onDoubleTap: onFullscreenImmersivePressed,
                child: ShadcnCard(
                  radius: 22,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.stopwatchPanelElapsed,
                              style: GoogleFonts.plusJakartaSans(
                                color: c.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          if (lapCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: c.accentLight,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: c.accentBorder,
                                ),
                              ),
                              child: Text(
                                l10n.stopwatchPanelLaps(lapCount),
                                style: GoogleFonts.plusJakartaSans(
                                  color: c.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          display,
                          style: GoogleFonts.plusJakartaSans(
                            color: c.textPrimary,
                            fontSize: 66,
                            height: 0.95,
                            letterSpacing: -2.6,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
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
                    label: isRunning
                        ? l10n.stopwatchPanelPause
                        : l10n.stopwatchPanelStart,
                    icon: isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    onPressed: isRunning ? stopStopwatch : startStopwatch,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SecondaryButton(
                    label: l10n.stopwatchPanelLap,
                    icon: Icons.flag_rounded,
                    onPressed: isRunning ? onLap : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SecondaryButton(
                    label: l10n.stopwatchPanelReset,
                    icon: Icons.refresh_rounded,
                    onPressed: resetStopwatch,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            if (lapTimes.isNotEmpty) ...[
              ShadcnCard(
                radius: 20,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2, bottom: 2),
                      child: SectionHeader(label: l10n.stopwatchPanelLapTimes),
                    ),
                    ...List.generate(visibleLapCount, (index) {
                      final i = visibleLapCount - 1 - index;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: i > 0 ? c.divider : Colors.transparent,
                              width: 1,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: index == 0
                                    ? c.accent
                                    : c.surfaceSubtle,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: index == 0
                                      ? c.accent
                                      : c.surfaceBorder,
                                ),
                              ),
                              child: Text(
                                '${lapTimes.length - i}',
                                style: GoogleFonts.plusJakartaSans(
                                  color: index == 0
                                      ? c.primaryActionOn
                                      : c.textPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                lapTimes[i],
                                style: GoogleFonts.plusJakartaSans(
                                  color: c.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  letterSpacing: -0.2,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            if (i < lapTimes.length - 1)
                              Text(
                                _lapDelta(i),
                                style: GoogleFonts.plusJakartaSans(
                                  color: c.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            ShadcnCard(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  SettingsToggleRow(
                    icon: Icons.record_voice_over_rounded,
                    label: l10n.stopwatchPanelSpeech,
                    value: stopwatchSpeakOn,
                    onChanged: (val) => onStopwatchSpeakOnChanged(val),
                  ),
                  SettingsToggleRow(
                    icon: Icons.speed_rounded,
                    label: l10n.stopwatchPanelShowMilliseconds,
                    value: stopwatchShowMilliseconds,
                    onChanged: (val) =>
                        onStopwatchShowMillisecondsChanged(val),
                  ),
                  SettingsRow(
                    icon: Icons.timer_outlined,
                    label: l10n.stopwatchPanelSpeakDelay,
                    value: _delayLabel(
                      stopwatchSpeakDelaySeconds,
                      l10n,
                    ),
                    onTap: () => _showDelaySheet(context),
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

  Future<void> _showDelaySheet(BuildContext context) async {
    final picked = await showShadcnSelect<int>(
      context: context,
      title: AppLocalizations.of(context)!.stopwatchPanelSpeakElapsedEvery,
      currentValue: stopwatchSpeakDelaySeconds,
      options: [
        for (final value in stopwatchSpeakDelayOptions)
          ShadcnOption(
            value: value,
            label: _delayLabel(value, AppLocalizations.of(context)!),
          ),
      ],
    );
    if (picked != null) onStopwatchSpeakDelayChanged(picked);
  }
}
