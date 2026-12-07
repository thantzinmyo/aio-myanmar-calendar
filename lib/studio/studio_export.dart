import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../layouts/grid_layouts.dart';
import '../services/calendar_service.dart';
import '../themes/app_themes.dart';
import '../utils/date_utils.dart';
import '../widgets/live_clock.dart';
import 'studio_month_page.dart';
import 'studio_project.dart';
import 'studio_templates.dart';

/// Western month names in Burmese (same list as the Views Year view).
const List<String> westernMonthNamesMy = <String>[
  'ဇန်နဝါရီ',
  'ဖေဖော်ဝါရီ',
  'မတ်',
  'ဧပြီ',
  'မေ',
  'ဇွန်',
  'ဇူလိုင်',
  'သြဂုတ်',
  'စက်တင်ဘာ',
  'အောက်တိုဘာ',
  'နိုဝင်ဘာ',
  'ဒီဇင်ဘာ',
];

/// Western month names in English.
const List<String> westernMonthNamesEn = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// ASCII digits → Myanmar digits, e.g. "1388" → "၁၃၈၈".
String myanmarDigits(String input) {
  const digits = '၀၁၂၃၄၅၆၇၈၉';
  final out = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final c = input.codeUnitAt(i);
    if (c >= 0x30 && c <= 0x39) {
      out.write(digits[c - 0x30]);
    } else {
      out.write(input[i]);
    }
  }
  return out.toString();
}

