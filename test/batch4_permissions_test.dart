// Batch 4 tests (v1.4.1): permissions at app launch —
// PermissionService contract + PermissionOnboardingScreen flow +
// launch-gate wiring in main.dart. Everything runs through a fake
// platform seam (no real platform calls, no real GPS / dialogs).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/main.dart';
import 'package:aio_myanmar_calendar/screens/permission_onboarding_screen.dart';
import 'package:aio_myanmar_calendar/services/location_service.dart';
import 'package:aio_myanmar_calendar/services/permission_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';

/// Fake platform: every state is scripted, and the exact-alarm path
/// records whether the system-settings page was opened (it must be —
/// there is no runtime dialog for exact alarm).
class FakePermissionPlatform implements PermissionPlatform {
  FakePermissionPlatform({
    this.notificationsEnabled = false,
    this.canScheduleExact = false,
    this.location = LocationPermissionState.denied,
    this.locationRequestResult = LocationPermissionState.granted,
    this.notificationGrantOnRequest = false,
    this.exactAlarmGrantOnOpen = false,
  });

  /// What [areNotificationsEnabled] answers.
  bool notificationsEnabled;

  /// What [canScheduleExactNotifications] answers.
  bool canScheduleExact;

  /// What [checkLocationPermission] answers.
  LocationPermissionState location;

  /// What [requestLocationPermission] answers.
  LocationPermissionState locationRequestResult;

  /// When true, a notification request ends granted.
  bool notificationGrantOnRequest;

  /// When true, opening the exact-alarm settings page ends granted.
  bool exactAlarmGrantOnOpen;

  /// Set when the exact-alarm settings page was opened.
  bool exactAlarmSettingsOpened = false;

  /// Runtime notification requests made (drives denied ->
  /// permanentlyDenied in the service).
  int notificationRequests = 0;

  /// Runtime location requests made.
  int locationRequests = 0;

  /// Set when the app's system settings page was opened.
  bool appSettingsOpened = false;

  @override
  Future<bool> areNotificationsEnabled() async => notificationsEnabled;

  @override
  Future<bool> requestNotificationsPermission() async {
    notificationRequests++;
    if (notificationGrantOnRequest) notificationsEnabled = true;
    return notificationsEnabled;
  }

  @override
  Future<bool> canScheduleExactNotifications() async => canScheduleExact;

  @override
  Future<bool> requestExactAlarmsPermission() async {
    // The real implementation opens the system exact-alarm settings
    // page — that path, not a runtime request, is what this records.
    exactAlarmSettingsOpened = true;
    if (exactAlarmGrantOnOpen) canScheduleExact = true;
    return canScheduleExact;
  }

  @override
  Future<LocationPermissionState> checkLocationPermission() async =>
      location;

  @override
  Future<LocationPermissionState> requestLocationPermission() async {
    locationRequests++;
    location = locationRequestResult;
    return location;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened = true;
    return true;
  }
}

/// A service on a fake platform with the given mock prefs. The prefs
/// are set once, then shared by [AppSettings.load] and the service,
/// so widget tests see the same store the service stamps.
Future<PermissionService> _service(
  FakePermissionPlatform platform, {
  Map<String, Object> initialPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  return PermissionService(platform: platform, prefs: prefs);
}

/// Fresh settings + service on the same mock store.
Future<(AppSettings, PermissionService)> _setup(
  FakePermissionPlatform platform, {
  Map<String, Object> initialPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings();
  await settings.load();
  final service = PermissionService(platform: platform, prefs: prefs);
  return (settings, service);
}

Widget _wrap(Widget child, AppSettings settings) {
  final theme = settings.currentTheme;
  return ChangeNotifierProvider<AppSettings>.value(
    value: settings,
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: theme.primary),
        fontFamily: 'Padauk',
      ),
      home: Scaffold(body: child),
    ),
  );
}

