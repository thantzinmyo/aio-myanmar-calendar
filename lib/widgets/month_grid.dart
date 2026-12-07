import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../layouts/grid_layouts.dart';
import '../services/calendar_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../utils/date_utils.dart';
import 'live_clock.dart';

/// A month grid cell's data, computed once per render.
class DayCellData {
  final DateTime date;
  final MyanmarDay myanmar;
  final bool isToday;
  final bool isCurrentMonth;
  final bool hasEvent;
  final bool isHoliday;

  const DayCellData({
    required this.date,
    required this.myanmar,
    required this.isToday,
    required this.isCurrentMonth,
    required this.hasEvent,
    required this.isHoliday,
  });
}

/// Month grid used by Home and Studio preview.
///
/// Layout styles change what each cell shows:
/// - almanac (default): lunar day + moon dot + holiday/event markers
/// - moonBand: a moon-phase band under the week
/// - auspice: cell tinted by astrology (Sabbath gold, holiday red)
/// - heroToday: today's cell is large/highlighted
/// - minimal / compact: Western day number only, small Myanmar day
/// - myanmarMonths: Myanmar month name tint per fortnight
class MonthGrid extends StatelessWidget {
  final int year;
  final int month;
  final CalendarTheme theme;
  final GridLayoutInfo layout;
  final Set<DateTime> eventDays;
  final Set<DateTime> holidayDays;
  final ValueChanged<DateTime>? onDayTap;
  final DateTime? selectedDay;
  // Display preferences (Settings → Display Preferences). All default
  // to true so existing screens look unchanged.
  final bool showHolidays;
  final bool showSabbath;
  final bool showAstrology;
  final bool showWesternDates;
  final bool showMyanmarDates;
  /// Easy reading: larger day numbers + stronger contrast. When null,
  /// the value is read from [AppSettings] via Provider so no call
  /// site needs changing; without a provider it defaults to false.
  final bool? easyReading;
  /// First weekday (a [DateTime.weekday] value: 1 = Monday,
  /// 7 = Sunday). When null, read from [AppSettings] via Provider;
  /// without a provider it defaults to Monday. A stored 0 (the old
  /// Settings/Studio encoding for Sunday) is treated as Sunday too.
  final int? weekStart;
  /// Frosted-glass cell look (Clear app style). Material style renders
  /// solid cells instead; Studio previews pass false via their theme.
  final bool useGlass;

  const MonthGrid({
    super.key,
    required this.year,
    required this.month,
    required this.theme,
    required this.layout,
    this.eventDays = const {},
    this.holidayDays = const {},
    this.onDayTap,
    this.selectedDay,
    this.showHolidays = true,
    this.showSabbath = true,
    this.showAstrology = true,
    this.showWesternDates = true,
    this.showMyanmarDates = true,
    this.easyReading,
    this.weekStart,
    this.useGlass = true,
  });

  /// The week-start weekday actually in effect: the explicit param,
  /// else [AppSettings.weekStart] from Provider, else Monday. The
  /// legacy 0 (old Sunday encoding) normalises to [DateTime.sunday];
  /// any other out-of-range value falls back to Monday.
  int _resolvedWeekStart(BuildContext context) {
    final v = weekStart ?? _settingsWeekStart(context);
    if (v == DateTime.sunday || v == 0) return DateTime.sunday;
    if (v >= DateTime.monday && v <= DateTime.saturday) return v;
    return DateTime.monday;
  }

  int _settingsWeekStart(BuildContext context) {
    try {
      return Provider.of<AppSettings>(context, listen: false).weekStart;
    } catch (_) {
      return DateTime.monday;
    }
  }

