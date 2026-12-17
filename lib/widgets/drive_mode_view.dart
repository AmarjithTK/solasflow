import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/app_localizations.dart';
import '../theme/palette.dart' show AppColorAccess;
import 'lumen_backdrop.dart';
import 'shadcn_primitives.dart';

enum DriveMode { clock, timer, stopwatch }

/// A large-control presentation of the owner's live clock and timing state.
/// Start callbacks also resume paused sessions; this view never resets a session.
/// It has no window/orientation effects, so it works in a route or floating panel.
class DriveModeView extends StatefulWidget {
  final String Function() clockTextBuilder;
  final String Function() timerTextBuilder;
  final String Function() stopwatchTextBuilder;
  final bool Function() isTimerRunningBuilder;
  final bool Function() isStopwatchRunningBuilder;
  final bool Function() isTimerPausedBuilder;
  final bool Function() isStopwatchPausedBuilder;
  final bool Function() audioEnabledBuilder;
  final VoidCallback onTimerStart;
  final VoidCallback onTimerPause;
  final VoidCallback onStopwatchStart;
  final VoidCallback onStopwatchPause;
  final ValueChanged<bool> onAudioEnabledChanged;
  final ValueChanged<DriveMode> onSpeakNow;
  final VoidCallback onClose;
  final DriveMode initialMode;
  final ValueChanged<DriveMode>? onModeChanged;
  final ValueChanged<int>? onTimerPresetSelected;

  const DriveModeView({
    super.key,
    required this.clockTextBuilder,
    required this.timerTextBuilder,
    required this.stopwatchTextBuilder,
    required this.isTimerRunningBuilder,
    required this.isStopwatchRunningBuilder,
    required this.isTimerPausedBuilder,
    required this.isStopwatchPausedBuilder,
    required this.audioEnabledBuilder,
    required this.onTimerStart,
    required this.onTimerPause,
    required this.onStopwatchStart,
    required this.onStopwatchPause,
    required this.onAudioEnabledChanged,
    required this.onSpeakNow,
    required this.onClose,
    this.initialMode = DriveMode.clock,
    this.onModeChanged,
    this.onTimerPresetSelected,
  });

  @override
  State<DriveModeView> createState() => _DriveModeViewState();
}

