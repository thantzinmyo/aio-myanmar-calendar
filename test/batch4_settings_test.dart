// Batch 4 tests: Home search bar removed (AppBar icon kept), Font +
// Reminders as dedicated screens, What's New / Open Source Licenses
// moved into About, Backup / Restore moved into Privacy & Data.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/screens/about_screen.dart';
import 'package:aio_myanmar_calendar/screens/font_screen.dart';
import 'package:aio_myanmar_calendar/screens/home_screen.dart';
import 'package:aio_myanmar_calendar/screens/permission_onboarding_screen.dart';
import 'package:aio_myanmar_calendar/screens/privacy_screen.dart';
import 'package:aio_myanmar_calendar/screens/reminders_screen.dart';
import 'package:aio_myanmar_calendar/screens/search_screen.dart';
import 'package:aio_myanmar_calendar/screens/settings_screen.dart';
import 'package:aio_myanmar_calendar/screens/whats_new_screen.dart';
import 'package:aio_myanmar_calendar/services/permission_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';

Future<AppSettings> _settings(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final s = AppSettings();
  await s.load();
  return s;
}

Widget _wrap(Widget child, AppSettings settings) {
  return ChangeNotifierProvider<AppSettings>.value(
    value: settings,
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber),
        fontFamily: 'Padauk',
      ),
      home: Scaffold(body: child),
    ),
  );
}

/// Tall test surface (same pattern as batch3_test): long screens have
/// their lower rows below the fold of the default 800x600 viewport.
void _tallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Fake PermissionService (Worker D contract): checkStatuses returns
/// the canned map, nothing touches the platform.
class _FakePermissionService extends PermissionService {
  _FakePermissionService(this._states);

  final Map<AppPermission, PermissionState> _states;

  @override
  Future<Map<AppPermission, PermissionState>> checkStatuses() async =>
      _states;
}

