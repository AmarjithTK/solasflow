import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:solasflow/controllers/speech_announcement_controller.dart';
import 'package:solasflow/models/app_settings.dart';
import 'package:solasflow/models/timer_runtime.dart';
import 'package:solasflow/services/audio_service.dart';
import 'package:solasflow/services/malayalam_tts_service.dart';
import 'package:solasflow/services/speech_language_service.dart';
import 'package:solasflow/services/speech_service.dart';
import 'package:solasflow/services/timer_service.dart';
import 'package:solasflow/services/voice_session_manager.dart';

class _FakeSpeechHost implements SpeechAnnouncementHost {
  @override
  AppSettings settings = AppSettings.defaults().copyWith(
    clockOn: true,
    speechMasterOn: false,
    clockIntervalMins: 5,
  );

  @override
  TimerRuntime timerRuntime = TimerRuntime.idle();

  @override
  bool stopwatchRunning = false;

  @override
  bool mounted = true;

  @override
  bool desktopHidden = false;

  @override
  AppLifecycleState? lifecycleState = AppLifecycleState.resumed;

  @override
  int goalReminderNextIndex = 0;

  final List<DateTime?> persistedDeadlines = [];

  void setTimerRunning(bool running) {
    timerRuntime = running
        ? TimerRuntime.running(
            durationSeconds: 300,
            remainingSeconds: 300,
            now: DateTime.now(),
            chainModeOn: false,
            chainPresetKey: 'Pomodoro 25-5x4',
            chainIndex: 0,
          )
        : TimerRuntime.idle();
  }

  @override
  void setSpeechActive(bool active) {}

  @override
  void setVoices(List<Map<dynamic, dynamic>> value) {}

  @override
  void setGoalReminderNextIndex(int index) {
    goalReminderNextIndex = index;
  }

  @override
  void saveSettings() {}

  @override
  void stopMobileRingtone() {}

  @override
  Future<void> applyAudioSettings() async {}

  @override
  Future<void> updateSpeechMaster(bool enabled) async {
    settings = settings.copyWith(speechMasterOn: enabled);
  }

  @override
  void notifyDesktop(String title, String message) {}

  @override
  void persistClockDeadline(DateTime? dueAt) {
    persistedDeadlines.add(dueAt);
  }

  @override
  void reconcileSpeechForeground() {}

  @override
  String nextQuoteForCategory(String category) => 'Stay steady.';
}

SpeechAnnouncementController _controllerFor(_FakeSpeechHost host) {
  return SpeechAnnouncementController(
    host: host,
    speechService: SpeechService(),
    audioService: AudioService(),
    voiceSessionManager: VoiceSessionManager(),
    speechLanguageService: SpeechLanguageService(),
    malayalamTtsService: MalayalamTtsService(),
    timerService: TimerService(),
  );
}

void main() {
  testWidgets('clock speech is deferred while timer is running and resumes after', (
    tester,
  ) async {
    final host = _FakeSpeechHost()..setTimerRunning(true);
    final controller = _controllerFor(host);

    controller.startClock();
    expect(controller.clockDeferred, isTrue);
    expect(controller.nextClockAt, isNull);
    expect(controller.clockTimer, isNull);

    host.setTimerRunning(false);
    controller.notifyTimerOrStopwatchActivityChanged();
    expect(controller.clockDeferred, isFalse);
    expect(controller.nextClockAt, isNotNull);
    expect(
      controller.nextClockAt!.difference(DateTime.now()),
      greaterThan(const Duration(minutes: 4)),
    );
    expect(controller.clockTimer, isNotNull);
    controller.dispose();
  });

  testWidgets('a due clock announcement is postponed while stopwatch runs', (
    tester,
  ) async {
    final host = _FakeSpeechHost();
    final controller = _controllerFor(host);

    controller.startClock();
    expect(controller.clockDeferred, isFalse);
    expect(controller.clockTimer, isNotNull);

    host.stopwatchRunning = true;
    await tester.pump(const Duration(minutes: 5));
    expect(controller.clockDeferred, isTrue);
    expect(controller.nextClockAt, isNull);
    expect(controller.clockTimer, isNull);

    host.stopwatchRunning = false;
    controller.notifyTimerOrStopwatchActivityChanged();
    expect(controller.clockDeferred, isFalse);
    expect(controller.nextClockAt, isNotNull);
    expect(controller.clockTimer, isNotNull);
    controller.dispose();
  });
}
