// Batch 4 tests (v1.4.1): Studio editor multi-month navigation + real
// PDF/PNG export (one page/image per project month).

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/layouts/grid_layouts.dart';
import 'package:aio_myanmar_calendar/screens/studio_editor_screen.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/studio/studio_export.dart';
import 'package:aio_myanmar_calendar/studio/studio_project.dart';
import 'package:aio_myanmar_calendar/studio/studio_templates.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';

Future<AppSettings> _settings(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final s = AppSettings();
  await s.load();
  return s;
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

/// Tall test surface (same pattern as onboarding_test): the editor's
/// month navigation sits below the template row + title field + date
/// button, so the default 800x600 viewport can hide it.
void _tallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

StudioProject _sampleProject({
  StudioProjectSpan span = StudioProjectSpan.twelveMonths,
  int year = 2026,
  int startMonth = 10,
  int weekStart = 1,
  StudioCalendarLanguage language = StudioCalendarLanguage.myanmarEnglish,
  String presetId = 'wall_calm',
}) {
  final now = DateTime(2026, 12, 7, 10, 0);
  return StudioProject(
    id: 'test-project-batch4',
    presetId: presetId,
    span: span,
    year: year,
    startMonth: startMonth,
    weekStart: weekStart,
    language: language,
    showMyanmarDates: true,
    showMoonPhases: true,
    showHolidays: true,
    showAstrology: true,
    themeId: 'jade',
    headingFont: 'Padauk',
    bodyFont: 'Pyidaungsu',
    pageSize: StudioWizardPageSize.a4Portrait,
    bleed: false,
    safeMargin: 4,
    output: StudioOutputFormat.a4Print,
    createdAt: now,
    updatedAt: now,
  );
}

int _pdfPageCount(Uint8List bytes) {
  // '/Type /Page' marks a page object; '/Type /Pages' is the page tree
  // root and must NOT be counted.
  final text = latin1.decode(bytes);
  return RegExp(r'/Type\s*/Page(?![a-zA-Z])').allMatches(text).length;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Padauk, like batch3_test: without it the test font (Ahem)
    // overflows the fixed-height Studio tiles and the editor preview.
    final regular = FontLoader('Padauk')
      ..addFont(rootBundle.load('assets/fonts/Padauk-Regular.ttf'));
    await regular.load();
    final bold = FontLoader('Padauk')
      ..addFont(rootBundle.load('assets/fonts/Padauk-Bold.ttf'));
    await bold.load();
  });

  group('StudioProject.months', () {
    test('one-month project covers exactly its start month', () {
      final months = _sampleProject(
        span: StudioProjectSpan.oneMonth,
        year: 2026,
        startMonth: 10,
      ).months;
      expect(months, [(year: 2026, month: 10)]);
    });

    test('twelve-month project from January covers Jan-Dec same year',
        () {
      final months = _sampleProject(year: 2026, startMonth: 1).months;
      expect(months.length, 12);
      expect(months.first, (year: 2026, month: 1));
      expect(months.last, (year: 2026, month: 12));
      for (var i = 0; i < 12; i++) {
        expect(months[i], (year: 2026, month: i + 1));
      }
    });

    test('twelve-month project wraps the year boundary', () {
      final months = _sampleProject(year: 2026, startMonth: 10).months;
      expect(months.length, 12);
      expect(months.sublist(0, 3), [
        (year: 2026, month: 10),
        (year: 2026, month: 11),
        (year: 2026, month: 12),
      ]);
      expect(months.sublist(3), [
        (year: 2027, month: 1),
        (year: 2027, month: 2),
        (year: 2027, month: 3),
        (year: 2027, month: 4),
        (year: 2027, month: 5),
        (year: 2027, month: 6),
        (year: 2027, month: 7),
        (year: 2027, month: 8),
        (year: 2027, month: 9),
      ]);
    });

    test('twelve-month project from December starts in December', () {
      final months = _sampleProject(year: 2026, startMonth: 12).months;
      expect(months.first, (year: 2026, month: 12));
      expect(months[1], (year: 2027, month: 1));
      expect(months.last, (year: 2027, month: 11));
    });
  });

  group('editor month navigation', () {
    testWidgets('12-month project pages through all months',
        (tester) async {
      _tallSurface(tester);
      final settings = await _settings({'onboarded': true});
      final project = _sampleProject();
      await tester.pumpWidget(
        _wrap(StudioEditorScreen(project: project), settings),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('လ 1 / 12'), findsOneWidget);
      expect(find.text('2026 — 10'), findsOneWidget);
      // Prev is disabled on the first month.
      final prev = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_left),
      );
      expect(prev.onPressed, isNull);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pump();
      expect(find.text('လ 2 / 12'), findsOneWidget);
      expect(find.text('2026 — 11'), findsOneWidget);

      // Paging past December wraps into the next year.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pump();
      expect(find.text('လ 3 / 12'), findsOneWidget);
      expect(find.text('2026 — 12'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pump();
      expect(find.text('လ 4 / 12'), findsOneWidget);
      expect(find.text('2027 — 1'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pump();
      expect(find.text('လ 3 / 12'), findsOneWidget);
      expect(find.text('2026 — 12'), findsOneWidget);
    });

    testWidgets('month picker jumps to the last project month',
        (tester) async {
      _tallSurface(tester);
      final settings = await _settings({'onboarded': true});
      await tester.pumpWidget(
        _wrap(StudioEditorScreen(project: _sampleProject()), settings),
      );
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('အောက်တိုဘာ 2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('စက်တင်ဘာ 2027'));
      await tester.pump();
      expect(find.text('လ 12 / 12'), findsOneWidget);
      expect(find.text('2027 — 9'), findsOneWidget);
      // Next is disabled on the last month.
      final next = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right),
      );
      expect(next.onPressed, isNull);
    });

    testWidgets('tapping next 11 times reaches the last month',
        (tester) async {
      _tallSurface(tester);
      final settings = await _settings({'onboarded': true});
      await tester.pumpWidget(
        _wrap(StudioEditorScreen(project: _sampleProject()), settings),
      );
      await tester.pump(const Duration(milliseconds: 300));

      for (var i = 0; i < 11; i++) {
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pump();
      }
      expect(find.text('လ 12 / 12'), findsOneWidget);
      expect(find.text('2027 — 9'), findsOneWidget);
      // Tapping next again stays on the last month.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pump();
      expect(find.text('လ 12 / 12'), findsOneWidget);
    });

    testWidgets('one-month project shows a single-month indicator',
        (tester) async {
      _tallSurface(tester);
      final settings = await _settings({'onboarded': true});
      await tester.pumpWidget(
        _wrap(
          StudioEditorScreen(
            project: _sampleProject(
              span: StudioProjectSpan.oneMonth,
              startMonth: 3,
            ),
          ),
          settings,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('လ 1 / 1'), findsOneWidget);
      expect(find.text('2026 — 3'), findsOneWidget);
    });

    testWidgets('no project keeps single-month behaviour',
        (tester) async {
      _tallSurface(tester);
      final settings = await _settings({'onboarded': true});
      await tester.pumpWidget(
        _wrap(const StudioEditorScreen(), settings),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.chevron_left), findsNothing);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
      expect(find.textContaining(' / 12'), findsNothing);
    });
  });

  group('studio weekday headers', () {
    test('Monday-first starts with လာ, Sunday-first with နွေ', () {
      expect(
        studioWeekdayHeaders(weekStart: 1, english: false).first,
        'လာ',
      );
      expect(
        studioWeekdayHeaders(weekStart: 1, english: false).last,
        'နွေ',
      );
      expect(
        studioWeekdayHeaders(weekStart: DateTime.sunday, english: false).first,
        'နွေ',
      );
      expect(
        studioWeekdayHeaders(weekStart: DateTime.sunday, english: false)[1],
        'လာ',
      );
      expect(
        studioWeekdayHeaders(weekStart: 1, english: true).first,
        'Mon',
      );
      expect(
        studioWeekdayHeaders(weekStart: DateTime.sunday, english: true).first,
        'Sun',
      );
    });
  });

  group('studio PDF export', () {
    test('12-month project builds a 12-page PDF', () async {
      final project = _sampleProject();
      final font = pw.Font.ttf(
        await rootBundle.load('assets/fonts/Padauk-Regular.ttf'),
      );
      final fontBold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/Padauk-Bold.ttf'),
      );
      final bytes = await buildStudioPdf(
        months: project.months,
        template: project.template,
        title: project.displayNameMy,
        theme: studioPreviewTheme(
          project.template,
          themeById(project.themeId),
        ),
        pageFormat: PdfPageFormat.a4,
        font: font,
        fontBold: fontBold,
        language: project.language,
        showMyanmarDates: project.showMyanmarDates,
        showHolidays: project.showHolidays,
        showAstrology: project.showAstrology,
        weekStart: project.weekStart,
      );
      expect(bytes.lengthInBytes, greaterThan(10000));
      expect(_pdfPageCount(bytes), 12);
      // Saved for the manual pdfinfo/pdftoppm visual check.
      await File(
        '/tmp/batch4_studio_12month.pdf',
      ).writeAsBytes(bytes);
    });

    test('one-month project builds a 1-page PDF', () async {
      final project = _sampleProject(span: StudioProjectSpan.oneMonth);
      final font = pw.Font.ttf(
        await rootBundle.load('assets/fonts/Padauk-Regular.ttf'),
      );
      final fontBold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/Padauk-Bold.ttf'),
      );
      final bytes = await buildStudioPdf(
        months: project.months,
        template: project.template,
        title: project.displayNameMy,
        theme: studioPreviewTheme(
          project.template,
          themeById(project.themeId),
        ),
        pageFormat: PdfPageFormat.a4,
        font: font,
        fontBold: fontBold,
        language: project.language,
        weekStart: project.weekStart,
      );
      expect(_pdfPageCount(bytes), 1);
    });

    test('intercalary month (April 2027, second Tagu) builds fine',
        () async {
      // Myanmar year 1388 has an intercalary month: the engine reports
      // myanmarMonth 13 ("နှောင်း တန်ခူး") for 7–16 Apr 2027. The PDF
      // must name it, not throw a RangeError on the 12-name lists.
      final project = _sampleProject(
        span: StudioProjectSpan.oneMonth,
        year: 2027,
        startMonth: 4,
      );
      final font = pw.Font.ttf(
        await rootBundle.load('assets/fonts/Padauk-Regular.ttf'),
      );
      final fontBold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/Padauk-Bold.ttf'),
      );
      final bytes = await buildStudioPdf(
        months: project.months,
        template: project.template,
        title: project.displayNameMy,
        theme: studioPreviewTheme(
          project.template,
          themeById(project.themeId),
        ),
        pageFormat: PdfPageFormat.a4,
        font: font,
        fontBold: fontBold,
        language: project.language,
        weekStart: project.weekStart,
      );
      expect(_pdfPageCount(bytes), 1);
    });

    test('Sunday week start changes the PDF layout', () async {
      final project = _sampleProject();
      final font = pw.Font.ttf(
        await rootBundle.load('assets/fonts/Padauk-Regular.ttf'),
      );
      final fontBold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/Padauk-Bold.ttf'),
      );
      final theme = studioPreviewTheme(
        project.template,
        themeById(project.themeId),
      );
      final monday = await buildStudioPdf(
        months: project.months,
        template: project.template,
        title: 'Test',
        theme: theme,
        pageFormat: PdfPageFormat.a4,
        font: font,
        fontBold: fontBold,
        weekStart: 1,
      );
      final sunday = await buildStudioPdf(
        months: project.months,
        template: project.template,
        title: 'Test',
        theme: theme,
        pageFormat: PdfPageFormat.a4,
        font: font,
        fontBold: fontBold,
        weekStart: DateTime.sunday,
      );
      expect(_pdfPageCount(monday), 12);
      expect(_pdfPageCount(sunday), 12);
      expect(sunday, isNot(monday));
    });
  });

  group('studio PNG export', () {
    testWidgets('12-month project renders 12 distinct PNGs',
        (tester) async {
      final project = _sampleProject();
      final previewTheme = studioPreviewTheme(
        project.template,
        themeById(project.themeId),
      );
      final keys = List<GlobalKey>.generate(12, (_) => GlobalKey());
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Padauk'),
          home: Scaffold(
            body: OffscreenStudioMonthPages(
              months: project.months,
              boundaryKeys: keys,
              template: project.template,
              title: project.displayNameMy,
              previewTheme: previewTheme,
              layout: layoutById('almanac'),
              myanmar: true,
              headingFont: project.headingFont,
            ),
          ),
        ),
      );
      await tester.pump();
      final pngs = (await tester.runAsync(
        () => captureBoundariesToPng(keys),
      ))!;
      expect(pngs.length, 12);
      // Image decoding + raw pixel reads are real engine async work:
      // they must run inside runAsync too, or the fake-async test zone
      // never delivers their completions and the test hangs.
      final images = <ui.Image>[];
      try {
        await tester.runAsync(() async {
          for (final bytes in pngs) {
            expect(bytes.lengthInBytes, greaterThan(1000));
            final image = await decodeImageFromList(bytes);
            images.add(image);
            // 420pt page at 2x pixel ratio.
            expect(image.width, 840);
            expect(image.height, greaterThan(400));
            // The capture is a real render, not a blank layer: at least
            // one pixel is fully opaque.
            final rgba = await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            );
            expect(rgba, isNotNull);
            final rgbaBytes = rgba!.buffer.asUint8List();
            var opaquePixels = 0;
            for (var i = 3; i < rgbaBytes.length; i += 4) {
              if (rgbaBytes[i] == 255) opaquePixels++;
            }
            expect(opaquePixels, greaterThan(1000));
          }
        });
        // Every month renders differently.
        for (var i = 0; i < pngs.length; i++) {
          for (var j = i + 1; j < pngs.length; j++) {
            expect(pngs[i], isNot(pngs[j]));
          }
        }
      } finally {
        for (final image in images) {
          image.dispose();
        }
      }
    });

    testWidgets('one-month project renders a single PNG', (tester) async {
      final project = _sampleProject(span: StudioProjectSpan.oneMonth);
      final previewTheme = studioPreviewTheme(
        project.template,
        themeById(project.themeId),
      );
      final keys = List<GlobalKey>.generate(1, (_) => GlobalKey());
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Padauk'),
          home: Scaffold(
            body: OffscreenStudioMonthPages(
              months: project.months,
              boundaryKeys: keys,
              template: project.template,
              title: project.displayNameMy,
              previewTheme: previewTheme,
              layout: layoutById('almanac'),
              myanmar: true,
              headingFont: project.headingFont,
            ),
          ),
        ),
      );
      await tester.pump();
      final pngs = (await tester.runAsync(
        () => captureBoundariesToPng(keys),
      ))!;
      expect(pngs.length, 1);
      final image = (await tester.runAsync(
        () => decodeImageFromList(pngs.first),
      ))!;
      expect(image.width, 840);
      expect(image.height, greaterThan(400));
      image.dispose();
    });
  });
}
