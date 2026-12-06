// Day-type names in Burmese (2026-12-07): the engine returns day-type
// values as English keys ('Yatyaza', 'Afternoon Pyathada', 'Human',
// 'Bhadrapaha') and the Burmese UI must show the engine's own Burmese
// translation instead — never the raw English. These tests lock in the
// mapping (from the engine's translation table, verified live), the
// day-type flags, and the hero pills for fixed dates.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:aio_myanmar_calendar/screens/day_detail_screen.dart';
import 'package:aio_myanmar_calendar/screens/home_screen.dart';
import 'package:aio_myanmar_calendar/services/calendar_service.dart';
import 'package:aio_myanmar_calendar/services/day_types.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';

void main() {
  group('burmeseDayType', () {
    test('maps every engine day-type value to Burmese', () {
      expect(burmeseDayType('Yatyaza'), 'ရက်ရာဇာ');
      expect(burmeseDayType('Pyathada'), 'ပြဿဒါး');
      expect(burmeseDayType('Afternoon Pyathada'), 'မွန်းလွဲ ပြဿဒါး');
      expect(burmeseDayType('Sabbath'), 'ဥပုသ်');
      expect(burmeseDayType('Ogre'), 'ဘီလူး');
      expect(burmeseDayType('Elf'), 'နတ်');
      expect(burmeseDayType('Human'), 'လူ');
    });

    test('maps all twelve year names to Burmese', () {
      expect(burmeseDayType('Hpusha'), 'ပုဿ');
      expect(burmeseDayType('Magha'), 'မာခ');
      expect(burmeseDayType('Phalguni'), 'ဖ္လကိုန်');
      expect(burmeseDayType('Chitra'), 'စယ်');
      expect(burmeseDayType('Visakha'), 'ပိသျက်');
      expect(burmeseDayType('Jyeshtha'), 'စိဿ');
      expect(burmeseDayType('Ashadha'), 'အာသတ်');
      expect(burmeseDayType('Sravana'), 'သရဝန်');
      expect(burmeseDayType('Bhadrapaha'), 'ဘဒြ');
      expect(burmeseDayType('Asvini'), 'အာသိန်');
      expect(burmeseDayType('Krittika'), 'ကြတိုက်');
      expect(burmeseDayType('Mrigasiras'), 'မြိက္ကသိုဝ်');
    });

    test('empty stays empty, unknown keys pass through unchanged', () {
      expect(burmeseDayType(''), '');
      expect(burmeseDayType('NoSuchKey'), 'NoSuchKey');
    });
  });

  group('day-type flags', () {
    test('2026-12-02 has yatyaza, afternoon pyathada and sabbath', () {
      final day = CalendarService.dayFor(DateTime(2026, 12, 2));
      expect(hasYatyazaDay(day), isTrue);
      expect(hasPyathadaDay(day), isTrue);
      expect(day.pyathada, 'Afternoon Pyathada');
      expect(day.isSabbath, isTrue);
      expect(burmeseDayType(day.pyathada), 'မွန်းလွဲ ပြဿဒါး');
    });

    test('2026-12-07 has neither yatyaza nor pyathada', () {
      final day = CalendarService.dayFor(DateTime(2026, 12, 7));
      expect(hasYatyazaDay(day), isFalse);
      expect(hasPyathadaDay(day), isFalse);
      expect(day.isSabbath, isFalse);
    });

    test('year name uses the Myanmar year: 1388 -> Bhadrapaha', () {
      // The engine keys the 12-year cycle off the Myanmar year, not
      // the Western year: 1388 % 12 == 8 -> 'Bhadrapaha' -> 'ဘဒြ'
      // (this is the value in Alexander's screenshot).
      final day = CalendarService.dayFor(DateTime(2026, 12, 2));
      expect(day.yearName, 'Bhadrapaha');
      expect(burmeseDayType(day.yearName), 'ဘဒြ');
    });

    test('2026-12-06 yatyaza only; 2026-12-01 pyathada only', () {
      expect(hasYatyazaDay(CalendarService.dayFor(DateTime(2026, 12, 6))),
          isTrue);
      expect(hasPyathadaDay(CalendarService.dayFor(DateTime(2026, 12, 6))),
          isFalse);
      expect(hasYatyazaDay(CalendarService.dayFor(DateTime(2026, 12, 1))),
          isFalse);
      expect(hasPyathadaDay(CalendarService.dayFor(DateTime(2026, 12, 1))),
          isTrue);
    });
  });

  group('DayTypePills', () {
    testWidgets('2026-12-02 shows three Burmese pills', (tester) async {
      final theme = themeById('aio_gold');
      final day = CalendarService.dayFor(DateTime(2026, 12, 2));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DayTypePills(
              theme: theme,
              day: day,
              isHoliday: false,
              heroText: textOn(theme.primary),
              my: true,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('ရက်ရာဇာ'), findsOneWidget);
      expect(find.text('မွန်းလွဲ ပြဿဒါး'), findsOneWidget);
      expect(find.text('ဥပုသ်'), findsOneWidget);
      expect(find.text('သာမန်နေ့'), findsNothing);
      expect(find.text('Yatyaza'), findsNothing);
      expect(find.text('Afternoon Pyathada'), findsNothing);
    });

    testWidgets('2026-12-07 shows the ordinary-day pill only',
        (tester) async {
      final theme = themeById('aio_gold');
      final day = CalendarService.dayFor(DateTime(2026, 12, 7));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DayTypePills(
              theme: theme,
              day: day,
              isHoliday: false,
              heroText: textOn(theme.primary),
              my: true,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('သာမန်နေ့'), findsOneWidget);
      expect(find.text('ရက်ရာဇာ'), findsNothing);
      expect(find.text('ပြဿဒါး'), findsNothing);
    });

    testWidgets('English UI keeps the engine English values',
        (tester) async {
      final theme = themeById('aio_gold');
      final day = CalendarService.dayFor(DateTime(2026, 12, 2));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DayTypePills(
              theme: theme,
              day: day,
              isHoliday: false,
              heroText: textOn(theme.primary),
              my: false,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Yatyaza'), findsOneWidget);
      expect(find.text('Afternoon Pyathada'), findsOneWidget);
      expect(find.text('Sabbath'), findsOneWidget);
    });
  });

  group('Day Detail moon & astrology card', () {
    testWidgets('2026-12-02 shows Burmese day-type values, no English',
        (tester) async {
      final settings = AppSettings()
        ..themeId = 'aio_gold'
        ..appLanguage = 'my';
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: MaterialApp(
            theme: toThemeData(themeById('aio_gold')),
            home: DayDetailScreen(date: DateTime(2026, 12, 2)),
          ),
        ),
      );
      await tester.pump();
      // Values are Burmese (the row labels are Burmese too, so the
      // yatyaza value is the second 'ရက်ရာဇာ' on screen).
      expect(find.text('ရက်ရာဇာ'), findsNWidgets(2));
      expect(find.text('မွန်းလွဲ ပြဿဒါး'), findsOneWidget);
      expect(find.text('လူ'), findsOneWidget);
      expect(find.text('ဘဒြ'), findsOneWidget);
      expect(find.text('Yatyaza'), findsNothing);
      expect(find.text('Afternoon Pyathada'), findsNothing);
      expect(find.text('Human'), findsNothing);
      expect(find.text('Bhadrapaha'), findsNothing);
    });
  });

  group('Day Detail AI Horoscope Prompt row', () {
    testWidgets('tap copies a Burmese prompt for the day', (tester) async {
      // The test environment's platform channel never answers
      // Clipboard.setData/getData (verified 2026-12-07: both futures
      // hang forever without a mock) — so _copyAiPrompt's await never
      // resolves and the snackbar never shows. Mock the clipboard on
      // SystemChannels.platform and capture the text directly.
      String? clipboardText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform,
              (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          clipboardText =
              (call.arguments as Map<String, dynamic>)['text'] as String?;
          return null;
        }
        if (call.method == 'Clipboard.getData') {
          return clipboardText == null ? null : {'text': clipboardText};
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });
      final settings = AppSettings()
        ..themeId = 'aio_gold'
        ..appLanguage = 'my';
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: MaterialApp(
            theme: toThemeData(themeById('aio_gold')),
            home: DayDetailScreen(date: DateTime(2026, 12, 2)),
          ),
        ),
      );
      await tester.pump();
      // The row sits below the astro card, off-screen in the test
      // viewport — scroll it into view first.
      await tester.scrollUntilVisible(
        find.text('AI ဗေဒင် Prompt'),
        100,
      );
      await tester.pump();
      expect(find.text('AI ဗေဒင် Prompt'), findsOneWidget);
      expect(
        find.text('ဒီနေ့အတွက် အဆင်သင့် prompt ကို ကူးယူပါ'),
        findsOneWidget,
      );
      await tester.tap(find.text('AI ဗေဒင် Prompt'));
      await tester.pump();
      // The copy is async; one more frame shows the snackbar. Do NOT
      // pumpAndSettle here — it fast-forwards past the snackbar's
      // 4-second auto-dismiss and the snackbar is gone by then.
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('AI prompt ကို ကူးယူပြီးပါပြီ'), findsOneWidget);
      // The engine prompt for 2026-12-02 lists nakhat, mahabote and
      // naga head — but no Astrological Days section, even though the
      // day carries Yatyaza + Pyathada (the engine's astrologicalDays
      // is empty for this date). Assert what the prompt actually has.
      expect(clipboardText, contains('နက္ခတ်'));
      expect(clipboardText, contains('မဟာဘုတ်'));
      final data = await Clipboard.getData('text/plain');
      expect(data?.text, contains('နက္ခတ်'));
      expect(data?.text, contains('မဟာဘုတ်'));
    });
  });
}
