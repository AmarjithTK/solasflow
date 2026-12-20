import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:solasflow/l10n/app_localizations.dart';
import 'package:solasflow/services/desktop_service.dart';
import 'package:solasflow/widgets/fullscreen_focus_view.dart';

const MethodChannel _desktopChannel = MethodChannel(
  'com.atherpulse.solasflow/desktop',
);

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;
  late Future<Object?> Function(MethodCall call) handler;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    handler = (call) async {
      switch (call.method) {
        case 'configure':
          return false;
        case 'ultraSmallMode':
          return true;
        default:
          return null;
      }
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_desktopChannel, (call) async {
          calls.add(call);
          return handler(call);
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_desktopChannel, null);
  });

  Future<void> pumpUntil(WidgetTester tester, bool Function() condition) async {
    for (var attempt = 0; attempt < 80 && !condition(); attempt++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Widget buildView({
    required DesktopService service,
    required ValueNotifier<FullscreenFocusMode> modeUpdates,
  }) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: FullscreenFocusView(
        initialMode: FullscreenFocusMode.clock,
        modeUpdates: modeUpdates,
        initialDarkTheme: true,
        initialDimBrightness: false,
        initialForceLandscape: false,
        startImmersive: true,
        desktopService: service,
        clockTextBuilder: () => '6:27:30 PM',
        timerTextBuilder: () => '05:00',
        stopwatchTextBuilder: () => '00:12.34',
        isTimerRunningBuilder: () => false,
        isStopwatchRunningBuilder: () => false,
      ),
    );
  }

  testWidgets(
    'ultra-small patch shows only the active value and restores the full view',
    (tester) async {
      final service = DesktopService();
      final modeUpdates = ValueNotifier(FullscreenFocusMode.clock);
      addTearDown(() {
        service.dispose();
        modeUpdates.dispose();
      });

      await tester.pumpWidget(
        buildView(service: service, modeUpdates: modeUpdates),
      );
      await tester.pump();
      expect(find.byIcon(Icons.picture_in_picture_alt_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.picture_in_picture_alt_rounded));
      await pumpUntil(
        tester,
        () => find.byIcon(Icons.open_in_full_rounded).evaluate().isNotEmpty,
      );

      expect(service.ultraSmallMode.value, isTrue);
      expect(find.byIcon(Icons.open_in_full_rounded), findsOneWidget);
      expect(find.byIcon(Icons.picture_in_picture_alt_rounded), findsNothing);
      expect(find.byType(Text), findsOneWidget);
      expect(find.text('6:27:30'), findsOneWidget);

      modeUpdates.value = FullscreenFocusMode.timer;
      await tester.pump(const Duration(milliseconds: 130));
      expect(find.byType(Text), findsOneWidget);
      expect(find.text('05:00'), findsOneWidget);

      modeUpdates.value = FullscreenFocusMode.moduleC;
      await tester.pump(const Duration(milliseconds: 130));
      expect(find.byType(Text), findsOneWidget);
      expect(find.text('00:12.34'), findsOneWidget);

      await tester.tap(find.text('00:12.34'));
      await pumpUntil(
        tester,
        () => calls.any((call) => call.method == 'beginMove'),
      );
      expect(calls.any((call) => call.method == 'beginMove'), isTrue);

      await tester.tap(find.byIcon(Icons.open_in_full_rounded));
      await pumpUntil(
        tester,
        () =>
            !service.ultraSmallMode.value &&
            find
                .byIcon(Icons.picture_in_picture_alt_rounded)
                .evaluate()
                .isNotEmpty,
      );

      expect(service.ultraSmallMode.value, isFalse);
      expect(find.byIcon(Icons.picture_in_picture_alt_rounded), findsOneWidget);
      expect(find.byIcon(Icons.open_in_full_rounded), findsNothing);
      expect(
        calls
            .where((call) => call.method == 'ultraSmallMode')
            .map((call) => call.arguments)
            .toList(),
        [true, false],
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
    skip: !Platform.isLinux && !Platform.isWindows,
  );

  testWidgets('disposing while compact requests the normal window back', (
    tester,
  ) async {
    final service = DesktopService();
    final modeUpdates = ValueNotifier(FullscreenFocusMode.clock);
    addTearDown(() {
      service.dispose();
      modeUpdates.dispose();
    });

    await tester.pumpWidget(
      buildView(service: service, modeUpdates: modeUpdates),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.picture_in_picture_alt_rounded));
    await pumpUntil(
      tester,
      () => find.byIcon(Icons.open_in_full_rounded).evaluate().isNotEmpty,
    );
    expect(service.ultraSmallMode.value, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpUntil(tester, () => !service.ultraSmallMode.value);

    expect(service.ultraSmallMode.value, isFalse);
    expect(
      calls
          .where((call) => call.method == 'ultraSmallMode')
          .map((call) => call.arguments)
          .toList(),
      [true, false],
    );
    await tester.pump();
  }, skip: !Platform.isLinux && !Platform.isWindows);

  testWidgets('external ultra-small exit restores the full view', (
    tester,
  ) async {
    final service = DesktopService();
    final modeUpdates = ValueNotifier(FullscreenFocusMode.clock);
    addTearDown(() {
      service.dispose();
      modeUpdates.dispose();
    });

    await tester.pumpWidget(
      buildView(service: service, modeUpdates: modeUpdates),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.picture_in_picture_alt_rounded));
    await pumpUntil(
      tester,
      () => find.byIcon(Icons.open_in_full_rounded).evaluate().isNotEmpty,
    );
    expect(service.ultraSmallMode.value, isTrue);

    // Simulate the native Android callback after the user expands PiP.
    service.ultraSmallMode.value = false;
    await pumpUntil(
      tester,
      () =>
          find.byIcon(Icons.picture_in_picture_alt_rounded).evaluate().isNotEmpty,
    );

    expect(find.byIcon(Icons.picture_in_picture_alt_rounded), findsOneWidget);
    expect(find.byIcon(Icons.open_in_full_rounded), findsNothing);
    expect(
      calls
          .where((call) => call.method == 'ultraSmallMode')
          .map((call) => call.arguments)
          .toList(),
      [true],
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }, skip: !Platform.isLinux && !Platform.isWindows);

  testWidgets('native rejection stays in the fullscreen view', (tester) async {
    handler = (call) async {
      if (call.method == 'configure') return false;
      if (call.method == 'ultraSmallMode') return false;
      return null;
    };
    final service = DesktopService();
    final modeUpdates = ValueNotifier(FullscreenFocusMode.clock);
    addTearDown(() {
      service.dispose();
      modeUpdates.dispose();
    });

    await tester.pumpWidget(
      buildView(service: service, modeUpdates: modeUpdates),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.picture_in_picture_alt_rounded));
    await pumpUntil(
      tester,
      () => calls.any((call) => call.method == 'ultraSmallMode'),
    );
    await tester.pump(const Duration(milliseconds: 50));

    expect(service.ultraSmallMode.value, isFalse);
    expect(find.byIcon(Icons.picture_in_picture_alt_rounded), findsOneWidget);
    expect(find.byIcon(Icons.open_in_full_rounded), findsNothing);
    expect(find.byType(Text), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }, skip: !Platform.isLinux && !Platform.isWindows);
}
