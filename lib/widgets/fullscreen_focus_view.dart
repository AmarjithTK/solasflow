import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import '../l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/app_settings.dart';
import '../services/desktop_service.dart';
import '../theme/app_colors.dart';
import 'lumen_backdrop.dart';

enum FullscreenFocusMode { clock, timer, moduleC }

class FullscreenFocusView extends StatefulWidget {
  final String Function() clockTextBuilder;
  final String Function() timerTextBuilder;
  final String Function() stopwatchTextBuilder;
  final bool Function() isTimerRunningBuilder;
  final bool Function() isStopwatchRunningBuilder;
  final FullscreenFocusMode initialMode;
  final ValueListenable<FullscreenFocusMode> modeUpdates;
  final bool initialDarkTheme;
  final bool initialDimBrightness;
  final bool initialForceLandscape;
  final bool initialShowClock;
  final double initialClockScale;
  final double initialDimBrightnessLevel;
  final bool startImmersive;
  final ValueChanged<bool>? onThemeChanged;
  final ValueChanged<bool>? onDimBrightnessChanged;
  final ValueChanged<bool>? onShowClockChanged;
  final ValueChanged<double>? onClockScaleChanged;
  // Timer controls
  final VoidCallback? onTimerStart;
  final VoidCallback? onTimerStop;
  final VoidCallback? onTimerReset;

  // Stopwatch controls
  final VoidCallback? onStopwatchStart;
  final VoidCallback? onStopwatchStop;
  final VoidCallback? onStopwatchReset;

  /// Optional window controller; enables the ultra-small toggle on desktop
  /// (Linux/Windows) and Android Picture-in-Picture.
  final DesktopService? desktopService;

  const FullscreenFocusView({
    super.key,
    required this.clockTextBuilder,
    required this.timerTextBuilder,
    required this.stopwatchTextBuilder,
    required this.isTimerRunningBuilder,
    required this.isStopwatchRunningBuilder,
    required this.initialMode,
    required this.modeUpdates,
    required this.initialDarkTheme,
    required this.initialDimBrightness,
    required this.initialForceLandscape,
    this.initialShowClock = false,
    this.initialClockScale = 1.0,
    this.initialDimBrightnessLevel = 0.08,
    this.startImmersive = false,
    this.onThemeChanged,
    this.onDimBrightnessChanged,
    this.onShowClockChanged,
    this.onClockScaleChanged,
    this.onTimerStart,
    this.onTimerStop,
    this.onTimerReset,
    this.onStopwatchStart,
    this.onStopwatchStop,
    this.onStopwatchReset,
    this.desktopService,
  });

  @override
  State<FullscreenFocusView> createState() => _FullscreenFocusViewState();
}

class _FullscreenFocusViewState extends State<FullscreenFocusView> {
  bool get _supportsScreenBrightness =>
      !kIsWeb && defaultTargetPlatform != TargetPlatform.linux;
  Timer? _tick;
  Timer? _controlsHideTimer;
  bool _alwaysOn = true;
  bool _darkTheme = true;
  bool _forceLandscape = false;
  bool _dimBrightness = false;
  double _dimBrightnessLevel = 0.08;
  bool _showClock = false;
  double _clockScale = 1.0;
  bool _showEntryHint = true;
  bool _showExitHint = true;
  FullscreenFocusMode _mode = FullscreenFocusMode.clock;
  bool _showControls = true;
  String _clockText = '';
  String _timerText = '00:00';
  String _stopwatchText = '00:00';
  bool _timerRunning = false;
  bool _stopwatchRunning = false;
  bool _ultraSmallMode = false;
  bool _ultraSmallBusy = false;

  bool get _supportsUltraSmall => widget.desktopService?.isSupported ?? false;
  Future<void> _platformEffectTail = Future<void>.value();