/// Tall test surface (same pattern as batch3_test): the Continue
/// button sits at the bottom of the permission list, below the fold
/// of the default 800x600 viewport.
void _tallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('shouldShowOnboarding', () {
    test('is true on fresh install (empty prefs)', () async {
      final service = await _service(FakePermissionPlatform());
      expect(await service.shouldShowOnboarding(), isTrue);
    });

    test('is false after markOnboardingShown', () async {
      final service = await _service(FakePermissionPlatform());
      await service.markOnboardingShown();
      expect(await service.shouldShowOnboarding(), isFalse);
    });

    test('is true again when a permission was added since last shown',
        () async {
      final service = await _service(FakePermissionPlatform());
      await service.markOnboardingShown();
      expect(await service.shouldShowOnboarding(), isFalse);
      // Simulate an update that added a permission: the stored
      // shown set predates it (key owned by the service).
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('permission_onboarding_shown', [
        'notifications',
        'exactAlarm',
      ]);
      expect(await service.shouldShowOnboarding(), isTrue);
    });
  });

  group('checkStatuses reflects mocked states', () {
    test('all granted round-trips', () async {
      final service = await _service(
        FakePermissionPlatform(
          notificationsEnabled: true,
          canScheduleExact: true,
          location: LocationPermissionState.granted,
        ),
      );
      final statuses = await service.checkStatuses();
      expect(statuses[AppPermission.notifications], PermissionState.granted);
      expect(statuses[AppPermission.exactAlarm], PermissionState.granted);
      expect(statuses[AppPermission.location], PermissionState.granted);
    });

    test('all notAsked round-trips when nothing was ever asked', () async {
      final service = await _service(FakePermissionPlatform());
      final statuses = await service.checkStatuses();
      expect(statuses[AppPermission.notifications], PermissionState.notAsked);
      expect(statuses[AppPermission.exactAlarm], PermissionState.notAsked);
      expect(statuses[AppPermission.location], PermissionState.notAsked);
    });

    test('mixed states round-trip', () async {
      final service = await _service(
        FakePermissionPlatform(
          notificationsEnabled: true,
          canScheduleExact: false,
          location: LocationPermissionState.deniedForever,
        ),
      );
      final statuses = await service.checkStatuses();
      expect(statuses[AppPermission.notifications], PermissionState.granted);
      expect(statuses[AppPermission.exactAlarm], PermissionState.notAsked);
      expect(
        statuses[AppPermission.location],
        PermissionState.permanentlyDenied,
      );
    });

    test('two notification denials report permanentlyDenied', () async {
      final service = await _service(FakePermissionPlatform());
      expect(
        await service.requestPermission(AppPermission.notifications),
        PermissionState.denied,
      );
      expect(
        await service.requestPermission(AppPermission.notifications),
        PermissionState.permanentlyDenied,
      );
      final statuses = await service.checkStatuses();
      expect(
        statuses[AppPermission.notifications],
        PermissionState.permanentlyDenied,
      );
    });
  });

  group('requestPermission', () {
    test('notifications request grants when the fake grants', () async {
      final service = await _service(
        FakePermissionPlatform(notificationGrantOnRequest: true),
      );
      expect(
        await service.requestPermission(AppPermission.notifications),
        PermissionState.granted,
      );
    });

    test('exact alarm opens system settings, not a runtime request',
        () async {
      final platform = FakePermissionPlatform(exactAlarmGrantOnOpen: true);
      final service = await _service(platform);
      expect(
        await service.requestPermission(AppPermission.exactAlarm),
        PermissionState.granted,
      );
      // The settings page was opened (the only path for exact alarm).
      expect(platform.exactAlarmSettingsOpened, isTrue);
    });

    test('exact alarm denied when the user leaves it off in settings',
        () async {
      final platform = FakePermissionPlatform();
      final service = await _service(platform);
      expect(
        await service.requestPermission(AppPermission.exactAlarm),
        PermissionState.denied,
      );
      expect(platform.exactAlarmSettingsOpened, isTrue);
    });

    test('location request returns the fake result', () async {
      final platform = FakePermissionPlatform();
      final service = await _service(platform);
      expect(
        await service.requestPermission(AppPermission.location),
        PermissionState.granted,
      );
      expect(platform.locationRequests, 1);
    });

    test('location denied-forever reports permanentlyDenied', () async {
      final platform = FakePermissionPlatform(
        locationRequestResult: LocationPermissionState.deniedForever,
      );
      final service = await _service(platform);
      expect(
        await service.requestPermission(AppPermission.location),
        PermissionState.permanentlyDenied,
      );
    });

    test('openAppSettings delegates to the platform', () async {
      final platform = FakePermissionPlatform();
      final service = await _service(platform);
      await service.openAppSettings();
      expect(platform.appSettingsOpened, isTrue);
    });

    test('requestPermission notifies listeners', () async {
      final service = await _service(FakePermissionPlatform());
      var notified = false;
      service.addListener(() => notified = true);
      await service.requestPermission(AppPermission.location);
      expect(notified, isTrue);
    });
  });

  group('PermissionOnboardingScreen', () {
    testWidgets('all-denied still lets the user continue', (tester) async {
      _tallSurface(tester);
      // Every permission already asked once and denied.
      final (settings, service) = await _setup(
        FakePermissionPlatform(),
        initialPrefs: <String, Object>{
          'permission_notification_requests': 1,
          'permission_exact_alarm_asked': true,
          'permission_location_asked': true,
        },
      );
      var continued = false;
      await tester.pumpWidget(
        _wrap(
          PermissionOnboardingScreen(
            permissionService: service,
            onContinue: () => continued = true,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      // All three cards are present and show the denied state.
      expect(
        find.byKey(const Key('permission_card_notifications')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('permission_card_exactAlarm')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('permission_card_location')),
        findsOneWidget,
      );
      expect(find.text('ငြင်းပယ်ထားသည်'), findsNWidgets(3));

      // Continue always proceeds, even with everything denied.
      await tester.tap(find.byKey(const Key('permission_continue')));
      await tester.pumpAndSettle();
      expect(continued, isTrue);
      // …and the flow is stamped shown, so it will not re-appear.
      expect(await service.shouldShowOnboarding(), isFalse);
    });

    testWidgets('granted permissions show granted, with no grant button',
        (tester) async {
      final (settings, service) = await _setup(
        FakePermissionPlatform(
          notificationsEnabled: true,
          canScheduleExact: true,
          location: LocationPermissionState.granted,
        ),
      );
      await tester.pumpWidget(
        _wrap(
          PermissionOnboardingScreen(
            permissionService: service,
            onContinue: () {},
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ခွင့်ပြုပြီးသား'), findsNWidgets(3));
      expect(
        find.byKey(const Key('permission_grant_notifications')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('permission_grant_exactAlarm')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('permission_grant_location')),
        findsNothing,
      );
    });

    testWidgets(
        'permanently-denied permission shows Settings instead of asking again',
        (tester) async {
      _tallSurface(tester);
      final platform = FakePermissionPlatform(
        location: LocationPermissionState.deniedForever,
      );
      final (settings, service) = await _setup(platform);
      await tester.pumpWidget(
        _wrap(
          PermissionOnboardingScreen(
            permissionService: service,
            onContinue: () {},
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ပိတ်ထားသည်'), findsOneWidget);
      expect(
        find.byKey(const Key('permission_grant_location')),
        findsNothing,
      );
      final settingsButton = find.byKey(
        const Key('permission_settings_location'),
      );
      expect(settingsButton, findsOneWidget);
      await tester.tap(settingsButton);
      await tester.pumpAndSettle();
      expect(platform.appSettingsOpened, isTrue);
    });

    testWidgets('exact-alarm grant button opens system settings',
        (tester) async {
      _tallSurface(tester);
      final platform = FakePermissionPlatform();
      final (settings, service) = await _setup(platform);
      await tester.pumpWidget(
        _wrap(
          PermissionOnboardingScreen(
            permissionService: service,
            onContinue: () {},
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('permission_grant_exactAlarm')),
      );
      await tester.pumpAndSettle();
      expect(platform.exactAlarmSettingsOpened, isTrue);
    });
  });

  group('launch gate (main.dart)', () {
    testWidgets(
        'permission flow shows after onboarding, Continue enters the app',
        (tester) async {
      _tallSurface(tester);
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarded': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final settings = AppSettings();
      await settings.load();
      final service = PermissionService(
        platform: FakePermissionPlatform(),
        prefs: prefs,
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppSettings>.value(value: settings),
            ChangeNotifierProvider<PermissionService>.value(value: service),
          ],
          child: const AioMyanmarCalendarApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // Fresh install (never shown) → the permission flow appears
      // instead of the home screen.
      expect(find.byType(PermissionOnboardingScreen), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);

      await tester.tap(find.byKey(const Key('permission_continue')));
      // Plain pumps, not pumpAndSettle: MainShell's live clock ticks
      // every second, so settle would never finish.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // Continue enters the app, and the flow will not show again.
      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(PermissionOnboardingScreen), findsNothing);
      expect(await service.shouldShowOnboarding(), isFalse);
    });

    testWidgets('no permission service falls through to MainShell',
        (tester) async {
      // Tests pumping the app standalone provide no PermissionService
      // (as in batch3/onboarding tests): the gate must not block.
      final (settings, _) = await _setup(
        FakePermissionPlatform(),
        initialPrefs: <String, Object>{'onboarded': true},
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: const AioMyanmarCalendarApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(PermissionOnboardingScreen), findsNothing);
    });
  });
}