/// Weekday header labels in the project's week-start order.
///
/// [weekStart] is a [DateTime.weekday] value: 1 = Monday, 7 = Sunday.
/// Monday-first matches the app grid; Sunday-first matches the wizard's
/// Sunday option.
List<String> studioWeekdayHeaders({
  required int weekStart,
  required bool english,
}) {
  const my = <String>['နွေ', 'လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ'];
  const en = <String>['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  final names = english ? en : my;
  final start = weekStart == DateTime.sunday ? 0 : 1;
  return List<String>.generate(7, (i) => names[(start + i) % 7]);
}

/// "ဇန်နဝါရီ 2026" / "January 2026" / "ဇန်နဝါရီ 2026 | January 2026"
/// for the project's language. Languages with no translated Western
/// month names in the app (zawgyi, mon, shan, karen) fall back to the
/// Myanmar name.
String studioMonthTitle(
  int year,
  int month,
  StudioCalendarLanguage language,
) {
  final myName = westernMonthNamesMy[month - 1];
  final enName = westernMonthNamesEn[month - 1];
  switch (language) {
    case StudioCalendarLanguage.english:
      return '$enName $year';
    case StudioCalendarLanguage.myanmarEnglish:
      return '$myName $year | $enName $year';
    default:
      return '$myName $year';
  }
}

PdfColor _pdfColor(Color color) => PdfColor.fromInt(color.toARGB32());

/// Blend [color] towards [base] by [strength] (0 = base, 1 = color).
/// The pdf package ignores alpha in fill/text colours (it emits no
/// ExtGState), so a 25%-alpha tint would render as a solid block.
/// Blending towards the page background gives the same pale wash.
Color _blend(Color base, Color color, double strength) =>
    Color.lerp(base, color, strength)!;

/// Lunar line for one day, same labels as the app grid
/// ("လဆန်း 5", "လပြည့်", "လကွယ်").
String _lunarLabel(MyanmarDay day, bool english) {
  switch (day.moonPhase) {
    case 'full':
      return english ? 'Full Moon' : 'လပြည့်';
    case 'new':
      return english ? 'New Moon' : 'လကွယ်';
    case 'waxing':
      return english
          ? 'Waxing ${day.fortnightDay}'
          : 'လဆန်း ${day.fortnightDay}';
    case 'waning':
      return english
          ? 'Waning ${day.fortnightDay}'
          : 'လဆုတ် ${day.fortnightDay}';
    default:
      return '${day.fortnightDay}';
  }
}

/// Myanmar month name for the engine's 1-based [month]. Month 13 is the
/// intercalary second Tagu (နှောင်း တန်ခူး), which the engine reports for
/// April 2027 (Myanmar year 1388) — indexing the 12-name lists with it
/// would throw a RangeError.
String _myanmarMonthName(int month, bool english) {
  if (month == 13) return english ? 'Second Tagu' : 'နှောင်း တန်ခူး';
  return english
      ? myanmarMonthNamesEn[month - 1]
      : myanmarMonthNamesMy[month - 1];
}

/// Myanmar month(s) covering a Western month, e.g.
/// "၁၃၈၈ တန်ဆောင်မုန်း" or "၁၃၈၇ တပေါင်း | ၁၃၈၈ တန်ခူး".
String _myanmarMonthLine(int year, int month, bool english) {
  final parts = <String>[];
  for (var d = 1; d <= daysInMonth(year, month); d++) {
    final my = CalendarService.dayFor(DateTime(year, month, d));
    final label = english
        ? '${my.myanmarYear} ${_myanmarMonthName(my.myanmarMonth, true)}'
        : '${myanmarDigits('${my.myanmarYear}')} '
              '${_myanmarMonthName(my.myanmarMonth, false)}';
    if (!parts.contains(label)) parts.add(label);
  }
  return parts.join(' | ');
}

/// Builds the Studio PDF: ONE page per project month, each a real month
/// grid (Western number + Myanmar lunar line + day-type markers) in the
/// project's theme colours, with the title, month name and the
/// "Made by AIO HUB PSM" footer. Day data comes from [CalendarService],
/// the same engine the app grid uses — no Myanmar-date math is
/// re-implemented here.
///
/// [weekStart] is a [DateTime.weekday] value (1 = Monday, 7 = Sunday) and
/// orders the weekday headers and the grid columns. [font]/[fontBold]
/// must be Myanmar-capable (Padauk) — load them from the bundled assets
/// before calling.
Future<Uint8List> buildStudioPdf({
  required List<({int year, int month})> months,
  required StudioTemplate template,
  required String title,
  required CalendarTheme theme,
  required PdfPageFormat pageFormat,
  required pw.Font font,
  required pw.Font fontBold,
  StudioCalendarLanguage language = StudioCalendarLanguage.myanmarEnglish,
  bool showMyanmarDates = true,
  bool showHolidays = true,
  bool showAstrology = true,
  int weekStart = 1,
}) async {
  final doc = pw.Document();
  final english = language == StudioCalendarLanguage.english;
  // The page wears the template's background, exactly like the editor
  // preview — so the preview theme's text/marker colours read on it.
  // (A white page would make a dark template's white text invisible.)
  final pageBg = Color(template.backgroundColor);
  // Scale text to the page: A4 portrait is the reference size; small
  // pages (square/story) shrink, landscape grows a little.
  final scale = (pageFormat.width / 595.28).clamp(0.45, 1.4);
  const margin = 18.0;
  final contentH = pageFormat.height - margin * 2;
  final titleSize = 22.0 * scale;
  final monthSize = 15.0 * scale;
  final myLineSize = 11.0 * scale;
  final weekdaySize = 11.0 * scale;
  final numberSize = 15.0 * scale;
  final lunarSize = 9.0 * scale;
  final footerSize = 10.0 * scale;
  final markerSize = 6.0 * scale;
  final onSurface = _pdfColor(theme.onSurface);
  final accentText = _pdfColor(theme.accentText);
  final secondary = _pdfColor(_blend(pageBg, theme.onSurface, 0.75));
  final dimNumber = _pdfColor(_blend(pageBg, theme.onSurface, 0.5));
  final headers = studioWeekdayHeaders(
    weekStart: weekStart,
    english: english,
  );
  final gridWeekStart =
      weekStart == DateTime.sunday ? DateTime.sunday : DateTime.monday;
  final today = LiveClock.now();

  for (var pageIndex = 0; pageIndex < months.length; pageIndex++) {
    final (year: year, month: month) = months[pageIndex];
    final days = daysInMonthGrid(year, month, weekStart: gridWeekStart);
    final rows = days.length ~/ 7;
    // Header + weekday row + footer, estimated so the grid fills the
    // page without overflowing it. The factor 1.7 is the text line
    // height (Padauk's tall ascenders make real lines taller than the
    // 1.2-1.3 a Latin font needs); the 16pt safety margin covers the
    // remaining rounding, so the footer is never pushed off the page.
    final headerH =
        titleSize * 1.7 +
        4 +
        monthSize * 1.7 +
        (showMyanmarDates ? 2 + myLineSize * 1.7 : 0) +
        8 * scale;
    final weekdayH = weekdaySize * 1.7 + 6;
    final footerH = footerSize * 1.7;
    var cellH = (contentH - headerH - weekdayH - footerH - 16) / rows;
    if (cellH < 26 * scale) cellH = 26 * scale;

    pw.Widget dayCell(DateTime d) {
      final my = CalendarService.dayFor(d);
      final isCurrentMonth = d.month == month;
      final isToday = isSameDay(d, today);
      final isSabbath = my.isSabbath;
      final isHoliday = my.holidays.isNotEmpty;
      final isYatyaza = my.yatyaza.isNotEmpty;
      final isPyathada = my.pyathada.isNotEmpty;
      PdfColor? tint;
      if (isToday) {
        tint = _pdfColor(_blend(pageBg, theme.todayColor, 0.35));
      } else if (isSabbath) {
        tint = _pdfColor(_blend(pageBg, theme.sabbathColor, 0.25));
      } else if (isHoliday && showHolidays) {
        tint = _pdfColor(_blend(pageBg, theme.holidayColor, 0.22));
      }
      final markers = <pw.Widget>[];
      if (isYatyaza && showAstrology) {
        markers.add(
          pw.Container(
            width: markerSize,
            height: markerSize,
            margin: pw.EdgeInsets.only(right: 2 * scale),
            decoration: pw.BoxDecoration(
              color: _pdfColor(theme.yatyazaColor),
              borderRadius: pw.BorderRadius.circular(1.5),
            ),
          ),
        );
      }
      if (isPyathada && showAstrology) {
        markers.add(
          pw.Container(
            width: markerSize,
            height: markerSize,
            margin: pw.EdgeInsets.only(right: 2 * scale),
            decoration: pw.BoxDecoration(
              color: _pdfColor(theme.pyathadaColor),
              borderRadius: pw.BorderRadius.circular(1.5),
            ),
          ),
        );
      }
      if (isSabbath) {
        markers.add(
          pw.Container(
            width: markerSize,
            height: markerSize,
            margin: pw.EdgeInsets.only(right: 2 * scale),
            decoration: pw.BoxDecoration(
              color: _pdfColor(theme.sabbathColor),
              shape: pw.BoxShape.circle,
            ),
          ),
        );
      }
      if (isHoliday && showHolidays) {
        markers.add(
          pw.Container(
            width: markerSize,
            height: markerSize,
            margin: pw.EdgeInsets.only(right: 2 * scale),
            decoration: pw.BoxDecoration(
              color: _pdfColor(theme.holidayColor),
              shape: pw.BoxShape.circle,
            ),
          ),
        );
      }
      return pw.Container(
        height: cellH,
        padding: pw.EdgeInsets.all(3 * scale),
        decoration: pw.BoxDecoration(
          color: tint,
          borderRadius: pw.BorderRadius.circular(3),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              '${d.day}',
              style: pw.TextStyle(
                font: fontBold,
                fontSize: numberSize,
                fontWeight: pw.FontWeight.bold,
                color: isCurrentMonth ? onSurface : dimNumber,
              ),
            ),
            if (showMyanmarDates)
              pw.Text(
                _lunarLabel(my, english),
                style: pw.TextStyle(
                  font: font,
                  fontSize: lunarSize,
                  color: isHoliday && showHolidays
                      ? _pdfColor(theme.holidayColor)
                      : secondary,
                ),
              ),
            if (markers.isNotEmpty)
              pw.Padding(
                padding: pw.EdgeInsets.only(top: 2 * scale),
                child: pw.Row(children: markers),
              ),
          ],
        ),
      );
    }

    final weekRows = <pw.TableRow>[];
    for (var w = 0; w < rows; w++) {
      final week = days.sublist(w * 7, w * 7 + 7);
      weekRows.add(
        pw.TableRow(children: week.map(dayCell).toList()),
      );
    }

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        // Margin is zero: the background must bleed to the page edge,
        // and the content padding below supplies the margin instead.
        margin: pw.EdgeInsets.zero,
        build: (pw.Context ctx) => pw.Stack(
          children: [
            pw.Positioned.fill(
              child: pw.Container(color: _pdfColor(pageBg)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(margin),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Text(
                    title,
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: titleSize,
                      fontWeight: pw.FontWeight.bold,
                      color: onSurface,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    studioMonthTitle(year, month, language),
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: monthSize,
                      fontWeight: pw.FontWeight.bold,
                      color: onSurface,
                    ),
                  ),
                  if (showMyanmarDates) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      _myanmarMonthLine(year, month, english),
                      style: pw.TextStyle(
                        font: font,
                        fontSize: myLineSize,
                        color: secondary,
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 8 * scale),
                  pw.Row(
                    children: headers
                        .map(
                          (h) => pw.Expanded(
                            child: pw.Center(
                              child: pw.Text(
                                h,
                                style: pw.TextStyle(
                                  font: fontBold,
                                  fontSize: weekdaySize,
                                  fontWeight: pw.FontWeight.bold,
                                  color: accentText,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  pw.Divider(
                    height: 6,
                    thickness: 1,
                    color: _pdfColor(theme.accent),
                  ),
                  pw.Table(
                    columnWidths: <int, pw.TableColumnWidth>{
                      for (var i = 0; i < 7; i++)
                        i: const pw.FlexColumnWidth(1),
                    },
                    children: weekRows,
                  ),
                  pw.Spacer(),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Made by AIO HUB PSM',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: footerSize,
                          color: accentText,
                        ),
                      ),
                      pw.Text(
                        '${pageIndex + 1} / ${months.length}',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: footerSize,
                          color: secondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  return doc.save();
}

/// Renders one [StudioMonthPage] per project month offscreen, each with
/// its own [RepaintBoundary] from [boundaryKeys].
///
/// The pages are positioned far above the viewport inside a
/// `Clip.none` stack, so they paint (and own a real layer) but never
/// show on screen. This widget must stay in the tree for at least one
/// frame before [captureBoundariesToPng] runs.
class OffscreenStudioMonthPages extends StatelessWidget {
  final List<({int year, int month})> months;
  final List<GlobalKey> boundaryKeys;
  final StudioTemplate template;
  final String title;
  final CalendarTheme previewTheme;
  final GridLayoutInfo layout;
  final bool myanmar;
  final String? headingFont;
  final double pageWidth;

  /// First weekday ([DateTime.weekday]); null falls back to the app
  /// setting via [MonthGrid]'s provider lookup.
  final int? weekStart;

  const OffscreenStudioMonthPages({
    super.key,
    required this.months,
    required this.boundaryKeys,
    required this.template,
    required this.title,
    required this.previewTheme,
    required this.layout,
    required this.myanmar,
    this.headingFont,
    this.pageWidth = 420,
    this.weekStart,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (var i = 0; i < months.length; i++)
          Positioned(
            left: 0,
            top: -10000,
            child: SizedBox(
              width: pageWidth,
              child: RepaintBoundary(
                key: boundaryKeys[i],
                child: StudioMonthPage(
                  template: template,
                  title: title,
                  year: months[i].year,
                  month: months[i].month,
                  previewTheme: previewTheme,
                  layout: layout,
                  myanmar: myanmar,
                  headingFont: headingFont,
                  weekStart: weekStart,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Renders each [RepaintBoundary] in [keys] to PNG bytes (2x pixel
/// ratio). Boundaries that are not painted yet are skipped, so call
/// this only after a frame has painted them.
Future<List<Uint8List>> captureBoundariesToPng(
  List<GlobalKey> keys, {
  double pixelRatio = 2.0,
}) async {
  final out = <Uint8List>[];
  for (final key in keys) {
    final boundary =
        key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) continue;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data != null) out.add(data.buffer.asUint8List());
  }
  return out;
}