  void _enqueuePlatformEffect(Future<void> Function() effect) {
    _platformEffectTail = _platformEffectTail
        .catchError((Object error, StackTrace stackTrace) {
          debugPrint('Fullscreen platform effect predecessor failed: $error');
        })
        .then((_) => effect())
        .catchError((Object error, StackTrace stackTrace) {
          debugPrint('Fullscreen platform effect failed: $error');
        });
  }

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    widget.modeUpdates.addListener(_handleModeUpdate);
    widget.desktopService?.ultraSmallMode.addListener(
      _handleUltraSmallModeUpdate,
    );
    _darkTheme = widget.initialDarkTheme;
    _dimBrightness = widget.initialDimBrightness;
    _dimBrightnessLevel = widget.initialDimBrightnessLevel;
    _forceLandscape = widget.initialForceLandscape;
    _showClock = widget.initialShowClock;
    _clockScale = widget.initialClockScale;
    _showEntryHint = !widget.startImmersive;
    _showExitHint = !widget.startImmersive;

    _enqueuePlatformEffect(
      () => SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    _enqueuePlatformEffect(WakelockPlus.enable);
    _applyBrightness();
    _applyOrientation();
    if (_showControls) {
      _restartControlsHideTimer();
    }
    _refresh();
    _tick = Timer.periodic(const Duration(milliseconds: 120), (_) {
      _refresh();
    });

    if (!widget.startImmersive) {
      Timer(const Duration(seconds: 4), () {
        if (!mounted) return;
        setState(() {
          _showEntryHint = false;
        });
      });

      Timer(const Duration(seconds: 7), () {
        if (!mounted) return;
        setState(() {
          _showExitHint = false;
        });
      });
    }
  }

  void _handleModeUpdate() {
    final nextMode = widget.modeUpdates.value;
    if (!mounted || nextMode == _mode) return;
    setState(() => _mode = nextMode);
  }

