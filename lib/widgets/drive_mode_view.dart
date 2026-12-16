import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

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
  static const _background = Color(0xFF000000);
  static const _surface = Color(0xFF18181B);
  static const _accent = Color(0xFFFAFAFA);
  static const _muted = Color(0xFFA1A1AA);
  static const _border = Color(0xFF27272A);
  static const _foreground = Color(0xFFFAFAFA);
  static const _mutedForeground = Color(0xFF71717A);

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

  ButtonStyle _buttonStyle({bool highlighted = false}) =>
      FilledButton.styleFrom(
        backgroundColor: highlighted ? _accent : _surface,
        foregroundColor: highlighted ? _background : _foreground,
        disabledBackgroundColor: _surface,
        disabledForegroundColor: _mutedForeground,
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        elevation: 0,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: highlighted ? Colors.transparent : _border),
        ),
      );

  Widget _button({
    required String label,
    required VoidCallback? onPressed,
    bool highlighted = false,
    IconData? icon,
  }) {
    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16), const SizedBox(width: 6)],
          Text(label),
        ],
      ),
    );
    return FilledButton(
      style: _buttonStyle(highlighted: highlighted),
      onPressed: onPressed,
      child: content,
    );
  }

  Widget _modeSelector(AppLocalizations l10n) => Row(
    children: [
      for (final mode in DriveMode.values) ...[
        if (mode != DriveMode.clock) const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            selected: _mode == mode,
            child: _button(
              label: switch (mode) {
                DriveMode.clock => l10n.driveModeClock,
                DriveMode.timer => l10n.driveModeTimer,
                DriveMode.stopwatch => l10n.driveModeStopwatch,
              },
              highlighted: _mode == mode,
              onPressed: () => _selectMode(mode),
            ),
          ),
        ),
      ],
    ],
  );

  Widget _display(AppLocalizations l10n) {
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
    return Column(
      children: [
        Text(label, style: const TextStyle(color: _muted, fontSize: 14)),
        const SizedBox(height: 12),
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
                  style: const TextStyle(
                    color: _foreground,
                    fontSize: 112,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    letterSpacing: -2,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(status, style: const TextStyle(color: _muted, fontSize: 13)),
      ],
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
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: _background,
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
            final content = Padding(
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
                                style: const TextStyle(
                                  color: _foreground,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.01,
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
    );
  }
}