class _DriveModeViewState extends State<DriveModeView> {
  Timer? _ticker;
  late DriveMode _mode;
  String _clockText = '';
  String _timerText = '';
  String _stopwatchText = '';
  bool _timerRunning = false;
  bool _stopwatchRunning = false;
  bool _timerPaused = false;
  bool _stopwatchPaused = false;
  bool _audioEnabled = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _readState();
    _ticker = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _refresh(),
    );
  }

  @override
  void didUpdateWidget(covariant DriveModeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _readState();
  }

  void _readState() {
    _clockText = widget.clockTextBuilder();
    _timerText = widget.timerTextBuilder();
    _stopwatchText = widget.stopwatchTextBuilder();
    _timerRunning = widget.isTimerRunningBuilder();
    _stopwatchRunning = widget.isStopwatchRunningBuilder();
    _timerPaused = widget.isTimerPausedBuilder();
    _stopwatchPaused = widget.isStopwatchPausedBuilder();
    _audioEnabled = widget.audioEnabledBuilder();
  }

  void _refresh() {
    if (!mounted) return;
    final clockText = _clockText;
    final timerText = _timerText;
    final stopwatchText = _stopwatchText;
    final timerRunning = _timerRunning;
    final stopwatchRunning = _stopwatchRunning;
    final timerPaused = _timerPaused;
    final stopwatchPaused = _stopwatchPaused;
    final audioEnabled = _audioEnabled;
    _readState();
    if ((_mode == DriveMode.clock && clockText != _clockText) ||
        (_mode == DriveMode.timer && timerText != _timerText) ||
        (_mode == DriveMode.stopwatch && stopwatchText != _stopwatchText) ||
        timerRunning != _timerRunning ||
        stopwatchRunning != _stopwatchRunning ||
        timerPaused != _timerPaused ||
        stopwatchPaused != _stopwatchPaused ||
        audioEnabled != _audioEnabled) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _label(AppLocalizations l10n) => switch (_mode) {
    DriveMode.clock => l10n.driveModeClock,
    DriveMode.timer => l10n.driveModeTimer,
    DriveMode.stopwatch => l10n.driveModeStopwatch,
  };

  bool get _running => switch (_mode) {
    DriveMode.clock => false,
    DriveMode.timer => _timerRunning,
    DriveMode.stopwatch => _stopwatchRunning,
  };

  bool get _paused => switch (_mode) {
    DriveMode.clock => false,
    DriveMode.timer => _timerPaused,
    DriveMode.stopwatch => _stopwatchPaused,
  };

  void _selectMode(DriveMode mode) {
    if (_mode == mode) return;
    setState(() => _mode = mode);
    widget.onModeChanged?.call(mode);
  }

  void _toggleTiming() {
    if (_mode == DriveMode.timer) {
      (_timerRunning ? widget.onTimerPause : widget.onTimerStart)();
    } else if (_mode == DriveMode.stopwatch) {
      (_stopwatchRunning ? widget.onStopwatchPause : widget.onStopwatchStart)();
    }
    _refresh();
  }

  Widget _button({
    required String label,
    required VoidCallback? onPressed,
    bool highlighted = false,
    IconData? icon,
  }) {
    return ShadcnButton(
      label: label,
      icon: icon,
      onPressed: onPressed,
      variant: highlighted
          ? ShadcnButtonVariant.primary
          : ShadcnButtonVariant.outline,
      size: ShadcnButtonSize.lg,
    );
  }

  Widget _modeSelector(AppLocalizations l10n) => ShadcnTabs<DriveMode>(
    items: [
      ShadcnTabItem(value: DriveMode.clock, label: l10n.driveModeClock),
      ShadcnTabItem(value: DriveMode.timer, label: l10n.driveModeTimer),
      ShadcnTabItem(value: DriveMode.stopwatch, label: l10n.driveModeStopwatch),
    ],
    selected: _mode,
    onSelected: _selectMode,
  );

  Widget _display(AppLocalizations l10n) {
    final c = context.appColors;
    final text = switch (_mode) {
      DriveMode.clock => _clockText,
      DriveMode.timer => _timerText,
      DriveMode.stopwatch => _stopwatchText,
    };
    final label = _label(l10n);
    final status = _mode == DriveMode.clock
        ? l10n.driveModeCurrentTime
        : _running
        ? l10n.driveModeRunning
        : _paused
        ? l10n.driveModePaused
        : l10n.driveModeReady;
    return SizedBox(
      width: double.infinity,
      child: ShadcnCard(
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: c.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Center(
                child: Semantics(
                  label: l10n.driveModeDisplaySemantics(label, text),
                  excludeSemantics: true,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Text(
                      text,
                      maxLines: 1,
                      style: GoogleFonts.plusJakartaSans(
                        color: c.textPrimary,
                        fontSize: 112,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -4,
                        height: 1,
                      ).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              status,
              style: GoogleFonts.plusJakartaSans(
                color: _running ? c.accent : c.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controls(AppLocalizations l10n) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_mode != DriveMode.clock) ...[
        _button(
          label:
              '${_running
                  ? l10n.driveModePause
                  : _paused
                  ? l10n.driveModeResume
                  : l10n.driveModeStart} ${_label(l10n)}',
          icon: _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
          highlighted: true,
          onPressed: _toggleTiming,
        ),
        const SizedBox(height: 12),
      ],
      if (_mode == DriveMode.timer && widget.onTimerPresetSelected != null) ...[
        Row(
          children: [
            for (final minutes in const [15, 25, 45]) ...[
              if (minutes != 15) const SizedBox(width: 8),
              Expanded(
                child: _button(
                  label: l10n.driveModeMinutePreset(minutes),
                  onPressed: _timerRunning || _timerPaused
                      ? null
                      : () {
                          widget.onTimerPresetSelected!(minutes);
                          _refresh();
                        },
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
      ],
      Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              toggled: _audioEnabled,
              label: _audioEnabled
                  ? l10n.driveModeAudioOn
                  : l10n.driveModeAudioOff,
              child: _button(
                label: _audioEnabled
                    ? l10n.driveModeAudioOn
                    : l10n.driveModeAudioOff,
                icon: _audioEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                highlighted: _audioEnabled,
                onPressed: () {
                  widget.onAudioEnabledChanged(!_audioEnabled);
                  _refresh();
                },
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _button(
              label: l10n.driveModeSpeakNow,
              icon: Icons.record_voice_over_rounded,
              onPressed: () => widget.onSpeakNow(_mode),
            ),
          ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: c.background,
      child: LumenBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final landscape =
                  constraints.maxWidth >= 600 &&
                  constraints.maxWidth > constraints.maxHeight;
              final minHeight = landscape ? 340.0 : 560.0;
              final contentHeight = constraints.maxHeight < minHeight
                  ? minHeight
                  : constraints.maxHeight;
              final content = LumenPanel(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: landscape
                              ? _modeSelector(l10n)
                              : Text(
                                  l10n.driveModeTitle,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: c.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        _button(
                          label: l10n.driveModeClose,
                          icon: Icons.close_rounded,
                          onPressed: widget.onClose,
                        ),
                      ],
                    ),
                    if (!landscape) ...[
                      const SizedBox(height: 12),
                      _modeSelector(l10n),
                    ],
                    const SizedBox(height: 20),
                    Expanded(
                      child: landscape
                          ? Row(
                              children: [
                                Expanded(flex: 3, child: _display(l10n)),
                                const SizedBox(width: 24),
                                Expanded(flex: 2, child: _controls(l10n)),
                              ],
                            )
                          : Column(
                              children: [
                                Expanded(child: _display(l10n)),
                                const SizedBox(height: 24),
                                _controls(l10n),
                              ],
                            ),
                    ),
                  ],
                ),
              );
              return constraints.maxHeight < minHeight
                  ? SingleChildScrollView(
                      child: SizedBox(height: contentHeight, child: content),
                    )
                  : content;
            },
          ),
        ),
      ),
    );
  }
}
