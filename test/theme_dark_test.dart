import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:solasflow/l10n/app_localizations.dart';

import 'package:solasflow/theme/app_colors.dart';
import 'package:solasflow/widgets/fullscreen_focus_view.dart';
import 'package:solasflow/widgets/lumen_backdrop.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  test('dark tokens use real dark surfaces with light text', () {
    expect(AppColors.dark.background, isNot(AppColors.light.background));
    expect(AppColors.dark.background.computeLuminance(), lessThan(0.05));
    expect(AppColors.dark.surface.computeLuminance(), lessThan(0.08));
    expect(AppColors.dark.surface, isNot(AppColors.light.surface));
    expect(AppColors.dark.textPrimary.computeLuminance(), greaterThan(0.7));
    expect(AppColors.dark.textSecondary.computeLuminance(), greaterThan(0.4));
    expect(AppColors.dark.accent, isNot(AppColors.light.accent));
  });

  testWidgets('fullscreen dark toggle works independently of app theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final modeUpdates = ValueNotifier(FullscreenFocusMode.clock);
    addTearDown(modeUpdates.dispose);

    // Deliberately wrap in the light app theme: the fullscreen toggle must
    // still render its own dark surface and dark backdrop.
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FullscreenFocusView(
          initialMode: FullscreenFocusMode.clock,
          modeUpdates: modeUpdates,
          initialDarkTheme: true,
          initialDimBrightness: false,
          initialForceLandscape: false,
          startImmersive: true,
          clockTextBuilder: () => '10:24',
          timerTextBuilder: () => '05:00',
          stopwatchTextBuilder: () => '00:00',
          isTimerRunningBuilder: () => false,
          isStopwatchRunningBuilder: () => false,
        ),
      ),
    );
    await tester.pump();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, AppColors.fullscreenDark.background);
    expect(AppColors.fullscreenDark.background, const Color(0xFF000000));
    expect(
      AppColors.fullscreenDark.accent.computeLuminance(),
      lessThan(0.9),
    );
    final darkBackdrop = tester.widget<ColoredBox>(
      find.byKey(const ValueKey('fullscreen-dark-backdrop')),
    );
    expect(darkBackdrop.color, const Color(0xFF000000));
    expect(find.byType(LumenBackdrop), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
