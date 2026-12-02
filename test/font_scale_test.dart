import 'package:aio_myanmar_calendar/main.dart';
import 'package:aio_myanmar_calendar/screens/settings_screen.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('font scale persistence', () {
    test('defaults to 1.0', () async {
      SharedPreferences.setMockInitialValues({});
      final s = AppSettings();
      await s.load();
      expect(s.fontScale, 1.0);
    });

    test('save/load round-trip', () async {
      SharedPreferences.setMockInitialValues({});
      final s = AppSettings();
      await s.load();
      await s.setFontScale(1.15);
      expect(s.fontScale, 1.15);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getDouble('font_scale'), 1.15);

      // A fresh instance loads the persisted value.
      final s2 = AppSettings();
      await s2.load();
      expect(s2.fontScale, 1.15);
    });

    test('clamps out-of-range values', () async {
      SharedPreferences.setMockInitialValues({});
      final s = AppSettings();
      await s.load();
      await s.setFontScale(2.0);
      expect(s.fontScale, AppSettings.maxFontScale);
      await s.setFontScale(0.5);
      expect(s.fontScale, AppSettings.minFontScale);
      await s.setFontScale(0.9);
      expect(s.fontScale, 0.9);
    });

    test('presets are within bounds', () {
      for (final p in AppSettings.fontScalePresets) {
        expect(p, greaterThanOrEqualTo(AppSettings.minFontScale));
        expect(p, lessThanOrEqualTo(AppSettings.maxFontScale));
      }
      expect(AppSettings.fontScalePresets, [0.9, 1.0, 1.15, 1.30]);
    });
  });

  testWidgets('global text scaler applies the font scale', (tester) async {
    SharedPreferences.setMockInitialValues({'font_scale': 1.3});
    final settings = AppSettings();
    await settings.load();
    expect(settings.fontScale, 1.3);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppSettings>.value(
        value: settings,
        child: const AioMyanmarCalendarApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Any context inside the app sees the scaled text scaler.
    final ctx = tester.element(find.byType(Scaffold).first);
    expect(MediaQuery.textScalerOf(ctx).scale(10), closeTo(13.0, 0.01));
    expect(MediaQuery.textScalerOf(ctx).scale(16), closeTo(20.8, 0.01));
  });

  testWidgets('settings screen shows slider, presets and preview', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings();
    await settings.load();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppSettings>.value(
        value: settings,
        child: MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(settings.fontScale),
              ),
              child: const SettingsScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // The font-size section sits below the fold in the scrollable list.
    await tester.scrollUntilVisible(
      find.text('စာလုံးအရွယ်အစား'),
      300,
    );
    await tester.pump();
    expect(find.text('စာလုံးအရွယ်အစား'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text('သေး'), findsOneWidget);
    expect(find.text('ပုံမှန်'), findsOneWidget);
    expect(find.text('ကြီး'), findsOneWidget);
    expect(find.text('အကြီးဆုံး'), findsOneWidget);
    expect(find.text('ပြင်ဆင်နေပါတယ် | ကြည့်ရှုပါ'), findsOneWidget);
    expect(find.text('၁၃၈၈ တန်ဆောင်မုန်း လဆုတ် ၈ ရက်'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Developer By Thant Zin Myo'),
      300,
    );
    await tester.pump();
    expect(find.text('Developer By Thant Zin Myo'), findsOneWidget);

    // Tapping the Large preset changes the scale. Scroll back up first:
    // the footer scroll above evicted the font chips from the ListView
    // (lazy build), so ensureVisible would find no element to scroll to.
    await tester.scrollUntilVisible(
      find.text('ကြီး'),
      -300, // negative: scroll back UP toward the font section
    );
    await tester.pump();
    await tester.tap(find.text('ကြီး'));
    await tester.pump();
    expect(settings.fontScale, 1.15);
  });
}