  @override
  void didUpdateWidget(covariant FullscreenFocusView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.modeUpdates != widget.modeUpdates) {
      oldWidget.modeUpdates.removeListener(_handleModeUpdate);
      widget.modeUpdates.addListener(_handleModeUpdate);
      _handleModeUpdate();
    }
    if (oldWidget.desktopService != widget.desktopService) {
      oldWidget.desktopService?.ultraSmallMode.removeListener(
        _handleUltraSmallModeUpdate,
      );
      widget.desktopService?.ultraSmallMode.addListener(
        _handleUltraSmallModeUpdate,
      );
    }
  }

  void _applyUltraSmallState(bool active) {
    if (_ultraSmallMode == active) return;
    setState(() {
      _ultraSmallMode = active;
      if (!active) _showControls = true;
    });
    if (active) {
      _controlsHideTimer?.cancel();
    } else {
      _restartControlsHideTimer();
    }
    _syncUltraSmallPlatformEffects();
  }

  void _handleUltraSmallModeUpdate() {
    if (!mounted) return;
    final service = widget.desktopService;
    if (service == null) return;
    _applyUltraSmallState(service.ultraSmallMode.value);
  }

  void _syncUltraSmallPlatformEffects() {
    _applyBrightness();
    if (_ultraSmallMode) {
      _enqueuePlatformEffect(WakelockPlus.disable);
    } else {
      _enqueuePlatformEffect(
        () => SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
      );
      _applyOrientation();
      if (_alwaysOn) {
        _enqueuePlatformEffect(WakelockPlus.enable);
      }
    }
  }

  Future<void> _toggleUltraSmallMode() async {
    if (_ultraSmallBusy) return;
    final service = widget.desktopService;
    if (service == null || !service.isSupported) return;
    final target = !_ultraSmallMode;
    if (!_ultraSmallMode) _onControlInteraction();
    setState(() => _ultraSmallBusy = true);
    final applied = await service.setUltraSmallMode(target);
    if (!mounted) {
      // The native transition may have completed (or still be active) after
      // the route disappeared; always request a normal window in that case.
      unawaited(service.setUltraSmallMode(false));
      return;
    }
    if (!applied) {
      setState(() => _ultraSmallBusy = false);
      return;
    }
    setState(() => _ultraSmallBusy = false);
    _applyUltraSmallState(target);
  }

  void _restartControlsHideTimer() {
    _controlsHideTimer?.cancel();
    _controlsHideTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      setState(() {
        _showControls = false;
      });
    });
  }

  void _onScreenTap() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _restartControlsHideTimer();
    } else {
      _controlsHideTimer?.cancel();
    }
  }

  void _onControlInteraction() {
    if (!_showControls) {
      setState(() {
        _showControls = true;
      });
    }
    _restartControlsHideTimer();
  }

  void _applyOrientation() {
    final orientations = _forceLandscape
        ? <DeviceOrientation>[
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]
        : <DeviceOrientation>[];
    _enqueuePlatformEffect(
      () => SystemChrome.setPreferredOrientations(orientations),
    );
  }

  void _applyBrightness() {
    if (!_supportsScreenBrightness) return;
    final shouldDim = _dimBrightness && !_ultraSmallMode;
    final dimLevel = _dimBrightnessLevel;
    _enqueuePlatformEffect(() async {
      if (shouldDim) {
        await ScreenBrightness.instance.setApplicationScreenBrightness(
          dimLevel,
        );
      } else {
        await ScreenBrightness.instance.resetApplicationScreenBrightness();
      }
    });
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _clockText = widget.clockTextBuilder();
      _timerText = widget.timerTextBuilder();
      _stopwatchText = widget.stopwatchTextBuilder();
      _timerRunning = widget.isTimerRunningBuilder();
      _stopwatchRunning = widget.isStopwatchRunningBuilder();
    });
  }

  /// Strips AM/PM suffix from clock display
  String _stripClockSuffix(String value) {
    return value.replaceAll(RegExp(r'\s(AM|PM)$'), '');
  }

  void _cycleClockScale() {
    _onControlInteraction();
    final scales = AppSettings.fullscreenClockScaleOptions;
    var closestIndex = 0;
    var closestDistance = (scales.first - _clockScale).abs();
    for (var i = 1; i < scales.length; i++) {
      final distance = (scales[i] - _clockScale).abs();
      if (distance < closestDistance) {
        closestIndex = i;
        closestDistance = distance;
      }
    }
    final newScale = scales[(closestIndex + 1) % scales.length];
    setState(() => _clockScale = newScale);
    widget.onClockScaleChanged?.call(newScale);
  }

  (String, String) _splitTimer(String value) {
    final base = value.split('.').first;
    final parts = base.split(':');
    if (parts.length == 2) {
      return (parts[0], parts[1]);
    }
    if (parts.length == 3) {
      return ('${parts[0]}:${parts[1]}', parts[2]);
    }
    return ('00', '00');
  }

  Widget _buildTimerLikeDisplay(
    Color fg,
    Color surface,
    Color outline,
    Color shadow, {
    required String value,
  }) {
    final timerParts = _splitTimer(value);
    final mins = timerParts.$1;
    final secs = timerParts.$2;

    final timerWidget = FittedBox(
      fit: BoxFit.contain,
      alignment: Alignment.center,
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: GoogleFonts.plusJakartaSans(
            color: fg,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          children: [
            TextSpan(
              text: mins,
              style: const TextStyle(
                fontSize: 600,
                fontWeight: FontWeight.w800,
                letterSpacing: -4,
                height: 1,
              ),
            ),
            TextSpan(
              text: ':',
              style: TextStyle(
                fontSize: 480,
                fontWeight: FontWeight.w700,
                color: fg.withAlpha(130),
                height: 1,
              ),
            ),
            TextSpan(
              text: secs,
              style: const TextStyle(
                fontSize: 600,
                fontWeight: FontWeight.w800,
                letterSpacing: -4,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );

    if (!_showClock) {
      return Center(child: timerWidget);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cleanClockTime = _stripClockSuffix(_clockText).split('.').first;
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final isLandscape = w > h * 1.2;

        // Flex allocation between timer and clock based on _clockScale
        final clockFlex = (_clockScale * (isLandscape ? 2.5 : 3.0))
            .round()
            .clamp(2, 6);
        final timerFlex = (10 - clockFlex).clamp(4, 8);

        final clockWidget = GestureDetector(
          onTap: _cycleClockScale,
          child: AnimatedOpacity(
            opacity: _showControls ? 0.95 : 0.85,
            duration: const Duration(milliseconds: 300),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: (14 * _clockScale).clamp(8.0, 24.0),
                vertical: (6 * _clockScale).clamp(4.0, 12.0),
              ),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: outline, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: shadow.withValues(alpha: 0.24),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  cleanClockTime,
                  style: GoogleFonts.plusJakartaSans(
                    color: fg,
                    fontSize: 200,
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
        );

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              flex: timerFlex,
              child: Center(child: timerWidget),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: clockFlex,
              child: Center(child: clockWidget),
            ),
          ],
        );
      },
    );
  }

  Widget _buildClockDisplay(Color fg) {
    final mainTime = _stripClockSuffix(_clockText).split('.').first;

    return Center(
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.center,
        child: Text(
          mainTime,
          style: GoogleFonts.plusJakartaSans(
            color: fg,
            fontSize: 600,
            fontWeight: FontWeight.w800,
            height: 1,
            letterSpacing: -4,
          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }

  Widget _topToggleChip({
    required Color fg,
    required Color primary,
    required Color onPrimary,
    required Color surface,
    required Color outline,
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final bg = selected ? primary : surface;
    final contentFg = selected ? onPrimary : fg;
    final iconFg = selected ? onPrimary : primary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Center(
          child: Material(
            color: bg,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: selected ? Colors.transparent : outline,
                width: 1,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: iconFg, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: GoogleFonts.plusJakartaSans(
                        color: contentFg,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Start / Stop / Reset row shown at the bottom for Timer and Stopwatch.
  Widget _buildActionButtons(
    AppLocalizations l10n,
    Color fg,
    Color primary,
    Color onPrimary,
    Color surface,
    Color outline,
  ) {
    final bool isTimer = _mode == FullscreenFocusMode.timer;
    final bool running = isTimer ? _timerRunning : _stopwatchRunning;

    Widget actionBtn(
      String label,
      IconData icon,
      VoidCallback? onPressed, {
      bool isPrimary = false,
    }) {
      final btnFg = isPrimary ? onPrimary : fg;
      final bg = isPrimary ? primary : surface;
      return Expanded(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              if (isPrimary)
                BoxShadow(
                  color: primary.withValues(alpha: 0.24),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
            ],
          ),
          child: Material(
            color: bg,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isPrimary ? Colors.transparent : outline,
                width: 1,
              ),
            ),
            child: InkWell(
              onTap: onPressed == null
                  ? null
                  : () {
                      _onControlInteraction();
                      onPressed();
                    },
              child: SizedBox(
                height: 46,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: btnFg, size: 18),
                      const SizedBox(width: 6),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: GoogleFonts.plusJakartaSans(
                              color: btnFg,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          actionBtn(
            running ? l10n.focusViewStop : l10n.focusViewStart,
            running ? Icons.pause_rounded : Icons.play_arrow_rounded,
            running
                ? (isTimer ? widget.onTimerStop : widget.onStopwatchStop)
                : (isTimer ? widget.onTimerStart : widget.onStopwatchStart),
            isPrimary: true,
          ),
          const SizedBox(width: 10),
          actionBtn(
            l10n.focusViewReset,
            Icons.refresh_rounded,
            isTimer ? widget.onTimerReset : widget.onStopwatchReset,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    widget.modeUpdates.removeListener(_handleModeUpdate);
    widget.desktopService?.ultraSmallMode.removeListener(
      _handleUltraSmallModeUpdate,
    );
    _tick?.cancel();
    _controlsHideTimer?.cancel();
    if (_ultraSmallMode) {
      final service = widget.desktopService;
      if (service != null) {
        unawaited(service.setUltraSmallMode(false).catchError((_) => false));
      }
    }
    _enqueuePlatformEffect(() async {
      if (_alwaysOn) await WakelockPlus.disable();
      try {
        await ScreenBrightness.instance.resetApplicationScreenBrightness();
      } catch (_) {}
      await SystemChrome.setPreferredOrientations([]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    });
    super.dispose();
  }

  String _ultraSmallValue() {
    switch (_mode) {
      case FullscreenFocusMode.clock:
        return _stripClockSuffix(_clockText).split('.').first;
      case FullscreenFocusMode.timer:
        return _timerText;
      case FullscreenFocusMode.moduleC:
        return _stopwatchText;
    }
  }

  Widget _buildUltraSmall(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = _darkTheme ? AppColors.fullscreenDark : AppColors.light;
    final value = _ultraSmallValue().trim();
    return Scaffold(
      backgroundColor: c.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.surfaceBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 10, right: 3),
          child: Row(
            children: [
              Expanded(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown:
                      (widget.desktopService?.supportsNativeMove ?? false)
                      ? (_) {
                          final service = widget.desktopService;
                          if (service != null) {
                            unawaited(service.beginMove());
                          }
                        }
                      : null,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value.isEmpty ? '--:--' : value,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          color: c.textPrimary,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                          height: 1,
                        ).copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Semantics(
                button: true,
                label: l10n.focusViewRestoreFull,
                child: IconButton(
                  tooltip: l10n.focusViewRestoreFull,
                  onPressed: _ultraSmallBusy ? null : _toggleUltraSmallMode,
                  style: IconButton.styleFrom(
                    backgroundColor: c.accentLight,
                    foregroundColor: c.accent,
                    fixedSize: const Size(28, 28),
                    minimumSize: const Size(28, 28),
                    maximumSize: const Size(28, 28),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                      side: BorderSide(color: c.accentBorder),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_full_rounded, size: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_ultraSmallMode) {
      return _buildUltraSmall(context);
    }
    final l10n = AppLocalizations.of(context)!;
    // Fullscreen theme is controlled by its own persisted toggle and is
    // independent of the app-wide theme mode.
    final c = _darkTheme ? AppColors.fullscreenDark : AppColors.light;
    final bg = c.background;
    final fg = c.textPrimary;
    final surface = c.surface;
    final outline = c.surfaceBorder;
    final selectedBg = c.accentLight;
    final primary = c.accent;
    final onPrimary = c.primaryActionOn;
    final accentBorder = c.accentBorder;
    final shadow = c.shadow;

    final showActionButtons =
        _mode == FullscreenFocusMode.timer ||
        _mode == FullscreenFocusMode.moduleC;

    final content = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onScreenTap,
          onDoubleTap: () => Navigator.of(context).pop(),
          child: SafeArea(
            child: Stack(
              children: [
              Positioned.fill(
                child: Center(
                  child: AnimatedPadding(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    padding: EdgeInsets.fromLTRB(
                      4,
                      _showControls ? 60 : 4,
                      4,
                      _showControls ? (showActionButtons ? 78 : 16) : 4,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _showControls ? surface : Colors.transparent,
                          borderRadius: BorderRadius.circular(24),
                          border: _showControls
                              ? Border.all(color: outline, width: 1)
                              : null,
                          boxShadow: _showControls
                              ? [
                                  BoxShadow(
                                    color: shadow.withValues(
                                      alpha: _darkTheme ? 0.42 : 0.10,
                                    ),
                                    blurRadius: 32,
                                    offset: const Offset(0, 14),
                                  ),
                                  BoxShadow(
                                    color: shadow.withValues(
                                      alpha: _darkTheme ? 0.24 : 0.04,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: _showControls ? 22 : 4,
                            vertical: _showControls ? 24 : 4,
                          ),
                          child: _mode == FullscreenFocusMode.clock
                              ? _buildClockDisplay(fg)
                              : (_mode == FullscreenFocusMode.timer
                                    ? _buildTimerLikeDisplay(
                                        fg,
                                        surface,
                                        outline,
                                        shadow,
                                        value: _timerText,
                                      )
                                    : _buildTimerLikeDisplay(
                                        fg,
                                        surface,
                                        outline,
                                        shadow,
                                        value: _stopwatchText,
                                      )),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                ignoring: !_showControls,
                child: AnimatedOpacity(
                  opacity: _showControls ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: Column(
                    children: [
                      // ── Top bar: close + settings icons ─────────────────
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            IconButton.filledTonal(
                              tooltip: l10n.focusViewCloseFocusMode,
                              onPressed: () {
                                _onControlInteraction();
                                Navigator.of(context).pop();
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: selectedBg,
                                foregroundColor: primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  side: BorderSide(color: accentBorder),
                                ),
                                minimumSize: const Size(40, 40),
                                padding: const EdgeInsets.all(8),
                              ),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                reverse: Directionality.of(context) == TextDirection.ltr,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _topToggleChip(
                                      fg: fg,
                                      primary: primary,
                                      onPrimary: onPrimary,
                                      surface: surface,
                                      outline: outline,
                                      icon: Icons.lock_clock_rounded,
                                      label: l10n.focusViewAwake,
                                      selected: _alwaysOn,
                                      onTap: () {
                                        _onControlInteraction();
                                        final val = !_alwaysOn;
                                        setState(() => _alwaysOn = val);
                                        _enqueuePlatformEffect(
                                          val
                                              ? WakelockPlus.enable
                                              : WakelockPlus.disable,
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    _topToggleChip(
                                      fg: fg,
                                      primary: primary,
                                      onPrimary: onPrimary,
                                      surface: surface,
                                      outline: outline,
                                      icon: Icons.access_time_rounded,
                                      label: l10n.focusViewClock,
                                      selected: _showClock,
                                      onTap: () {
                                        _onControlInteraction();
                                        final val = !_showClock;
                                        setState(() => _showClock = val);
                                        widget.onShowClockChanged?.call(val);
                                      },
                                    ),
                                    if (_showClock) ...[
                                      const SizedBox(width: 6),
                                      _topToggleChip(
                                        fg: fg,
                                        primary: primary,
                                        onPrimary: onPrimary,
                                        surface: surface,
                                        outline: outline,
                                        icon: Icons.format_size_rounded,
                                        label:
                                            '${_clockScale.toStringAsFixed(1)}x',
                                        selected: true,
                                        onTap: _cycleClockScale,
                                      ),
                                    ],
                                    const SizedBox(width: 6),
                                    IconButton(
                                      tooltip: _darkTheme
                                          ? l10n.focusViewLightTheme
                                          : l10n.focusViewDarkTheme,
                                      onPressed: () async {
                                        _onControlInteraction();
                                        setState(
                                          () => _darkTheme = !_darkTheme,
                                        );
                                        widget.onThemeChanged?.call(_darkTheme);
                                      },
                                      style: IconButton.styleFrom(
                                        backgroundColor: selectedBg,
                                        foregroundColor: primary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          side: BorderSide(color: accentBorder),
                                        ),
                                        minimumSize: const Size(40, 40),
                                        padding: const EdgeInsets.all(8),
                                      ),
                                      icon: Icon(
                                        _darkTheme
                                            ? Icons.dark_mode_rounded
                                            : Icons.light_mode_rounded,
                                      ),
                                    ),
                                    if (_supportsScreenBrightness)
                                      IconButton(
                                        tooltip: _dimBrightness
                                            ? l10n.focusViewDisableDim
                                            : l10n.focusViewDimBrightness,
                                        onPressed: () {
                                          _onControlInteraction();
                                          setState(
                                            () => _dimBrightness =
                                                !_dimBrightness,
                                          );
                                          widget.onDimBrightnessChanged?.call(
                                            _dimBrightness,
                                          );
                                          _applyBrightness();
                                        },
                                        style: IconButton.styleFrom(
                                          backgroundColor: _dimBrightness
                                              ? primary
                                              : surface,
                                          foregroundColor: _dimBrightness
                                              ? onPrimary
                                              : fg,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            side: BorderSide(
                                              color: _dimBrightness
                                                  ? Colors.transparent
                                                  : outline,
                                            ),
                                          ),
                                          minimumSize: const Size(40, 40),
                                          padding: const EdgeInsets.all(8),
                                        ),
                                        icon: Icon(
                                          _dimBrightness
                                              ? Icons.brightness_2_rounded
                                              : Icons.brightness_6_rounded,
                                        ),
                                      ),
                                    IconButton(
                                      tooltip: _forceLandscape
                                          ? l10n.focusViewUnlockRotation
                                          : l10n.focusViewRotateHorizontal,
                                      onPressed: () {
                                        _onControlInteraction();
                                        setState(
                                          () => _forceLandscape =
                                              !_forceLandscape,
                                        );
                                        _applyOrientation();
                                      },
                                      style: IconButton.styleFrom(
                                        backgroundColor: _forceLandscape
                                            ? primary
                                            : surface,
                                        foregroundColor: _forceLandscape
                                            ? onPrimary
                                            : fg,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          side: BorderSide(
                                            color: _forceLandscape
                                                ? Colors.transparent
                                                : outline,
                                          ),
                                        ),
                                        minimumSize: const Size(40, 40),
                                        padding: const EdgeInsets.all(8),
                                      ),
                                      icon: Icon(
                                        _forceLandscape
                                            ? Icons
                                                  .stay_current_landscape_rounded
                                            : Icons.screen_rotation_alt_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_supportsUltraSmall) ...[
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: l10n.focusViewUltraSmall,
                                onPressed: _ultraSmallBusy
                                    ? null
                                    : _toggleUltraSmallMode,
                                style: IconButton.styleFrom(
                                  backgroundColor: surface,
                                  foregroundColor: fg,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(color: outline),
                                  ),
                                  minimumSize: const Size(40, 40),
                                  padding: const EdgeInsets.all(8),
                                ),
                                icon: const Icon(
                                  Icons.picture_in_picture_alt_rounded,
                                  size: 20,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const Spacer(),
                      // ── Start/Stop/Reset (Timer & Stopwatch modes) ────────
                      if (showActionButtons) ...[
                        _buildActionButtons(
                          l10n,
                          fg,
                          primary,
                          onPrimary,
                          surface,
                          outline,
                        ),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ),
              if (_showEntryHint && !_showControls)
                Positioned(
                  top: 14,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: selectedBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: accentBorder),
                        ),
                        child: Text(
                          l10n.focusViewFullscreenModeEntered,
                          style: GoogleFonts.plusJakartaSans(
                            color: primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_showExitHint && !_showControls)
                Positioned(
                  bottom: 20,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: selectedBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: accentBorder),
                        ),
                        child: Text(
                          l10n.focusViewDoubleTapToExit,
                          style: GoogleFonts.plusJakartaSans(
                            color: primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

    return Scaffold(
      backgroundColor: bg,
      body: _darkTheme
          ? ColoredBox(
              key: const ValueKey('fullscreen-dark-backdrop'),
              color: bg,
              child: content,
            )
          : LumenBackdrop(dark: false, child: content),
    );
  }
}
