import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/main.dart';
import 'package:aio_myanmar_calendar/screens/about_screen.dart';
import 'package:aio_myanmar_calendar/screens/views_screen.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/services/widget_service.dart';

/// Widget data + pin verification + tap navigation (v1.1.1 fixes).
///
/// The home_widget MethodChannel is mocked here, so the tests run the
/// real save → read-back → retry → render flow without a device.
void main() {
  group('buildWidgetData', () {
    test('Dec 3 2026 builds one consistent day (the phone mixed Dec 2+3)',
        () {
      final data = WidgetService.buildWidgetData(DateTime(2026, 12, 3));
      expect(data['today_western'], '3/12/2026');
      expect(data['today_weekday'], 'ကြာသပတေး');
      expect(data['week_today_index'], 3);
      expect(data['today_myanmar'] as String, contains('လဆုတ် ၀၉'));
      expect(data['today_myanmar'] as String, contains('တန်ဆောင်မုန်း'));
      expect(data['week_days'], '30|1|2|3|4|5|6');
      expect(data['moon_phase'], 'လဆုတ်');
      expect(data['moon_phase_index'], 3);
      // Full moon Dec 24 (the app says 21 days on Dec 3).
      expect(data['full_moon_in_days'], 21);
    });

    test('Dec 2 2026 builds a different, consistent day', () {
      final data = WidgetService.buildWidgetData(DateTime(2026, 12, 2));
      expect(data['today_western'], '2/12/2026');
      expect(data['today_weekday'], 'ဗုဒ္ဓဟူး');
      expect(data['week_today_index'], 2);
      expect(data['today_myanmar'] as String, contains('လဆုတ် ၀၈'));
      expect(data['full_moon_in_days'], 22);
    });

    test('two days never share a date key (no mixed-date build)', () {
      final dec2 = WidgetService.buildWidgetData(DateTime(2026, 12, 2));
      final dec3 = WidgetService.buildWidgetData(DateTime(2026, 12, 3));
      for (final key in [
        'today_myanmar',
        'today_western',
        'today_weekday',
        'week_today_index',
      ]) {
        expect(
          dec3[key],
          isNot(dec2[key]),
          reason: '$key is identical for Dec 2 and Dec 3',
        );
      }
    });

    test('every widget key is present, and holiday date matches its count',
        () {
      final data = WidgetService.buildWidgetData(DateTime(2026, 12, 3));
      for (final key in WidgetService.widgetKeys.keys) {
        expect(data, contains(key), reason: 'missing key $key');
      }
      final inDays = data['next_holiday_in_days'] as int;
      expect(inDays, greaterThan(0));
      expect(data['next_holiday'] as String, isNotEmpty);
      final parts = (data['next_holiday_date'] as String).split('/');
      expect(parts.length, 3);
      final date = DateTime(
        int.parse(parts[2]),
        int.parse(parts[1]),
        int.parse(parts[0]),
      );
      expect(date.difference(DateTime(2026, 12, 3)).inDays, inDays);
    });
  });

  group('updateTodayWidget (mocked home_widget channel)', () {
    late Map<String, Object?> store;
    late List<String> savedKeys;
    late List<String?> updateCalls;
    late Set<String> staleServed;
    late Set<String> failFirstSave;
    late bool staleFirstRead;

    Future<void> installMock() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      store = {};
      savedKeys = [];
      updateCalls = [];
      staleServed = {};
      failFirstSave = {};
      staleFirstRead = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('home_widget'),
            (MethodCall call) async {
              switch (call.method) {
                case 'saveWidgetData':
                  final args = call.arguments as Map;
                  final id = args['id'] as String;
                  savedKeys.add(id);
                  if (failFirstSave.contains(id)) {
                    failFirstSave.remove(id);
                    return false;
                  }
                  store[id] = args['data'] as Object?;
                  return true;
                case 'getWidgetData':
                  final args = call.arguments as Map;
                  final id = args['id'] as String;
                  if (staleFirstRead && !staleServed.contains(id)) {
                    staleServed.add(id);
                    const stale = {
                      'today_myanmar': '၁၃၈၈ တန်ဆောင်မုန်း လဆုတ် ၀၈ ရက်',
                      'today_western': '2/12/2026',
                      'today_weekday': 'ဗုဒ္ဓဟူး',
                    };
                    if (stale.containsKey(id)) return stale[id];
                  }
                  return store[id];
                case 'updateWidget':
                  final args = call.arguments as Map?;
                  updateCalls.add(args?['android'] as String?);
                  return true;
                default:
                  return null;
              }
            },
          );
    }

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('home_widget'),
            null,
          );
    });

    test('happy path: every key saved once, widgets rendered once each',
        () async {
      await installMock();
      await WidgetService.updateTodayWidget(now: DateTime(2026, 12, 3, 12, 25));

      expect(store['today_western'], '3/12/2026');
      expect(store['today_weekday'], 'ကြာသပတေး');
      expect(store['today_myanmar'] as String, contains('လဆုတ် ၀၉'));
      // Each date key saved exactly once — no retry on a clean save.
      for (final key in [
        'today_myanmar',
        'today_western',
        'today_weekday',
        'week_days',
      ]) {
        expect(
          savedKeys.where((k) => k == key).length,
          1,
          reason: '$key saved more than once on a clean run',
        );
      }
      // All four providers rendered exactly once.
      expect(updateCalls.length, 4);
      expect(
        updateCalls.toSet(),
        {
          'AioTodayWidget',
          'AioMoonWidget',
          'AioWeekWidget',
          'AioCountdownWidget',
        },
      );
    });

    test('stale read-back (the phone bug) retries the save, renders once',
        () async {
      await installMock();
      staleFirstRead = true;
      await WidgetService.updateTodayWidget(now: DateTime(2026, 12, 3, 12, 25));

      // The first read-back saw Dec 2, so the whole save ran again.
      expect(savedKeys.where((k) => k == 'today_western').length, 2);
      expect(savedKeys.where((k) => k == 'today_myanmar').length, 2);
      // The stored values are Dec 3 in the end.
      expect(store['today_western'], '3/12/2026');
      expect(store['today_weekday'], 'ကြာသပတေး');
      // And the widgets still rendered exactly once each.
      expect(updateCalls.length, 4);
    });

    test('a failed save retries the save, renders once', () async {
      await installMock();
      failFirstSave.add('today_myanmar');
      await WidgetService.updateTodayWidget(now: DateTime(2026, 12, 3, 12, 25));

      expect(savedKeys.where((k) => k == 'today_myanmar').length, 2);
      expect(store['today_myanmar'] as String, contains('လဆုတ် ၀၉'));
      expect(updateCalls.length, 4);
    });
  });

  group('pin verification (mocked home_widget channel)', () {
    late List<Map<String, Object>> installed;

    Future<void> installMock() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      installed = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('home_widget'),
            (MethodCall call) async {
              if (call.method == 'getInstalledWidgets') {
                return installed;
              }
              return null;
            },
          );
    }

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('home_widget'),
            null,
          );
    });

    test('installedWidgetCount matches by short class name', () async {
      await installMock();
      installed.addAll([
        {
          'widgetId': 7,
          'androidClassName': '.AioTodayWidget',
          'label': 'Today',
        },
        {
          'widgetId': 8,
          'androidClassName': '.AioMoonWidget',
          'label': 'Moon',
        },
      ]);
      expect(
        await WidgetService.installedWidgetCount(
          'com.aiohub.psm.calendar.AioTodayWidget',
        ),
        1,
      );
      expect(
        await WidgetService.installedWidgetCount(
          'com.aiohub.psm.calendar.AioMoonWidget',
        ),
        1,
      );
      expect(
        await WidgetService.installedWidgetCount(
          'com.aiohub.psm.calendar.AioWeekWidget',
        ),
        0,
      );
    });

    test('waitForWidgetInstalled sees a widget that lands late', () async {
      await installMock();
      Future<void>.delayed(const Duration(milliseconds: 60), () {
        installed.add({
          'widgetId': 9,
          'androidClassName': '.AioTodayWidget',
          'label': 'Today',
        });
      });
      expect(
        await WidgetService.waitForWidgetInstalled(
          'com.aiohub.psm.calendar.AioTodayWidget',
          0,
          timeout: const Duration(seconds: 2),
          pollInterval: const Duration(milliseconds: 20),
        ),
        isTrue,
      );
    });

    test('waitForWidgetInstalled times out when nothing lands', () async {
      await installMock();
      expect(
        await WidgetService.waitForWidgetInstalled(
          'com.aiohub.psm.calendar.AioTodayWidget',
          0,
          timeout: const Duration(milliseconds: 100),
          pollInterval: const Duration(milliseconds: 20),
        ),
        isFalse,
      );
    });

    test('waitForWidgetInstalled ignores an already-pinned instance',
        () async {
      await installMock();
      installed.add({
        'widgetId': 7,
        'androidClassName': '.AioTodayWidget',
        'label': 'Today',
      });
      expect(
        await WidgetService.waitForWidgetInstalled(
          'com.aiohub.psm.calendar.AioTodayWidget',
          1,
          timeout: const Duration(milliseconds: 100),
          pollInterval: const Duration(milliseconds: 20),
        ),
        isFalse,
      );
    });
  });

  group('widgetTapRoute', () {
    test('maps the four widget URIs, both URI shapes', () {
      expect(
        widgetTapRoute(Uri.parse('aio-calendar:///today')),
        '/today',
      );
      expect(widgetTapRoute(Uri.parse('aio-calendar://today')), '/today');
      expect(widgetTapRoute(Uri.parse('aio-calendar:///moon')), '/moon');
      expect(widgetTapRoute(Uri.parse('aio-calendar:///views')), '/views');
      expect(
        widgetTapRoute(Uri.parse('aio-calendar:///holidays')),
        '/holidays',
      );
      expect(
        widgetTapRoute(Uri.parse('aio-calendar:///good-days')),
        '/good-days',
      );
    });

    test('rejects null, empty, unknown and foreign URIs', () {
      expect(widgetTapRoute(null), isNull);
      expect(widgetTapRoute(Uri()), isNull);
      expect(widgetTapRoute(Uri.parse('aio-calendar:///')), isNull);
      expect(widgetTapRoute(Uri.parse('aio-calendar:///settings')), isNull);
      expect(widgetTapRoute(Uri.parse('https://example.com/today')), isNull);
    });
  });

  group('widget tap navigation (real app)', () {
    testWidgets('tap opens the page once; today returns home', (tester) async {
      SharedPreferences.setMockInitialValues({
        'onboarded': true,
        'theme_id': 'soft_glass',
      });
      final settings = AppSettings();
      await settings.load();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: const AioMyanmarCalendarApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(MainShell), findsOneWidget);

      handleWidgetUri(Uri.parse('aio-calendar:///views'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ViewsScreen), findsOneWidget);

      // Same tap again: still one Views screen, no duplicate.
      handleWidgetUri(Uri.parse('aio-calendar:///views'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ViewsScreen), findsOneWidget);

      // Today: back home, exactly one shell (no duplicate MainShell).
      handleWidgetUri(Uri.parse('aio-calendar:///today'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ViewsScreen), findsNothing);
      expect(find.byType(MainShell), findsOneWidget);

      // Unknown / null URIs are ignored, never crash.
      handleWidgetUri(Uri.parse('aio-calendar:///settings'));
      handleWidgetUri(null);
      await tester.pump();
      expect(find.byType(MainShell), findsOneWidget);
    });
  });

  group('About Web section (v1.1.4)', () {
    testWidgets('shows the three Web rows and the 1.1.4 version', (tester) async {
      SharedPreferences.setMockInitialValues({
        'onboarded': true,
        'theme_id': 'soft_glass',
      });
      final settings = AppSettings();
      await settings.load();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: const MaterialApp(
            home: Scaffold(body: AboutScreen()),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Version 1.1.4+6'), findsOneWidget);
      // The Web section sits below the fold — scroll it into view.
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pump();
      expect(find.text('Info Website'), findsOneWidget);
      expect(find.text('calendar.aiohubpsm.app'), findsOneWidget);
      expect(find.text('Web Version (PWA)'), findsOneWidget);
      expect(find.text('app.calendar.aiohubpsm.app'), findsOneWidget);
      expect(find.text('App Sharing Zone'), findsOneWidget);
      expect(find.text('aiohubpsm.app'), findsOneWidget);
    });
  });
}
