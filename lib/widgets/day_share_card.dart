// Share card for one day: the day as a pretty image.
//
// Pure rendering from the values passed in — no clock, no async loads —
// so the card is deterministic in tests and in the share capture. The
// look follows the app's own cards: gold header band (the Home hero
// treatment) over a surface body with a gold border. The theme comes from AppSettings,
// the same way GlassCard reads it.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/holidays.dart';
import '../models/calendar_event.dart';
import '../models/day_note.dart';
import '../services/calendar_service.dart';
import '../services/day_types.dart';
import '../services/settings_service.dart';
import '../services/widget_service.dart';
import '../themes/app_themes.dart';

/// Gold used for the header band and borders (the AIO gold).
const Color kShareCardGold = Color(0xFFD4AF37);

const List<String> _monthNamesEn = <String>[
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Short 12-hour time, e.g. "6:30 PM" (the app shows 12-hour time only).
String _time12(DateTime dt) {
  final String period = dt.hour < 12 ? 'AM' : 'PM';
  var hour12 = dt.hour % 12;
  if (hour12 == 0) hour12 = 12;
  return '$hour12:${dt.minute.toString().padLeft(2, '0')} $period';
}

class DayShareCard extends StatelessWidget {
  final DateTime date;
  final MyanmarDay day;
  final List<Holiday> holidays;
  final List<CalendarEvent> events;
  final DayNote? note;

  /// Rendered width in logical pixels. The share capture uses 360;
  /// the dialog clamps it to the screen width.
  final double width;

  const DayShareCard({
    super.key,
    required this.date,
    required this.day,
    this.holidays = const <Holiday>[],
    this.events = const <CalendarEvent>[],
    this.note,
    this.width = 360,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final Color fill = theme.isGlass ? kShareCardGold : theme.primary;
    final Color onFill = textOn(fill);
    final String myanmarDate = day.formattedMyanmar.isNotEmpty
        ? day.formattedMyanmar
        : '${day.myanmarYear} ${myanmarMonthNamesMy[day.myanmarMonth - 1]} ${day.myanmarDay} ရက်';
    final String weekday =
        WidgetService.myanmarWeekdayNames[(date.weekday - 1) % 7];
    final String englishDate =
        '${date.day} ${_monthNamesEn[date.month - 1]} ${date.year}';
    return Container(
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kShareCardGold, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22.5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: fill,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AIO မြန်မာ ပြက္ခဒိန်',
                    style: TextStyle(
                      color: onFill,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    myanmarDate,
                    style: TextStyle(
                      color: onFill,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$englishDate | $weekday',
                    style: TextStyle(
                      color: onFill,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              color: theme.surface,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoRow(
                    theme,
                    Icons.nightlight_round,
                    'လအခြေအနေ',
                    moonPhaseName(day.moonPhase) +
                        (day.isSabbath ? ' | ဥပုသ်' : ''),
                  ),
                  // Labels here are Burmese, so the values are the
                  // engine's Burmese translations too (never the raw
                  // English keys like 'Yatyaza' / 'Human').
                  if (day.yatyaza.isNotEmpty)
                    _infoRow(theme, Icons.wb_sunny, 'ရက်ရာဇာ',
                        burmeseDayType(day.yatyaza)),
                  if (day.pyathada.isNotEmpty)
                    _infoRow(
                        theme,
                        Icons.warning_amber,
                        'ပြဿဒါး',
                        burmeseDayType(day.pyathada)),
                  if (day.nakhat.isNotEmpty)
                    _infoRow(theme, Icons.star, 'နက္ခတ်',
                        burmeseDayType(day.nakhat)),
                  if (holidays.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: holidays
                          .map(
                            (Holiday h) => Chip(
                              label: Text(
                                h.nameMy,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              backgroundColor: kShareCardGold,
                              labelStyle:
                                  TextStyle(color: textOn(kShareCardGold)),
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  if (events.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'အဖြစ်အပျက်',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: theme.accentText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...events.map(
                      (CalendarEvent e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            const Icon(Icons.event, size: 16),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                e.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              _time12(e.start),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: theme.onSurface
                                    .withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (note != null && note!.text.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'မှတ်စု',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: theme.accentText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      note!.text.trim(),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      'AIO Myanmar Calendar | Products by AIO HUB PSM',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.accentText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(
    CalendarTheme theme,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.accentText),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
