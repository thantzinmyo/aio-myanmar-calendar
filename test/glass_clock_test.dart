import 'dart:io';

import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/widgets/glass_card.dart';
import 'package:aio_myanmar_calendar/widgets/live_clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('formatHms', () {
    test('uses 12-hour format with AM/PM', () {
      expect(formatHms(DateTime(2026, 12, 2, 5, 4, 3)), '5:04:03 AM');
      expect(formatHms(DateTime(2026, 12, 2, 18, 13, 22)), '6:13:22 PM');
      expect(formatHms(DateTime(2026, 12, 2, 0, 0, 0)), '12:00:00 AM');
      expect(formatHms(DateTime(2026, 12, 2, 12, 0, 0)), '12:00:00 PM');
      expect(formatHms(DateTime(2026, 12, 2, 23, 59, 59)), '11:59:59 PM');
    });

    test('always matches h:MM:SS AM/PM', () {
      final re = RegExp(r'^\d{1,2}:\d{2}:\d{2} (AM|PM)$');
      for (var h = 0; h < 24; h += 7) {
        expect(re.hasMatch(formatHms(DateTime(2026, 1, 1, h, 9, 8))), isTrue);
      }
    });
  });

  group('myanmarNow', () {
    test('is UTC+6:30 (Asia/Yangon)', () {
      final now = myanmarNow();
      final utc = DateTime.now().toUtc();
      // Seconds may tick over between the two reads; allow 2s of drift.
      expect(
        now.difference(utc).inSeconds,
        closeTo(6 * 3600 + 1800, 2),
      );
    });
  });

  testWidgets('LiveClock renders a ticking 12-hour time', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LiveClock())),
    );
    await tester.pump();
    final text = tester.widget<Text>(find.byKey(const ValueKey('live_clock_text')));
    expect(text.data, matches(RegExp(r'^\d{1,2}:\d{2}:\d{2} (AM|PM)$')));
  });

  group('GlassCard', () {
    Future<AppSettings> settingsWith(String themeId) async {
      SharedPreferences.setMockInitialValues({});
      final s = AppSettings();
      await s.load();
      s.themeId = themeId;
      // GlassCard renders the frosted branch only in the Clear style
      // (Automatic is Material on the Android test platform).
      await s.setAppStyle('clear');
      return s;
    }

    testWidgets('blurs in glass mode', (tester) async {
      final s = await settingsWith('aio_gold');
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: s,
          child: const MaterialApp(
            home: Scaffold(body: GlassCard(child: Text('glass'))),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(find.text('glass'), findsOneWidget);
    });

    testWidgets('renders glass in AIO Gold too', (tester) async {
      // Glass is the design language on every palette now (2026-12-07),
      // so Gold no longer falls back to a plain Card.
      final s = await settingsWith('aio_gold');
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: s,
          child: const MaterialApp(
            home: Scaffold(body: GlassCard(child: Text('gold'))),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(find.text('gold'), findsOneWidget);
    });

    testWidgets('GlassAlertDialog shows title and actions', (tester) async {
      final s = await settingsWith('aio_gold');
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: s,
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => TextButton(
                onPressed: () => showGlassDialog<void>(
                  context: ctx,
                  title: const Text('Hi'),
                  content: const Text('Body'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('OK'),
                    ),
                  ],
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Hi'), findsOneWidget);
      expect(find.text('Body'), findsOneWidget);
      expect(find.text('OK'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
    });

    testWidgets('GlassEmptyState shows icon + text in glass', (tester) async {
      final s = await settingsWith('aio_gold');
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: s,
          child: const MaterialApp(
            home: Scaffold(
              body: GlassEmptyState(
                icon: Icons.event_note,
                text: 'No events yet',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('No events yet'), findsOneWidget);
      expect(find.byIcon(Icons.event_note), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
    });

    testWidgets('GlassLoading shows a spinner in glass', (tester) async {
      final s = await settingsWith('aio_gold');
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: s,
          child: const MaterialApp(
            home: Scaffold(body: GlassLoading()),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
    });
  });

  group('Android widgets: live TextClock', () {
    // Only the Today widget keeps a ticking clock (Alexander, 2026-12-02):
    // the other widgets dropped their TextClock for a cleaner look and
    // less battery use.
    test('aio_widget_today has a TextClock showing 12-hour time', () {
      final xml = File(
        'android/app/src/main/res/layout/aio_widget_today.xml',
      ).readAsStringSync();
      expect(xml, contains('TextClock'));
      // Minute precision only (v1.1.1): a widget TextClock ticks at most
      // once a minute, so seconds froze at the last render (the phone
      // showed a stale 18:13:22). hh:mm a still ticks live every minute.
      expect(xml, contains('android:format24Hour="hh:mm a"'));
      expect(xml, contains('android:format12Hour="hh:mm a"'));
    });
    for (final name in [
      'aio_widget_moon',
      'aio_widget_week',
      'aio_widget_countdown',
    ]) {
      test('$name has no TextClock (clock lives on Today only)', () {
        final xml = File(
          'android/app/src/main/res/layout/$name.xml',
        ).readAsStringSync();
        expect(xml, isNot(contains('TextClock')));
      });
    }
  });
}
