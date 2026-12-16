import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../l10n/app_localizations.dart';

import '../theme/palette.dart' show AppColorAccess;
import 'primary_button.dart';
import 'secondary_button.dart';
import 'settings_row.dart';
import 'section_header.dart';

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
    final visibleLapCount = math.min(lapTimes.length, 20);
    final display = _formatElapsed(elapsedValue);

    return SafeArea(
      child: ColoredBox(
        color: c.background,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const SizedBox(height: 16),

            // ── Hero elapsed display ─────────────────────────────
            Semantics(
              button: true,
              label: AppLocalizations.of(context)!.stopwatchPanelElapsed,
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
                        AppLocalizations.of(context)!.stopwatchPanelElapsed,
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
                        child: Text(
                          display,
                          style: GoogleFonts.inter(
                            color: c.textPrimary,
                            fontSize: 64,
                            height: 0.9,
                            letterSpacing: -2.2,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (lapCount > 0) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: c.surfaceSubtle,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            AppLocalizations.of(
                              context,
                            )!.stopwatchPanelLaps(lapCount),
                            style: GoogleFonts.inter(
                              color: c.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
            const SizedBox(height: 24),

            // ── Action buttons (all equal size) ─────────────────
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: isRunning
                        ? AppLocalizations.of(context)!.stopwatchPanelPause
                        : AppLocalizations.of(context)!.stopwatchPanelStart,
                    icon: isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    onPressed: isRunning ? stopStopwatch : startStopwatch,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SecondaryButton(
                    label: AppLocalizations.of(context)!.stopwatchPanelLap,
                    icon: Icons.flag_rounded,
                    onPressed: isRunning ? onLap : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SecondaryButton(
                    label: AppLocalizations.of(context)!.stopwatchPanelReset,
                    icon: Icons.refresh_rounded,
                    onPressed: resetStopwatch,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // ── Lap list ─────────────────────────────────────────
            if (lapTimes.isNotEmpty) ...[
              SectionHeader(
                label: AppLocalizations.of(context)!.stopwatchPanelLapTimes,
              ),
              const SizedBox(height: 4),
              ...List.generate(visibleLapCount, (index) {
                final i = visibleLapCount - 1 - index;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 12,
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
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.surfaceSubtle,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: c.surfaceBorder),
                        ),
                        child: Text(
                          '${lapTimes.length - i}',
                          style: GoogleFonts.inter(
                            color: c.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          lapTimes[i],
                          style: GoogleFonts.inter(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (i < lapTimes.length - 1)
                        Text(
                          _lapDelta(i),
                          style: GoogleFonts.inter(
                            color: c.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 20),
            ],

            // ── Settings rows ────────────────────────────────────
            SettingsRow(
              icon: Icons.record_voice_over_rounded,
              label: AppLocalizations.of(context)!.stopwatchPanelSpeech,
              value: stopwatchSpeakOn
                  ? AppLocalizations.of(context)!.stopwatchPanelOn
                  : AppLocalizations.of(context)!.stopwatchPanelOff,
              onTap: () => onStopwatchSpeakOnChanged(!stopwatchSpeakOn),
            ),
            SettingsRow(
              icon: Icons.speed_rounded,
              label: AppLocalizations.of(
                context,
              )!.stopwatchPanelShowMilliseconds,
              value: stopwatchShowMilliseconds
                  ? AppLocalizations.of(context)!.stopwatchPanelOn
                  : AppLocalizations.of(context)!.stopwatchPanelOff,
              onTap: () => onStopwatchShowMillisecondsChanged(
                !stopwatchShowMilliseconds,
              ),
            ),
            SettingsRow(
              icon: Icons.timer_outlined,
              label: AppLocalizations.of(context)!.stopwatchPanelSpeakDelay,
              value: _delayLabel(
                stopwatchSpeakDelaySeconds,
                AppLocalizations.of(context)!,
              ),
              onTap: () => _showDelaySheet(context),
              showDivider: false,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDelaySheet(BuildContext context) async {
    final c = context.appColors;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context)!.stopwatchPanelSpeakElapsedEvery,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: stopwatchSpeakDelayOptions.map((value) {
                    final selected = value == stopwatchSpeakDelaySeconds;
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
                        _delayLabel(value, AppLocalizations.of(context)!),
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: c.textPrimary,
                        ),
                      ),
                      onTap: () {
                        onStopwatchSpeakDelayChanged(value);
                        Navigator.of(context).pop();
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