  /// Easy reading actually in effect: the explicit param, else
  /// [AppSettings.easyReading] from Provider, else false.
  bool _resolvedEasyReading(BuildContext context) {
    if (easyReading != null) return easyReading!;
    try {
      return Provider.of<AppSettings>(context, listen: false).easyReading;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = _resolvedWeekStart(context);
    final easy = _resolvedEasyReading(context);
    final days = daysInMonthGrid(year, month, weekStart: start);
    final today = LiveClock.now();
    final rows = <Widget>[];
    for (var w = 0; w < days.length; w += 7) {
      final week = days.sublist(w, w + 7);
      rows.add(
        Row(
          children: week.map((d) {
            final my = CalendarService.dayFor(d);
            return Expanded(
              child: _DayCell(
                date: d,
                myanmar: my,
                theme: theme,
                layout: layout,
                isToday: isSameDay(d, today),
                isCurrentMonth: d.month == month,
                hasEvent: eventDays.any((e) => isSameDay(e, d)),
                isHoliday: showHolidays &&
                    (holidayDays.any((e) => isSameDay(e, d)) ||
                        my.holidays.isNotEmpty),
                isYatyaza: showAstrology && my.yatyaza.isNotEmpty,
                isPyathada: showAstrology && my.pyathada.isNotEmpty,
                showSabbath: showSabbath,
                showWesternDates: showWesternDates,
                showMyanmarDates: showMyanmarDates,
                easyReading: easy,
                isSelected:
                    selectedDay != null && isSameDay(d, selectedDay!),
                useGlass: useGlass,
                onTap: onDayTap == null ? null : () => onDayTap!(d),
              ),
            );
          }).toList(),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _weekdayHeader(theme, start, easy),
        if (layout.style == GridLayoutStyle.moonBand) _moonBand(days, theme),
        ...rows,
      ],
    );
  }

  /// Weekday header, in the grid's week-start order: Monday-first
  /// (လာ … နွေ) by default, Sunday-first (နွေ လာ … နေ) when the week
  /// starts on Sunday.
  Widget _weekdayHeader(CalendarTheme theme, int start, bool easy) {
    const daysMy = ['လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ', 'နွေ'];
    final order = List<String>.generate(
      7,
      (i) => daysMy[(i + start - 1) % 7],
    );
    return Row(
      children: List.generate(7, (i) {
        return Expanded(
          child: Center(
            child: Text(
              order[i],
              style: TextStyle(
                fontSize: easy ? 14 : 12,
                fontWeight: FontWeight.w700,
                // Contrast pass: raw accent is pale gold on light glass
                // (contrast ~2.1); accentText is the dark-gold text form.
                color: theme.accentText,
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _moonBand(List<DateTime> days, CalendarTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: days.take(7).map((d) {
          final my = CalendarService.dayFor(d);
          return Expanded(
            child: Center(
              child: _moonDot(my.moonPhase, theme.onSurface),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Drawn moon dot: filled circle = full, outline = new,
  /// half-filled = waxing/waning. Drawn (not emoji) so it renders
  /// identically on every device and in golden tests.
  static Widget _moonDot(String phase, Color color) {
    return CustomPaint(
      size: const Size(10, 10),
      painter: _MoonPainter(phase, color),
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime date;
  final MyanmarDay myanmar;
  final CalendarTheme theme;
  final GridLayoutInfo layout;
  final bool isToday;
  final bool isCurrentMonth;
  final bool hasEvent;
  final bool isHoliday;
  final bool isYatyaza;
  final bool isPyathada;
  final bool isSelected;
  final bool showSabbath;
  final bool showWesternDates;
  final bool showMyanmarDates;
  final bool useGlass;
  final VoidCallback? onTap;
  /// Easy reading: larger day numbers + stronger contrast.
  final bool easyReading;

  const _DayCell({
    required this.date,
    required this.myanmar,
    required this.theme,
    required this.layout,
    required this.isToday,
    required this.isCurrentMonth,
    required this.hasEvent,
    required this.isHoliday,
    required this.isYatyaza,
    required this.isPyathada,
    required this.isSelected,
    required this.showSabbath,
    required this.showWesternDates,
    required this.showMyanmarDates,
    required this.useGlass,
    required this.onTap,
    this.easyReading = false,
  });

  @override
  Widget build(BuildContext context) {
    final compact = layout.style == GridLayoutStyle.compact ||
        layout.style == GridLayoutStyle.minimal;
    final isSabbath = showSabbath && myanmar.isSabbath;
    Color? bg;
    if (isToday) {
      bg = theme.todayColor.withValues(alpha: 0.35);
    } else if (layout.tintByAstrology && isSabbath) {
      bg = theme.sabbathColor.withValues(alpha: 0.25);
    } else if (layout.tintByAstrology && isHoliday) {
      bg = theme.holidayColor.withValues(alpha: 0.22);
    }
    // Every day cell is a glass tile, not a flat cell (glass is the
    // design language on all palettes; Material style renders solid).
    // Raised 0.4 -> 0.75 so the number/sub-date stay crisp.
    bg ??= theme.isGlass && useGlass
        ? theme.surface.withValues(alpha: 0.75)
        : null;
    final showMoon = layout.showMoon && !compact;
    // Big Western numerals like the reference calendar: large bold
    // display digits (Padauk Bold, the app's own font — no new font
    // file). Compact/minimal layouts stay small by design. Easy
    // reading bumps the numbers up one more step.
    final numberSize =
        compact ? (easyReading ? 17.0 : 15.0) : (easyReading ? 26.0 : 22.0);
    final numberWeight =
        compact ? FontWeight.w600 : FontWeight.w800;
    // Lunar line: moon phase + fortnight day, like the reference
    // ("လဆုတ် 12", "လဆန်း 1"); full/new moon show the phase name.
    final String lunarLabel;
    switch (myanmar.moonPhase) {
      case 'full':
        lunarLabel = 'လပြည့်';
      case 'new':
        lunarLabel = 'လကွယ်';
      case 'waxing':
        lunarLabel = 'လဆန်း ${myanmar.fortnightDay}';
      case 'waning':
        lunarLabel = 'လဆုတ် ${myanmar.fortnightDay}';
      default:
        lunarLabel = '${myanmar.fortnightDay}';
    }
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(1.5),
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: theme.accent, width: 2)
              : isToday
                  ? Border.all(color: theme.todayColor, width: 1.5)
                  : theme.isGlass && useGlass
                      ? Border.all(
                          color: theme.accent.withValues(alpha: 0.6),
                          width: 1,
                        )
                      : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // TODAY badge slot: reserved on every cell so all rows stay
            // the same height; only today's cell shows the pill.
            if (!compact)
              SizedBox(
                height: 13,
                child: isToday
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: theme.todayColor,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          'TODAY',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: textOn(theme.todayColor),
                          ),
                        ),
                      )
                    : null,
              ),
            // Big number: the Western day by default. With Western
            // dates hidden, the Myanmar fortnight day takes its place;
            // if both are hidden, the Western number stays so the grid
            // never goes dateless.
            Text(
              showWesternDates
                  ? '${date.day}'
                  : showMyanmarDates
                      ? '${myanmar.fortnightDay}'
                      : '${date.day}',
              style: TextStyle(
                fontSize: numberSize,
                fontWeight: numberWeight,
                color: isCurrentMonth
                    ? theme.onSurface
                    // Contrast pass: was 0.35 — neighbouring-month days
                    // were grey ghosts. 0.75 + w600 keeps them readable
                    // while still distinct from this month's w700.
                    // Easy reading removes the fade entirely.
                    : theme.onSurface.withValues(
                        alpha: easyReading ? 1.0 : 0.75,
                      ),
              ),
            ),
            if (showMyanmarDates && layout.showLunarDay && !compact)
              Text(
                lunarLabel,
                style: TextStyle(
                  fontSize: easyReading ? 13 : 11,
                  fontWeight: FontWeight.w600,
                  color: isHoliday
                      ? theme.holidayColor
                      : theme.onSurface.withValues(
                          alpha: easyReading ? 1.0 : 0.85,
                        ),
                ),
              ),
            // Moon dot only on full/new moon days (the daily phase lives
            // in the Moon-band layout); every-day dots made the grid noisy.
            if (showMyanmarDates &&
                showMoon &&
                (myanmar.isFullMoon || myanmar.isNewMoon))
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: MonthGrid._moonDot(myanmar.moonPhase, theme.onSurface),
              ),
            // Day-type markers, in legend order: Yatyaza and Pyathada
            // are squares, Sabbath / Holiday / Event are circles.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isYatyaza)
                  _typeSquare(theme.yatyazaColor),
                if (isPyathada)
                  _typeSquare(theme.pyathadaColor),
                if (isSabbath)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: theme.sabbathColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                if (isHoliday)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: theme.holidayColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                if (hasEvent && layout.showEvents)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: theme.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Square day-type marker (Yatyaza / Pyathada), matching the legend.
  static Widget _typeSquare(Color color) {
    return Container(
      width: 7,
      height: 7,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

/// Paints a tiny moon: full = filled disc, new = outline disc,
/// waxing = right half filled, waning = left half filled.
class _MoonPainter extends CustomPainter {
  final String phase;
  final Color color;
  const _MoonPainter(this.phase, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 0.5;
    if (phase == 'full') {
      canvas.drawCircle(center, r, Paint()..color = color);
    } else if (phase == 'new') {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    } else {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      final rect = Rect.fromCircle(center: center, radius: r);
      final start = phase == 'waxing' ? -1.5708 : 1.5708;
      canvas.drawArc(rect, start, 3.1416, true, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _MoonPainter old) =>
      old.phase != phase || old.color != color;
}
