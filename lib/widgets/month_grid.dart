import 'package:flutter/material.dart';

import '../layouts/grid_layouts.dart';
import '../services/calendar_service.dart';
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
  });

  @override
  Widget build(BuildContext context) {
    final days = daysInMonthGrid(year, month);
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
                isHoliday: holidayDays.any((e) => isSameDay(e, d)) ||
                    my.holidays.isNotEmpty,
                isSelected:
                    selectedDay != null && isSameDay(d, selectedDay!),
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
        _weekdayHeader(theme),
        if (layout.style == GridLayoutStyle.moonBand) _moonBand(days, theme),
        ...rows,
      ],
    );
  }

  Widget _weekdayHeader(CalendarTheme theme) {
    const daysMy = ['လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ', 'နွေ'];
    return Row(
      children: List.generate(7, (i) {
        return Expanded(
          child: Center(
            child: Text(
              daysMy[i],
              style: TextStyle(
                fontSize: 12,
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
  final bool isSelected;
  final VoidCallback? onTap;

  const _DayCell({
    required this.date,
    required this.myanmar,
    required this.theme,
    required this.layout,
    required this.isToday,
    required this.isCurrentMonth,
    required this.hasEvent,
    required this.isHoliday,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final compact = layout.style == GridLayoutStyle.compact ||
        layout.style == GridLayoutStyle.minimal;
    Color? bg;
    if (isToday) {
      bg = theme.todayColor.withValues(alpha: 0.35);
    } else if (layout.tintByAstrology && myanmar.isSabbath) {
      bg = theme.sabbathColor.withValues(alpha: 0.25);
    } else if (layout.tintByAstrology && isHoliday) {
      bg = theme.holidayColor.withValues(alpha: 0.22);
    }
    // Soft Glass: every day cell is a glass tile, not a flat cell.
    // Raised 0.4 -> 0.75 so the number/sub-date stay crisp.
    bg ??= theme.isGlass ? theme.surface.withValues(alpha: 0.75) : null;
    final showMoon = layout.showMoon && !compact;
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
                  : theme.isGlass
                      ? Border.all(
                          color: theme.accent.withValues(alpha: 0.6),
                          width: 1,
                        )
                      : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 15,
                fontWeight:
                    isToday ? FontWeight.w700 : FontWeight.w600,
                color: isCurrentMonth
                    ? theme.onSurface
                    // Contrast pass: was 0.35 — neighbouring-month days
                    // were grey ghosts. 0.75 + w600 keeps them readable
                    // while still distinct from this month's w700.
                    : theme.onSurface.withValues(alpha: 0.75),
              ),
            ),
            if (layout.showLunarDay && !compact)
              Text(
                '${myanmar.fortnightDay}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isHoliday
                      ? theme.holidayColor
                      : theme.onSurface.withValues(alpha: 0.85),
                ),
              ),
            // Moon dot only on full/new moon days (the daily phase lives
            // in the Moon-band layout); every-day dots made the grid noisy.
            if (showMoon && (myanmar.isFullMoon || myanmar.isNewMoon))
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: MonthGrid._moonDot(myanmar.moonPhase, theme.onSurface),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (myanmar.isSabbath)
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
