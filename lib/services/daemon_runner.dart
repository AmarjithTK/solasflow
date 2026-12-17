import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../controllers/speech_announcement_controller.dart';
import '../features/motivation/motivation_content.dart';
import '../features/motivation/services/quote_rotation_service.dart';
import '../models/app_settings.dart';
import '../models/timer_runtime.dart';
import 'audio_service.dart';
import 'daemon_state.dart';
import 'malayalam_tts_service.dart';
import 'speech_language_service.dart';
import 'speech_service.dart';
import 'timer_service.dart';
import 'voice_session_manager.dart';

/// Entrypoint for the headless Linux executor process started with `--daemon`.
///
/// The UI process is only a settings/display surface. This daemon owns the
/// clock schedule, speaking voice, ambient noise and persisted clock deadline.
Future<void> runSolasFlowDaemon() async {
  final runner = _SolasFlowDaemon();
  await runner.start();
  await Completer<void>().future;
}

class _DaemonHost implements SpeechAnnouncementHost {
  @override
  AppSettings settings;
  final Future<void> Function() onApplyAudioSettings;
  final Future<void> Function()? onSaveSettings;
  final Future<void> Function(DateTime? dueAt)? onPersistClockDeadline;

  TimerRuntime timerRuntimeState = TimerRuntime.idle();
  bool stopwatchRunningState = false;

  _DaemonHost({
    required this.settings,
    required this.onApplyAudioSettings,
    this.onSaveSettings,
    this.onPersistClockDeadline,
  });

  bool updateRuntimeActivity(TimerRuntime timer, bool stopwatchRunning) {
    final changed =
        timerRuntimeState.status != timer.status ||
        timerRuntimeState.endAtEpochMs != timer.endAtEpochMs ||
        stopwatchRunningState != stopwatchRunning;
    timerRuntimeState = timer;
    stopwatchRunningState = stopwatchRunning;
    return changed;
  }

  @override
  bool mounted = true;

  @override
  bool get desktopHidden => true;

  @override
  AppLifecycleState? get lifecycleState => AppLifecycleState.resumed;

  @override
  bool get stopwatchRunning => stopwatchRunningState;

  @override
  TimerRuntime get timerRuntime => timerRuntimeState;

  @override
  int get goalReminderNextIndex => settings.goalReminderNextIndex;

  @override
  void setSpeechActive(bool active) {
    debugPrint('[DAEMON] speechActive=$active');
  }

  @override
  void setVoices(List<Map<dynamic, dynamic>> value) {}

  @override
  void setGoalReminderNextIndex(int index) {
    settings = settings.copyWith(goalReminderNextIndex: index);
  }

  @override
  void saveSettings() => unawaited(onSaveSettings?.call());

  @override
  void stopMobileRingtone() {}

  @override
  Future<void> applyAudioSettings() => onApplyAudioSettings();

  @override
  Future<void> updateSpeechMaster(bool enabled) async {
    settings = settings.copyWith(speechMasterOn: enabled);
  }

  @override
  void notifyDesktop(String title, String message) {
    // The daemon speaks directly; it should not spawn desktop notifications.
  }

  @override
  void persistClockDeadline(DateTime? dueAt) {
    final persist = onPersistClockDeadline;
    if (persist == null) return;
    unawaited(
      persist(dueAt).catchError((Object error, StackTrace stackTrace) {
        debugPrint('[DAEMON][ERROR] Persist clock deadline failed: $error');
      }),
    );
  }

  @override
  void reconcileSpeechForeground() {}

  @override
  String nextQuoteForCategory(String category) =>
      _quoteResolver?.call(category) ??
      'Stay steady and use this moment well.';

  String Function(String category)? _quoteResolver;

  set quoteResolver(String Function(String category)? resolver) =>
      _quoteResolver = resolver;
}

class _SolasFlowDaemon {
  static const MethodChannel _desktopChannel = MethodChannel(
    'com.atherpulse.solasflow/desktop',
  );

  final SpeechService _speechService = SpeechService();
  final AudioService _audioService = AudioService();
  final SpeechLanguageService _speechLanguage = SpeechLanguageService();
  final MalayalamTtsService _malayalam = MalayalamTtsService();
  final TimerService _timerService = TimerService();
  final VoiceSessionManager _voiceSession = VoiceSessionManager();
  final QuoteRotationService _quoteRotation = QuoteRotationService(
    persist: false,
  );

