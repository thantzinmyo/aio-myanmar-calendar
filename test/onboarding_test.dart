import 'package:aio_myanmar_calendar/main.dart';
import 'package:aio_myanmar_calendar/screens/onboarding_screen.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppSettings> _settings(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final s = AppSettings();
  await s.load();
  return s;
}

Future<void> _pumpApp(WidgetTester tester, AppSettings settings) async {
  // Tall test surface: every onboarding step is a long scrollable list,
  // and the buttons at its bottom sit below the fold of the default
  // 800x600 viewport (ensureVisible alone did not bring them into the
  // hit-test area in this Flutter version). A 1600px-tall surface makes
  // the whole step hittable without scrolling.
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ChangeNotifierProvider<AppSettings>.value(
      value: settings,
      child: const AioMyanmarCalendarApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

/// The Continue button sits at the bottom of a scrollable onboarding
/// list, so it is below the fold in the default test viewport — scroll
/// it into view before tapping, or the tap lands on nothing.
Future<void> _tapContinue(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('onboarding_continue')));
  await tester.tap(find.byKey(const Key('onboarding_continue')));
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboarding shows when onboarded=false (language step)',
      (tester) async {
    final settings = await _settings({});
    expect(settings.onboarded, isFalse);
    await _pumpApp(tester, settings);

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
    // Default app language is Myanmar, so the step indicator is Burmese.
    expect(find.text('အဆင့် 1 / 4'), findsOneWidget);
    expect(find.byKey(const Key('app_lang_my')), findsOneWidget);
    expect(find.byKey(const Key('app_lang_en')), findsOneWidget);
    expect(find.byKey(const Key('cal_lang_my')), findsOneWidget);
    expect(find.byKey(const Key('cal_lang_en')), findsOneWidget);
    expect(find.byKey(const Key('cal_lang_zawgyi')), findsOneWidget);
    expect(find.byKey(const Key('onboarding_continue')), findsOneWidget);
  });

  testWidgets('Continue advances steps', (tester) async {
    final settings = await _settings({});
    await _pumpApp(tester, settings);

    await _tapContinue(tester);
    expect(find.text('အဆင့် 2 / 4'), findsOneWidget);

    await _tapContinue(tester);
    expect(find.text('အဆင့် 3 / 4'), findsOneWidget);

    await _tapContinue(tester);
    expect(find.text('အဆင့် 4 / 4'), findsOneWidget);
  });

  testWidgets('language, theme and privacy choices persist to AppSettings',
      (tester) async {
    final settings = await _settings({});
    await _pumpApp(tester, settings);

    // Privacy toggles are OFF by default.
    expect(settings.usageStats, isFalse);
    expect(settings.crashReports, isFalse);

    // Step 1: pick English app language + Zawgyi calendar language.
    await tester.tap(find.byKey(const Key('app_lang_en')));
    await tester.pump();
    expect(settings.appLanguage, 'en');
    await tester.tap(find.byKey(const Key('cal_lang_zawgyi')));
    await tester.pump();
    expect(settings.calendarLanguage, 'zawgyi');

    await _tapContinue(tester);
    expect(find.text('Step 2 of 4'), findsOneWidget);

    // Step 2: Dark mode + AIO Gold theme.
    await tester.tap(find.text('Dark'));
    await tester.pump();
    expect(settings.themeMode, 'dark');
    await tester.ensureVisible(
      find.byKey(const Key('onboarding_theme_aio_gold')),
    );
    await tester.tap(find.byKey(const Key('onboarding_theme_aio_gold')));
    await tester.pump();
    expect(settings.themeId, 'aio_gold');

    await _tapContinue(tester);
    expect(find.text('Step 3 of 4'), findsOneWidget);

    // Step 3: turn usage stats on, leave crash reports off.
    await _tapKey(tester, const Key('usage_stats_switch'));
    await tester.pump();
    expect(settings.usageStats, isTrue);
    expect(settings.crashReports, isFalse);

    // Persisted values survive a fresh load.
    final reloaded = AppSettings();
    await reloaded.load();
    expect(reloaded.appLanguage, 'en');
    expect(reloaded.calendarLanguage, 'zawgyi');
    expect(reloaded.themeMode, 'dark');
    expect(reloaded.themeId, 'aio_gold');
    expect(reloaded.usageStats, isTrue);
    expect(reloaded.crashReports, isFalse);
  });

  testWidgets(
      'reminders "Not now" completes without requesting permission',
      (tester) async {
    final settings = await _settings({});
    await _pumpApp(tester, settings);

    // Walk to step 4 with Continue.
    for (var i = 0; i < 3; i++) {
      await _tapContinue(tester);
    }
    expect(find.byKey(const Key('onboarding_not_now')), findsOneWidget);
    expect(find.byKey(const Key('onboarding_allow_notifications')),
        findsOneWidget);

    await _tapKey(tester, const Key('onboarding_not_now'));

    // Reached the summary; notifications were declined, no permission
    // prompt was (or could have been) requested on this path.
    expect(settings.notificationsEnabled, isFalse);
    expect(find.byKey(const Key('onboarding_start')), findsOneWidget);
  });

  testWidgets('Start sets onboarded=true and shows MainShell', (tester) async {
    final settings = await _settings({});
    await _pumpApp(tester, settings);

    // Walk through: 3x Continue, Not now, Start.
    for (var i = 0; i < 3; i++) {
      await _tapContinue(tester);
    }
    await _tapKey(tester, const Key('onboarding_not_now'));
    await _tapKey(tester, const Key('onboarding_start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(settings.onboarded, isTrue);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('when onboarded=true the MainShell shows instead',
      (tester) async {
    final settings = await _settings({'onboarded': true});
    expect(settings.onboarded, isTrue);
    await _pumpApp(tester, settings);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  testWidgets('tab screens show the app icon in the AppBar', (tester) async {
    final settings = await _settings({'onboarded': true});
    await _pumpApp(tester, settings);
    await tester.pump(const Duration(milliseconds: 300));

    // Home is the first MainShell tab.
    expect(find.byType(AppBarIcon), findsWidgets);
  });
}