Widget _wrapWithPermissions(
  Widget child,
  AppSettings settings,
  PermissionService permissions,
) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppSettings>.value(value: settings),
      ChangeNotifierProvider<PermissionService>.value(value: permissions),
    ],
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber),
        fontFamily: 'Padauk',
      ),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('home search bar removed', () {
    testWidgets('no big search bar, AppBar search icon opens SearchScreen',
        (tester) async {
      final settings = await _settings({});
      await tester.pumpWidget(_wrap(const HomeScreen(), settings));
      await tester.pumpAndSettle();
      expect(find.text('Event, မှတ်စု, ကုသိုလ် ရှာပါ...'), findsNothing);
      expect(find.text('Search events, notes, merit...'), findsNothing);
      expect(find.byIcon(Icons.search), findsOneWidget);
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
    });
  });

  group('settings font row', () {
    testWidgets('Font row shows font + size and opens FontScreen',
        (tester) async {
      final settings = await _settings({});
      _tallSurface(tester);
      await tester.pumpWidget(_wrap(const SettingsScreen(), settings));
      await tester.pump();
      expect(find.text('ဖောင့်'), findsOneWidget);
      expect(find.text('Padauk | 100%'), findsOneWidget);
      // The inline font controls are gone from Settings.
      expect(find.text('စာလုံးအရွယ်အစား'), findsNothing);
      expect(find.byType(Slider), findsNothing);

      await tester.tap(find.text('ဖောင့်'));
      await tester.pumpAndSettle();
      expect(find.byType(FontScreen), findsOneWidget);
      expect(find.text('မြန်မာဖောင့်'), findsOneWidget);
      expect(find.text('စာလုံးအရွယ်အစား'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('သေး'), findsOneWidget);
      expect(find.text('ပုံမှန်'), findsOneWidget);
      expect(find.text('ကြီး'), findsOneWidget);
      expect(find.text('အကြီးဆုံး'), findsOneWidget);
      expect(find.text('ပြင်ဆင်နေပါတယ် | ကြည့်ရှုပါ'), findsOneWidget);
      expect(find.text('၁၃၈၈ တန်ဆောင်မုန်း လဆုတ် ၈ ရက်'), findsOneWidget);

      // The Large preset still drives the same setting.
      await tester.tap(find.text('ကြီး'));
      await tester.pump();
      expect(settings.fontScale, 1.15);
    });
  });

  group('settings reminders row', () {
    testWidgets('Reminders row opens RemindersScreen with 4 toggles',
        (tester) async {
      final settings = await _settings({});
      _tallSurface(tester);
      await tester.pumpWidget(_wrap(const SettingsScreen(), settings));
      await tester.pump();
      expect(find.text('သတိပေးချက်'), findsOneWidget);
      expect(find.text('သတိပေးချက်များ ဖွင့်ထားသည်'), findsOneWidget);
      // The inline reminder toggles are gone from Settings.
      expect(find.text('ပိတ်ရက် သတိပေးချက် (တစ်ရက်ကြို)'), findsNothing);
      expect(find.text('လပြည့် သတိပေးချက်'), findsNothing);

      await tester.tap(find.text('သတိပေးချက်'));
      await tester.pumpAndSettle();
      expect(find.byType(RemindersScreen), findsOneWidget);
      expect(find.byType(SwitchListTile), findsNWidgets(4));
      expect(find.text('သတိပေးချက်များ'), findsOneWidget);
      expect(find.text('ပိတ်ရက် သတိပေးချက် (တစ်ရက်ကြို)'), findsOneWidget);
      expect(find.text('ဥပုသ် သတိပေးချက် (တစ်ရက်ကြို)'), findsOneWidget);
      expect(find.text('လပြည့် သတိပေးချက်'), findsOneWidget);
      // Android permission explainer (hidden on web).
      expect(find.text('ခွင့်ပြုချက်'), findsOneWidget);

      // The master Notifications toggle still flips the setting
      // (it does not re-schedule, so it is safe to tap in tests).
      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pump();
      expect(settings.notificationsEnabled, isFalse);
    });
  });

  group('settings permissions row', () {
    testWidgets('shows granted count from PermissionService', (tester) async {
      final settings = await _settings({});
      final permissions = _FakePermissionService({
        AppPermission.notifications: PermissionState.granted,
        AppPermission.exactAlarm: PermissionState.denied,
        AppPermission.location: PermissionState.granted,
      });
      _tallSurface(tester);
      await tester.pumpWidget(
        _wrapWithPermissions(const SettingsScreen(), settings, permissions),
      );
      await tester.pumpAndSettle();
      expect(find.text('ခွင့်ပြုချက်များ'), findsOneWidget);
      expect(find.text('ခွင့်ပြုပြီး 2 / 3 ခု'), findsOneWidget);
    });

    testWidgets('all denied shows 0 of 3 granted', (tester) async {
      final settings = await _settings({});
      final permissions = _FakePermissionService({
        AppPermission.notifications: PermissionState.denied,
        AppPermission.exactAlarm: PermissionState.permanentlyDenied,
        AppPermission.location: PermissionState.notAsked,
      });
      _tallSurface(tester);
      await tester.pumpWidget(
        _wrapWithPermissions(const SettingsScreen(), settings, permissions),
      );
      await tester.pumpAndSettle();
      expect(find.text('ခွင့်ပြုပြီး 0 / 3 ခု'), findsOneWidget);
    });

    testWidgets('tapping the row opens the onboarding screen',
        (tester) async {
      final settings = await _settings({});
      final permissions = _FakePermissionService({
        AppPermission.notifications: PermissionState.granted,
        AppPermission.exactAlarm: PermissionState.granted,
        AppPermission.location: PermissionState.granted,
      });
      _tallSurface(tester);
      await tester.pumpWidget(
        _wrapWithPermissions(const SettingsScreen(), settings, permissions),
      );
      await tester.pumpAndSettle();
      expect(find.text('ခွင့်ပြုပြီး 3 / 3 ခု'), findsOneWidget);
      await tester.tap(find.text('ခွင့်ပြုချက်များ'));
      await tester.pumpAndSettle();
      expect(find.byType(PermissionOnboardingScreen), findsOneWidget);
    });

    testWidgets('row still renders without a PermissionService provider',
        (tester) async {
      final settings = await _settings({});
      _tallSurface(tester);
      await tester.pumpWidget(_wrap(const SettingsScreen(), settings));
      await tester.pump();
      expect(find.text('ခွင့်ပြုချက်များ'), findsOneWidget);
      expect(find.text('တို့ပြီး စစ်ဆေးရန်'), findsOneWidget);
    });
  });

  group('about holds whats new + licenses', () {
    testWidgets("What's New and Licenses entries navigate", (tester) async {
      final settings = await _settings({});
      _tallSurface(tester);
      await tester.pumpWidget(_wrap(const AboutScreen(), settings));
      await tester.pumpAndSettle();
      expect(find.text("What's New"), findsOneWidget);
      expect(find.text('Open Source Licenses'), findsOneWidget);

      await tester.tap(find.text("What's New"));
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Source Licenses'));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
    });
  });

  group('privacy holds backup + restore', () {
    testWidgets('PrivacyScreen contains Back up + Restore actions',
        (tester) async {
      final settings = await _settings({});
      await tester.pumpWidget(_wrap(const PrivacyScreen(), settings));
      await tester.pumpAndSettle();
      expect(find.text('Backup ထုတ်ရန်'), findsOneWidget);
      expect(find.text('Backup ပြန်သွင်းရန်'), findsOneWidget);
      // Existing content is untouched.
      expect(find.text('ဒေတာ အားလုံး ဖျက်ရန်'), findsOneWidget);
      expect(find.text('အသုံးပြုမှု စာရင်း'), findsOneWidget);
    });
  });

  group('settings others cleaned up', () {
    testWidgets('moved rows are gone from Settings OTHERS', (tester) async {
      final settings = await _settings({});
      _tallSurface(tester);
      await tester.pumpWidget(_wrap(const SettingsScreen(), settings));
      await tester.pump();
      expect(find.text("What's New"), findsNothing);
      expect(find.text('အသစ်အပြောင်းအလဲများ'), findsNothing);
      expect(find.text('Open Source လိုင်စင်များ'), findsNothing);
      expect(find.text('Open Source Licenses'), findsNothing);
      expect(find.text('Backup ထုတ်ရန်'), findsNothing);
      expect(find.text('Backup ပြန်သွင်းရန်'), findsNothing);
      // The rows that stay.
      expect(find.text('ကိုယ်ရေးကိုယ်တာ နှင့် ဒေတာ'), findsOneWidget);
      expect(find.text('AIO HUB PSM အကြောင်း'), findsOneWidget);
      expect(find.text('ဖောင့်'), findsOneWidget);
      expect(find.text('သတိပေးချက်'), findsOneWidget);
      expect(find.text('ခွင့်ပြုချက်များ'), findsOneWidget);
    });
  });
}
