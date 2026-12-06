import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/holidays.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../utils/date_utils.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import 'day_detail_screen.dart';

/// Holidays: searchable, filterable, with details.
class HolidaysScreen extends StatefulWidget {
  const HolidaysScreen({super.key});

  @override
  State<HolidaysScreen> createState() => _HolidaysScreenState();
}

class _HolidaysScreenState extends State<HolidaysScreen> {
  String _query = '';
  HolidayType? _filter;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    final now = DateTime.now();
    var list = allHolidays.where((h) {
      if (_filter != null && h.type != _filter) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return h.nameMy.contains(_query) || h.nameEn.toLowerCase().contains(q);
    }).toList();
    // Upcoming first; variable-date holidays (no fixed date) sort last.
    list = sortHolidaysByNextOccurrence(list, now);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'ပိတ်ရက်များ' : 'Holidays'),
      ),
      body: Column(
        children: [
          GlassCard(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            borderRadius: 16,
            child: TextField(
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: theme.onSurface,
              ),
              decoration: InputDecoration(
                hintText: my ? 'ရှာဖွေရန်...' : 'Search...',
                prefixIcon: const Icon(Icons.search),
                border: InputBorder.none,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            borderRadius: 16,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chip(
                    my ? 'အားလုံး' : 'All',
                    _filter == null,
                    () => setState(() => _filter = null),
                  ),
                  ...HolidayType.values.map(
                    (t) => _chip(
                      _typeName(t, my),
                      _filter == t,
                      () => setState(() => _filter = t),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Long weekends of this year (shown on the unfiltered view).
          if (_query.isEmpty && _filter == null)
            _longWeekendsSection(context, theme, my, now.year),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) {
                final h = list[i];
                // Variable-date holidays have no date to show — never
                // invent one (no fake 1/1/2027). Circle shows '—'.
                final next = nextOccurrence(h, now);
                final isVariable = next == null;
                return GlassCard(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: theme.accent,
                      child: Text(
                        isVariable ? '—' : '${next.day}',
                        // Contrast pass: day number sits on the gold
                        // accent fill — dark text on gold, light text
                        // on dark fills (textOn), never the theme's
                        // onSurface (light on gold was unreadable).
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: textOn(theme.accent),
                        ),
                      ),
                    ),
                    title: Text(
                      my ? h.nameMy : h.nameEn,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      isVariable
                          ? (my
                                ? 'ရက်စွဲ နှစ်စဉ် ပြောင်းလဲသည်'
                                : 'Date announced annually')
                          : '${next.day}/${next.month}/${next.year}'
                                '${h.westernMonth != null ? '' : ' | ${my ? 'မြန်မာရက်' : 'Myanmar date'}'}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: theme.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                    trailing: Text(
                      _typeName(h.type, my),
                      // Contrast pass: pale-gold accent text on light
                      // glass was nearly invisible; dark-gold text form.
                      style: TextStyle(
                        color: theme.accentText,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (dialogCtx) => GlassAlertDialog(
                        title: Text(my ? h.nameMy : h.nameEn),
                        content: Text(
                          my ? h.descriptionMy : h.descriptionEn,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogCtx),
                            child: Text(my ? 'ပိတ်မည်' : 'Close'),
                          ),
                          if (!isVariable)
                            FilledButton(
                              onPressed: () async {
                                // Web has no local notifications.
                                if (kIsWeb) {
                                  if (dialogCtx.mounted) {
                                    Navigator.pop(dialogCtx);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          my
                                              ? 'Web ဗားရှင်းတွင် သတိပေးချက် မရနိုင်ပါ'
                                              : 'Reminders are not available in the web version',
                                        ),
                                      ),
                                    );
                                  }
                                  return;
                                }
                                final settings = context.read<AppSettings>();
                                await NotificationService.scheduleAt(
                                  id: 8000 + h.id.hashCode.abs() % 1000,
                                  title: my ? h.nameMy : h.nameEn,
                                  body: my
                                      ? 'မနက်ဖြန် ပိတ်ရက်နေ့ ဖြစ်ပါသည်'
                                      : 'Holiday tomorrow',
                                  when: NotificationService.dayBeforeTrigger(
                                    date: next,
                                    hour: settings.holidayReminderHour,
                                    minute: settings.holidayReminderMinute,
                                  ),
                                );
                                if (dialogCtx.mounted) {
                                  Navigator.pop(dialogCtx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        my
                                            ? 'တစ်ရက်ကြို သတိပေးမည်'
                                            : 'Reminder set for the day before',
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Text(
                                my ? 'တစ်ရက်ကြို သတိပေးမည်' : 'Remind me',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Long weekends of [year] as a horizontal strip: each card shows
  /// the span, the day count and the holiday names; tap opens the
  /// first day in Day Detail.
  Widget _longWeekendsSection(
    BuildContext context,
    CalendarTheme theme,
    bool my,
    int year,
  ) {
    final weekends = longWeekends(year);
    if (weekends.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: Text(
            my ? 'ပိတ်ရက်ရှည်' : 'Long weekends',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: weekends.length,
            itemBuilder: (_, i) {
              final w = weekends[i];
              final names = w.holidays
                  .map((h) => my ? h.nameMy : h.nameEn)
                  .join(' | ');
              return GlassCard(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DayDetailScreen(date: w.start),
                    ),
                  ),
                  child: SizedBox(
                    width: 200,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${formatWestern(w.start)} – ${formatWestern(w.end)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          my ? '${w.days} ရက်' : '${w.days} days',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: theme.holidayColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          names,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color:
                                theme.onSurface.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }

  String _typeName(HolidayType t, bool my) {
    switch (t) {
      case HolidayType.public:
        return my ? 'အများပြည်သူ' : 'Public';
      case HolidayType.religious:
        return my ? 'ဘာသာ' : 'Religious';
      case HolidayType.cultural:
        return my ? 'ယဉ်ကျေးမှု' : 'Cultural';
      case HolidayType.international:
        return my ? 'နိုင်ငံတကာ' : 'International';
      case HolidayType.observance:
        return my ? 'အထိမ်းအမှတ်' : 'Observance';
    }
  }
}

/// Next occurrence of [h] on or after [now], or `null` for
/// variable-date holidays (Eid, Deepavali, Chinese New Year, Shan New
/// Year) — their date is announced annually and must never be guessed.
/// The old code fell back to 1/1 of next year, which displayed a fake
/// date; callers must handle the `null` case explicitly.
DateTime? nextOccurrence(Holiday h, DateTime now) => holidayNextDate(h, now);

/// Holidays sorted upcoming-first; variable-date holidays sort last
/// (after every dated holiday), in their original order.
List<Holiday> sortHolidaysByNextOccurrence(List<Holiday> input, DateTime now) {
  final list = List<Holiday>.of(input);
  list.sort((a, b) {
    if (a.isVariableDate && !b.isVariableDate) return 1;
    if (!a.isVariableDate && b.isVariableDate) return -1;
    if (a.isVariableDate && b.isVariableDate) return 0;
    return nextOccurrence(a, now)!.compareTo(nextOccurrence(b, now)!);
  });
  return list;
}