  late final _DaemonHost _host;
  late final SpeechAnnouncementController _controller;
  Timer? _pollTimer;
  AppSettings? _lastSettings;
  String _lastSettingsRaw = '';
  String _scheduleSignature = '';
  bool _executorActive = false;
  bool _shuttingDown = false;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await SolasDaemonState.writePid();
    debugPrint('[DAEMON] Starting Solas Flow executor pid=$pid');

    _desktopChannel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'quitRequested':
          unawaited(_shutdown(quitNative: true));
          return true;
        case 'visibilityChanged':
          return null;
        default:
          return null;
      }
    });

    final initialSettings = _loadSettingsFromPrefs();
    _lastSettingsRaw = _settingsRawSignature();
    _host = _DaemonHost(
      settings: initialSettings,
      onApplyAudioSettings: _applyAudioSettings,
      onSaveSettings: _persistGoalState,
      onPersistClockDeadline: _persistClockDeadline,
    );
    final initialRuntime = _loadRuntimeActivity();
    _host.updateRuntimeActivity(initialRuntime.$1, initialRuntime.$2);
    _host.quoteResolver = _resolveQuote;
    _controller = SpeechAnnouncementController(
      host: _host,
      speechService: _speechService,
      audioService: _audioService,
      voiceSessionManager: _voiceSession,
      speechLanguageService: _speechLanguage,
      malayalamTtsService: _malayalam,
      timerService: _timerService,
    );
    _applyVoices(initialSettings);

    try {
      await _quoteRotation.load();
      await _malayalam.loadQuoteCatalog();
    } catch (error) {
      debugPrint('[DAEMON][ERROR] Quote catalog unavailable: $error');
    }
    try {
      await _audioService.init();
    } catch (error) {
      debugPrint('[DAEMON][ERROR] Audio init failed: $error');
    }

    _lastSettings = initialSettings;
    _executorActive = _isExecutorActive(initialSettings);
    _scheduleSignature = _signature(initialSettings);
    if (_executorActive) {
      final savedDeadline = _loadClockDeadline();
      if (savedDeadline != null && savedDeadline.isAfter(DateTime.now())) {
        _controller.restoreClockDeadline(savedDeadline);
      } else {
        _controller.startClock();
      }
      unawaited(_warmSpeech());
    } else {
      _controller.stopClock();
    }
    await _applyAudioSettings();
    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => unawaited(_pollSettings()),
    );
    _watchSignals();
    debugPrint(
      '[DAEMON] Ready executorActive=$_executorActive '
      'clockOn=${initialSettings.clockOn} '
      'master=${initialSettings.speechMasterOn}',
    );
  }

  String _settingsRawSignature() {
    final raw = SolasDaemonState.readPreferencesRaw();
    return [
      raw['flutter.SettingsSnapshotV9'] ?? '',
      raw['flutter.SpeechMasterTaskOverride'] ?? '',
      raw['flutter.TimerRuntimeV1'] ?? '',
      raw['flutter.StopwatchRuntimeV1'] ?? '',
    ].join('|');
  }

  (TimerRuntime, bool) _loadRuntimeActivity([
    Map<String, dynamic>? rawPrefs,
  ]) {
    final raw = rawPrefs ?? SolasDaemonState.readPreferencesRaw();
    var timer = TimerRuntime.idle();
    final encodedTimer = raw['flutter.TimerRuntimeV1'];
    if (encodedTimer is String) {
      try {
        final decoded = jsonDecode(encodedTimer);
        if (decoded is Map<String, dynamic>) {
          timer = TimerRuntime.fromJson(decoded);
        }
      } catch (error) {
        debugPrint('[DAEMON] Ignoring corrupt timer runtime: $error');
      }
    }
    var stopwatchRunning = false;
    final encodedStopwatch = raw['flutter.StopwatchRuntimeV1'];
    if (encodedStopwatch is String) {
      try {
        final decoded = jsonDecode(encodedStopwatch);
        if (decoded is Map<String, dynamic>) {
          stopwatchRunning = StopwatchRuntime.fromJson(decoded).isRunning;
        }
      } catch (error) {
        debugPrint('[DAEMON] Ignoring corrupt stopwatch runtime: $error');
      }
    }
    return (timer, stopwatchRunning);
  }

  AppSettings _loadSettingsFromPrefs() {
    final raw = SolasDaemonState.readPreferencesRaw();
    AppSettings settings = AppSettings.defaults();
    final encoded = raw['flutter.SettingsSnapshotV9'];
    if (encoded is String) {
      try {
        final decoded = jsonDecode(encoded);
        if (decoded is Map<String, dynamic>) {
          settings = AppSettings.fromJson(decoded);
        }
      } catch (error) {
        debugPrint('[DAEMON][ERROR] Ignoring corrupt settings snapshot: $error');
      }
    }
    final override = raw['flutter.SpeechMasterTaskOverride'];
    if (override is bool) {
      settings = settings.copyWith(speechMasterOn: override);
    }
    return settings.normalized();
  }

  DateTime? _loadClockDeadline() {
    final raw = SolasDaemonState.readPreferencesRaw();
    final value = raw['flutter.ClockNextAtEpochMsV1'];
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    return null;
  }

  Future<void> _persistClockDeadline(DateTime? dueAt) {
    return SolasDaemonState.updatePreferences({
      'flutter.ClockNextAtEpochMsV1': dueAt?.millisecondsSinceEpoch,
    });
  }

  bool _isExecutorActive(AppSettings s) =>
      s.clockOn && s.speechMasterOn;

  String _signature(AppSettings s) => [
    s.clockOn,
    s.speechMasterOn,
    s.clockIntervalMins,
    s.clockSpeakRepeatCount,
    s.motivationOn,
    s.motivationCategory,
    s.motivationDelaySeconds,
    s.voiceListMode,
    s.favoriteVoiceName,
    s.favoriteVoiceLocale,
    s.speechEngineMode,
    s.muteSpeechAfterMidnight,
    s.nightMuteMode,
    s.sleepStartMinutes,
    s.sleepEndMinutes,
  ].join('|');

  void _applyVoices(AppSettings settings) {
    _speechLanguage.setLanguage(settings.voiceListMode);
    _speechLanguage.allVoices = _speechService.desktopVoices();
    _controller.voices = _speechService.desktopVoices();
  }

  String _resolveQuote(String category) {
    final preferred = _controller.getPreferredVoice();
    final isMalayalam = _voiceSession.isMalayalamActive(
      isMalayalamResolver: (value) =>
          _malayalam.isMalayalamMode(
            voiceListMode: _speechLanguage.language,
            preferredVoice: value,
          ),
      preferredVoice: preferred,
    );
    if (isMalayalam) {
      return _quoteRotation.nextQuoteForList(
        key: 'malayalam:$category',
        quotes: _malayalam.quotesForCategory(category),
        fallbackQuote: _malayalam.defaultQuote(),
      );
    }
    return _quoteRotation.nextQuoteFromMap(
      category: category,
      quotesByCategory: quotesByCategory,
      fallbackCategory: 'General',
      fallbackQuote: 'Stay steady and use this moment well.',
      rotationScope: 'english',
    );
  }

  Future<void> _persistGoalState() async {
    // Goal reminder state is owned by the UI settings document; the daemon
    // does not mutate the snapshot while running.
  }

  Future<void> _warmSpeech() async {
    if (!_executorActive) return;
    final preferred = _controller.getPreferredVoice();
    final malayalam = _voiceSession.isMalayalamActive(
      isMalayalamResolver: (value) =>
          _malayalam.isMalayalamMode(
            voiceListMode: _speechLanguage.language,
            preferredVoice: value,
          ),
      preferredVoice: preferred,
    );
    if (_speechService.normalizeSpeechEngineMode(
          _host.settings.speechEngineMode,
        ) !=
        'system_only') {
      try {
        await _speechService.warmDesktopSpeech(
          useMalayalamNuance: malayalam,
        );
      } catch (error) {
        debugPrint('[DAEMON] Speech warmup skipped: $error');
      }
    }
  }

  Future<void> _applyAudioSettings() async {
    if (!_executorActive) {
      await _audioService.stopBackground();
      return;
    }
    final settings = _host.settings;
    if (!settings.clockNoiseOn || _controller.isAudioMuted) {
      await _audioService.stopBackground();
      return;
    }
    await _audioService.applyBackground(
      shouldPlay: true,
      assetPath: settings.soundChosen,
      volume: settings.noiseVolume,
    );
  }

  Future<void> _pollSettings() async {
    if (_shuttingDown || !_started) return;
    final rawSignature = _settingsRawSignature();
    if (rawSignature == _lastSettingsRaw) return;
    _lastSettingsRaw = rawSignature;
    AppSettings next;
    try {
      next = _loadSettingsFromPrefs();
    } catch (error) {
      debugPrint('[DAEMON][ERROR] Settings reload failed: $error');
      return;
    }
    final previous = _lastSettings;
    _lastSettings = next;
    _host.settings = next;
    final runtimeActivity = _loadRuntimeActivity();
    final runtimeChanged = _host.updateRuntimeActivity(
      runtimeActivity.$1,
      runtimeActivity.$2,
    );
    final voiceChanged = previous == null ||
        previous.voiceListMode != next.voiceListMode ||
        previous.favoriteVoiceName != next.favoriteVoiceName ||
        previous.favoriteVoiceLocale != next.favoriteVoiceLocale;
    if (voiceChanged) {
      _updateLanguageAndVoices(next);
    }

    final wasActive = _executorActive;
    final nowActive = _isExecutorActive(next);
    final nextSignature = _signature(next);
    _executorActive = nowActive;

    if (!nowActive) {
      final hadSchedule =
          wasActive || _controller.clockTimer != null || _started;
      if (hadSchedule) {
        _controller.stopClock();
        _controller.removeClockTimeAnnouncements();
        _controller.cancelPendingSpeech();
        await _stopSpeechNow();
      }
      _scheduleSignature = nextSignature;
      await _applyAudioSettings();
      debugPrint(
        '[DAEMON] Idle (clockOn=${next.clockOn} '
        'master=${next.speechMasterOn})',
      );
      return;
    }

    final scheduleChanged =
        !wasActive || nextSignature != _scheduleSignature;
    if (scheduleChanged) {
      _scheduleSignature = nextSignature;
      _controller.stopClock();
      _controller.startClock();
      unawaited(_warmSpeech());
      debugPrint(
        '[DAEMON] Rescheduled clock every ${next.clockIntervalMins}m '
        '(quotes=${next.motivationOn})',
      );
    }
    if (runtimeChanged) {
      debugPrint(
        '[DAEMON] Runtime activity timer=${runtimeActivity.$1.status.name} '
        'stopwatch=${runtimeActivity.$2}',
      );
      _controller.notifyTimerOrStopwatchActivityChanged();
    }
    await _applyAudioSettings();
  }

  void _updateLanguageAndVoices(AppSettings settings) {
    _speechLanguage.setLanguage(settings.voiceListMode);
    _speechLanguage.allVoices = _speechService.desktopVoices();
    _controller.voices = _speechService.desktopVoices();
    _voiceSession.resetSession();
  }

  Future<void> _stopSpeechNow() async {
    try {
      await _controller.stopTts();
    } catch (error) {
      debugPrint('[DAEMON] Stop speech failed: $error');
    }
  }

  void _watchSignals() {
    for (final signal in [ProcessSignal.sigterm, ProcessSignal.sigint]) {
      signal.watch().listen((_) {
        unawaited(
          _shutdown(quitNative: false).then((_) => exit(0)),
        );
      });
    }
  }

  Future<void> _shutdown({required bool quitNative}) async {
    if (_shuttingDown) return;
    _shuttingDown = true;
    _pollTimer?.cancel();
    debugPrint('[DAEMON] Shutting down');
    try {
      await _controller.shutdown();
      await _audioService.stopBackground();
      await _speechService.disposeDesktopSpeech();
      await _audioService.dispose();
    } catch (error) {
      debugPrint('[DAEMON][ERROR] Shutdown cleanup failed: $error');
    }
    await SolasDaemonState.clearPid();
    if (quitNative) {
      try {
        await _desktopChannel.invokeMethod<void>('quit');
      } catch (_) {
        exit(0);
      }
    } else {
      exit(0);
    }
  }
}
