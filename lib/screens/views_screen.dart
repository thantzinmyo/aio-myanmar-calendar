import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/holidays.dart';
import '../layouts/grid_layouts.dart';
import '../services/calendar_service.dart';
import '../services/event_service.dart';
import '../services/good_days_service.dart';
import '../services/notes_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../utils/date_utils.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_icon.dart';
import '../widgets/live_clock.dart';
import '../widgets/month_grid.dart';
import 'day_detail_screen.dart';
import 'good_days_screen.dart';
import 'holidays_screen.dart';
import 'merit_screen.dart';
import 'notes_screen.dart';
import 'people_screen.dart';

/// Views hub (like the reference app's Views screen): CALENDAR section
/// (Year View, Week, Myanmar Month, Agenda, Day View, Buddhist Lent,
/// People, Merit diary, Notes); EXPLORE section (Holidays with its
/// count badge, Good days). A bottom-nav tab since v1.4.0 — reached
/// from Home through the Views tab, not the AppBar.
class ViewsScreen extends StatelessWidget {
  const ViewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    final publicCount = allHolidays
        .where((h) => h.type == HolidayType.public && !h.isVariableDate)
        .length;
    final goodCount = goodDaysInRange(LiveClock.now(), 30).length;
    return Scaffold(
      appBar: AppBar(title: Text(my ? 'ရှုထောင့်များ' : 'Views')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _sectionTitle(my ? 'ပြက္ခဒိန်' : 'CALENDAR'),
          _tile(context, Icons.calendar_view_month, theme.primary, my ? 'နှစ်အလိုက်' : 'Year View',
              my ? '၁၂ လ — ပိတ်ရက်အရေအတွက်နှင့်အတူ' : 'All 12 months with holiday counts',
              () => _open(context, const YearViewScreen())),
          _tile(context, Icons.view_week, theme.accent, my ? 'အပတ်စဉ်' : 'Week',
              my ? '၇ ရက် — မြန်မာရက် နှင့် လအခြေအနေ' : '7 days with Myanmar dates and moon',
              () => _open(context, const WeekViewScreen())),
          _tile(context, Icons.calendar_month, theme.sabbathColor, my ? 'မြန်မာလ' : 'Myanmar Month',
              my ? 'လဆန်း နှင့် လဆုတ် အလိုက်' : 'By waxing and waning fortnights',
              () => _open(context, const MyanmarMonthViewScreen())),
          _tile(context, Icons.list_alt, theme.todayColor, my ? 'Agenda' : 'Agenda',
              my ? 'လာမည့် ရက် ၃၀ — ပိတ်ရက်၊ ဥပုသ်၊ လ၊ အဖြစ်အပျက်' : 'Next 30 days: holidays, Sabbath, moon, events',
              () => _open(context, const AgendaViewScreen())),
          _tile(context, Icons.today, theme.yatyazaColor, my ? 'နေ့အလိုက် ကြည့်ရန်' : 'Day View',
              my ? 'ရက်ရွေးပြီး နေ့အသေးစိတ် ကြည့်ရန်' : 'Pick a date to see its details',
              () => _pickDay(context)),
          _tile(context, Icons.nights_stay, theme.pyathadaColor, my ? 'ဝါတွင်း' : 'Buddhist Lent',
              my ? 'ဝါတွင်းကာလ — ဥပုသ် နှင့် လပြည့်များ' : 'Lent days, Sabbaths and full moons',
              () => _open(context, const LentViewScreen())),
          _tile(context, Icons.cake, theme.holidayColor, my ? 'လူများ' : 'People',
              my ? 'မွေးနေ့များ၊ အသက်နှင့် မွေးဖွားရာဇာ' : 'Birthdays, ages and birth signs',
              () => _open(context, const PeopleScreen())),
          _tile(context, Icons.volunteer_activism, theme.sabbathColor, my ? 'ကုသိုလ် မှတ်တမ်း' : 'Merit diary',
              my ? 'လှူဒါန်းမှု၊ သီလ၊ တရားထိုင်မှတ်တမ်း' : 'Donations, precepts, meditation log',
              () => _open(context, const MeritScreen())),
          _tile(context, Icons.note_alt, theme.accent, my ? 'မှတ်စုများ' : 'Notes',
              my ? 'နေ့စွဲ အလိုက် မှတ်စုများ' : 'Notes attached to dates',
              () => _open(context, const NotesScreen())),
          const SizedBox(height: 16),
          _sectionTitle(my ? 'ရှာဖွေရန်' : 'EXPLORE'),
          _tile(context, Icons.celebration, theme.holidayColor, my ? 'ပိတ်ရက်များ' : 'Holidays',
              my
                  ? 'အများပြည်သူ ပိတ်ရက် $publicCount ရက်'
                  : '$publicCount public holidays',
              () => _open(context, const HolidaysScreen()),
              badge: '$publicCount'),
          _tile(context, Icons.star, theme.yatyazaColor, my ? 'ရက်ကောင်းများ' : 'Good days',
              my
                  ? 'လာမည့် ရက် ၃၀ တွင် ရက်ရာဇာ $goodCount ရက်'
                  : '$goodCount yatyaza days in the next 30 days',
              () => _open(context, const GoodDaysScreen())),
        ],
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  Future<void> _pickDay(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: LiveClock.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked != null && context.mounted) {
      _open(context, DayDetailScreen(date: picked));
    }
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      );

  Widget _tile(
    BuildContext context,
    IconData icon,
    Color color,
    String title,
    String subtitle,
    VoidCallback onTap, {
    String? badge,
  }) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final content = ListTile(
      leading: SectionIcon(color: color, icon: icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: theme.onSurface.withValues(alpha: 0.85),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.onSurface.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: theme.onSurface,
                ),
              ),
            ),
          Icon(Icons.chevron_right,
              color: theme.onSurface.withValues(alpha: 0.85)),
        ],
      ),
      onTap: onTap,
    );
    if (theme.isGlass && settings.useGlass) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GlassCard(padding: EdgeInsets.zero, child: content),
      );
    }
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: content,
    );
  }
}

/// Week view: 7 days from the week start, with Myanmar dates + moon.
class WeekViewScreen extends StatelessWidget {
  const WeekViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    final now = LiveClock.now();
    final startOffset = (now.weekday - settings.weekStart + 7) % 7;
    final monday = DateTime(now.year, now.month, now.day - startOffset);
    const weekdayMy = ['တနင်္လာ', 'အင်္ဂါ', 'ဗုဒ္ဓဟူး', 'ကြာသပတေး', 'သောကြာ', 'စနေ', 'တနင်္ဂနွေ'];
    const weekdayEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Scaffold(
      appBar: AppBar(title: Text(my ? 'အပတ်စဉ်' : 'Week')),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: 7,
        itemBuilder: (_, i) {
          final d = monday.add(Duration(days: i));
          final day = CalendarService.dayFor(d);
          final isToday = d.year == now.year && d.month == now.month && d.day == now.day;
          final weekdayIndex = (settings.weekStart + i - 1) % 7;
          // Contrast pass: the "today" row sits on the theme primary
          // fill — textOn picks dark-on-light / white-on-dark per
          // palette (dark text on Ruby/Royal primary was unreadable).
          final onFill = isToday ? textOn(theme.primary) : theme.onSurface;
          return GlassCard(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: EdgeInsets.zero,
            color: isToday ? theme.primary : null,
            child: ListTile(
              leading: SectionNumber(
                color: theme.accent,
                text: '${d.day}',
              ),
              title: Text(
                '${my ? weekdayMy[weekdayIndex] : weekdayEn[weekdayIndex]} — ${day.formattedMyanmar.isNotEmpty ? day.formattedMyanmar : '${day.myanmarYear} ${myanmarMonthNamesMy[day.myanmarMonth - 1]} ${day.myanmarDay} ရက်'}',
                style: TextStyle(fontWeight: FontWeight.w700, color: onFill),
              ),
              subtitle: Text(
                '${d.day}/${d.month}/${d.year}'
                '${day.isSabbath ? (my ? ' | ဥပုသ်' : ' | Sabbath') : ''}'
                '${day.isFullMoon ? (my ? ' | လပြည့်' : ' | Full moon') : ''}'
                '${day.isNewMoon ? (my ? ' | လကွယ်' : ' | New moon') : ''}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: onFill.withValues(alpha: 0.9),
                ),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => DayDetailScreen(date: d)),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Myanmar Month view: the current Myanmar month laid out by its waxing
/// and waning fortnights.
class MyanmarMonthViewScreen extends StatelessWidget {
  const MyanmarMonthViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    final now = LiveClock.now();
    final today = CalendarService.dayFor(now);
    // Find the western date of Myanmar day 1 of this month.
    var start = DateTime(now.year, now.month, now.day);
    for (var i = 0; i < 32; i++) {
      final day = CalendarService.dayFor(start);
      if (day.myanmarMonth == today.myanmarMonth && day.myanmarDay == 1) break;
      start = start.subtract(const Duration(days: 1));
    }
    final days = <MyanmarDay>[];
    for (var i = 0; i < 30; i++) {
      final day = CalendarService.dayFor(start.add(Duration(days: i)));
      if (day.myanmarMonth != today.myanmarMonth) break;
      days.add(day);
    }
    final waxing = days.where((d) => d.myanmarDay <= 15).toList();
    final waning = days.where((d) => d.myanmarDay > 15).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          my
              ? '${today.myanmarYear} ${myanmarMonthNamesMy[today.myanmarMonth - 1]}'
              : '${today.myanmarYear} ${myanmarMonthNamesEn[today.myanmarMonth - 1]}',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _fortnight(context, my ? 'လဆန်း' : 'Waxing', waxing, my),
          const SizedBox(height: 16),
          _fortnight(context, my ? 'လဆုတ်' : 'Waning', waning, my),
        ],
      ),
    );
  }

  Widget _fortnight(
      BuildContext context, String title, List<MyanmarDay> days, bool my) {
    // Contrast pass: "today" cells sit on the primary fill.
    final calTheme = context.read<AppSettings>().currentTheme;
    final onFill = textOn(calTheme.primary);
    final onSurface = calTheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.85,
          ),
          itemCount: days.length,
          itemBuilder: (_, i) {
            final d = days[i];
            final isToday = d.western.year == LiveClock.now().year &&
                d.western.month == LiveClock.now().month &&
                d.western.day == LiveClock.now().day;
            return InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DayDetailScreen(date: d.western),
                ),
              ),
              child: Container(
                decoration: glassDecoration(
                  context,
                  color: isToday
                      ? Theme.of(context).colorScheme.primary
                      : null,
                  radius: 12,
                  borderColor: Theme.of(context).dividerColor,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${d.fortnightDay}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: isToday ? onFill : onSurface,
                      ),
                    ),
                    Text(
                      '${d.western.day}/${d.western.month}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isToday
                            ? onFill.withValues(alpha: 0.9)
                            : onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                    if (d.isFullMoon || d.isNewMoon)
                      Text(
                        d.isFullMoon
                            ? (my ? 'လပြည့်' : 'Full')
                            : (my ? 'လကွယ်' : 'New'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isToday ? onFill : onSurface,
                        ),
                      ),
                    if (d.isSabbath)
                      Text(
                        my ? 'ဥပုသ်' : 'Sabbath',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isToday ? onFill : onSurface,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Agenda: coming holidays, Sabbath days, moon days and events
/// for the next 30 days.
class AgendaViewScreen extends StatefulWidget {
  const AgendaViewScreen({super.key});

  @override
  State<AgendaViewScreen> createState() => _AgendaViewScreenState();
}

class _AgendaViewScreenState extends State<AgendaViewScreen> {
  final _eventService = const EventService();
  final _notesService = const NotesService();
  List<_AgendaRow> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = LiveClock.now();
    final events = await _eventService.upcoming(now, 30);
    final noteDays = await _notesService.datesWithNotes();
    final rows = <_AgendaRow>[];
    for (var i = 0; i < 30; i++) {
      final d = DateTime(now.year, now.month, now.day + i);
      final day = CalendarService.dayFor(d);
      final holidays = holidaysOnWestern(d);
      final dayEvents =
          events.where((e) => e.occursOn(d)).toList();
      final hasNote = noteDays.contains(DateTime(d.year, d.month, d.day));
      if (holidays.isEmpty &&
          !day.isSabbath &&
          !day.isFullMoon &&
          !day.isNewMoon &&
          dayEvents.isEmpty &&
          !hasNote) {
        continue;
      }
      final labels = <String>[];
      for (final h in holidays) {
        labels.add(h.nameMy);
      }
      if (day.isSabbath) labels.add('ဥပုသ်');
      if (day.isFullMoon) labels.add('လပြည့်');
      if (day.isNewMoon) labels.add('လကွယ်');
      for (final e in dayEvents) {
        labels.add(e.title);
      }
      if (hasNote) labels.add('မှတ်စု');
      rows.add(_AgendaRow(date: d, day: day, labels: labels));
    }
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(title: Text(my ? 'Agenda — လာမည့် ရက် ၃၀' : 'Agenda — next 30 days')),
      body: _loading
          ? const GlassLoading()
          : _rows.isEmpty
              ? GlassEmptyState(icon: Icons.event_available, text: my ? 'ဘာမှ မရှိပါ' : 'Nothing coming up')
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _rows.length,
                  itemBuilder: (_, i) {
                    final r = _rows[i];
                    return GlassCard(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: SectionNumber(
                          color: settings.currentTheme.accent,
                          text: '${r.date.day}',
                        ),
                        title: Text(
                          r.labels.join(' | '),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${r.date.day}/${r.date.month}/${r.date.year} — '
                          '${r.day.formattedMyanmar.isNotEmpty ? r.day.formattedMyanmar : ''}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: settings.currentTheme
                                .onSurface
                                .withValues(alpha: 0.85),
                          ),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DayDetailScreen(date: r.date),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _AgendaRow {
  final DateTime date;
  final MyanmarDay day;
  final List<String> labels;

  const _AgendaRow({required this.date, required this.day, required this.labels});
}

/// Western month names in Burmese, for the Year view.
const List<String> _westernMonthNamesMy = <String>[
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

const List<String> _westernMonthNamesEn = <String>[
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

/// Holiday days of one Western month (distinct days with a public,
/// religious or cultural holiday, Western-fixed or Myanmar-fixed).
Set<int> _holidayDaysOfMonth(int year, int month) {
  final days = <int>{};
  final count = DateTime(year, month + 1, 0).day;
  for (var d = 1; d <= count; d++) {
    final date = DateTime(year, month, d);
    if (holidaysOnWestern(date).isNotEmpty ||
        CalendarService.dayFor(date).holidays.isNotEmpty) {
      days.add(d);
    }
  }
  return days;
}

/// Year view: all 12 months with holiday counts; tap a month to open
/// it as a full grid (reference: the mCal Views hub "Year View").
class YearViewScreen extends StatefulWidget {
  const YearViewScreen({super.key});

  @override
  State<YearViewScreen> createState() => _YearViewScreenState();
}

class _YearViewScreenState extends State<YearViewScreen> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = LiveClock.now().year;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    final now = LiveClock.now();
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? '$_year ခုနှစ်' : 'Year $_year'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: my ? 'ရှေ့နှစ်' : 'Previous year',
            onPressed: () => setState(() => _year -= 1),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: my ? 'နောက်နှစ်' : 'Next year',
            onPressed: () => setState(() => _year += 1),
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.92,
        ),
        itemCount: 12,
        itemBuilder: (context, i) {
          final month = i + 1;
          final holidayDays = _holidayDaysOfMonth(_year, month);
          final daysInMonth = DateTime(_year, month + 1, 0).day;
          final name = my
              ? _westernMonthNamesMy[month - 1]
              : _westernMonthNamesEn[month - 1];
          return GlassCard(
            padding: const EdgeInsets.all(10),
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MonthViewScreen(year: _year, month: month),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    my
                        ? 'ပိတ်ရက် ${holidayDays.length} ရက်'
                        : '${holidayDays.length} holidays',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.onSurface.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 2,
                        crossAxisSpacing: 2,
                      ),
                      itemCount: daysInMonth,
                      itemBuilder: (_, d) {
                        final day = d + 1;
                        final isToday = _year == now.year &&
                            month == now.month &&
                            day == now.day;
                        final isHoliday = holidayDays.contains(day);
                        return Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isToday ? theme.todayColor : null,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '$day',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  isToday ? FontWeight.w800 : FontWeight.w600,
                              color: isToday
                                  ? textOn(theme.todayColor)
                                  : isHoliday
                                      ? theme.holidayColor
                                      : theme.onSurface,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One Western month as a full grid (opened from the Year view).
class MonthViewScreen extends StatelessWidget {
  final int year;
  final int month;

  const MonthViewScreen({super.key, required this.year, required this.month});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    final layout = allGridLayouts.firstWhere(
      (l) => l.style == GridLayoutStyle.almanac,
      orElse: () => allGridLayouts.first,
    );
    final holidayDays = holidaysInMonth(year, month)
        .map((h) {
          if (h.westernMonth != null && h.westernDay != null) {
            return DateTime(year, h.westernMonth!, h.westernDay!);
          }
          if (h.myanmarMonth != null && h.myanmarDay != null) {
            return CalendarService.myanmarToWestern(
              year,
              h.myanmarMonth!,
              h.myanmarDay!,
            );
          }
          return null;
        })
        .whereType<DateTime>()
        .toSet();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          my
              ? '${_westernMonthNamesMy[month - 1]} $year'
              : '${_westernMonthNamesEn[month - 1]} $year',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: MonthGrid(
          year: year,
          month: month,
          theme: theme,
          layout: layout,
          holidayDays: holidayDays,
          onDayTap: (d) => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DayDetailScreen(date: d),
            ),
          ),
        ),
      ),
    );
  }
}

/// Buddhist Lent (ဝါတွင်း): from the full moon of Waso (Myanmar
/// month 4) to the full moon of Thadingyut (Myanmar month 7).
/// Pure computation, tested in test/views_gaps_test.dart.
({DateTime start, DateTime end, List<DateTime> sabbaths, List<DateTime> fullMoons})
    lentPeriod(int year) {
  DateTime? start;
  DateTime? end;
  final fullMoons = <DateTime>[];
  // Lent falls in Jun–Nov; scan the whole span once.
  var d = DateTime(year, 6, 1);
  final last = DateTime(year, 11, 30);
  while (!d.isAfter(last)) {
    final day = CalendarService.dayFor(d);
    if (day.moonPhase == 'full' && day.myanmarMonth == 4 && start == null) {
      start = d;
    }
    if (day.moonPhase == 'full' && day.myanmarMonth == 7 && end == null) {
      end = d;
    }
    d = d.add(const Duration(days: 1));
  }
  // Fall back to the year's first Waso/Thadingyut full moons if the
  // scan window missed them (never expected — the window covers Jun–Nov).
  start ??= DateTime(year, 7, 1);
  end ??= DateTime(year, 10, 1);
  final sabbaths = <DateTime>[];
  var s = start;
  while (!s.isAfter(end)) {
    final day = CalendarService.dayFor(s);
    if (day.moonPhase == 'full') fullMoons.add(s);
    if (day.isSabbath) sabbaths.add(s);
    s = s.add(const Duration(days: 1));
  }
  return (start: start, end: end, sabbaths: sabbaths, fullMoons: fullMoons);
}

/// Buddhist Lent view: the Lent season's span, its Sabbaths and its
/// full moons (reference: the mCal Views hub "Buddhist Lent").
class LentViewScreen extends StatefulWidget {
  const LentViewScreen({super.key});

  @override
  State<LentViewScreen> createState() => _LentViewScreenState();
}

class _LentViewScreenState extends State<LentViewScreen> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = LiveClock.now().year;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    final lent = lentPeriod(_year);
    final days = lent.end.difference(lent.start).inDays + 1;
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'ဝါတွင်း $_year' : 'Buddhist Lent $_year'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: my ? 'ရှေ့နှစ်' : 'Previous year',
            onPressed: () => setState(() => _year -= 1),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: my ? 'နောက်နှစ်' : 'Next year',
            onPressed: () => setState(() => _year += 1),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  my ? 'ဝါတွင်း ကာလ' : 'Lent season',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  my
                      ? '${formatWestern(lent.start)} မှ ${formatWestern(lent.end)} အထိ | $days ရက်'
                      : '${formatWestern(lent.start)} – ${formatWestern(lent.end)} | $days days',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.onSurface.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  my
                      ? 'ဝါဆို လပြည့် မှ သီတင်းကျွတ် လပြည့် အထိ'
                      : 'From the Waso full moon to the Thadingyut full moon',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.onSurface.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _lentSection(
            context,
            theme,
            my ? 'ဥပုသ် နေ့များ (${lent.sabbaths.length})' : 'Sabbath days (${lent.sabbaths.length})',
            lent.sabbaths,
            my,
          ),
          const SizedBox(height: 12),
          _lentSection(
            context,
            theme,
            my ? 'လပြည့် နေ့များ (${lent.fullMoons.length})' : 'Full moons (${lent.fullMoons.length})',
            lent.fullMoons,
            my,
          ),
        ],
      ),
    );
  }

  Widget _lentSection(
    BuildContext context,
    CalendarTheme theme,
    String title,
    List<DateTime> dates,
    bool my,
  ) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          ...dates.map((d) {
            final day = CalendarService.dayFor(d);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: SectionNumber(
                color: theme.accent,
                text: '${d.day}',
                size: 32,
                fontSize: 12,
              ),
              title: Text(
                formatWestern(d),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                day.formattedMyanmar.isNotEmpty
                    ? day.formattedMyanmar
                    : '${day.myanmarYear} ${myanmarMonthNamesMy[day.myanmarMonth - 1]} ${day.myanmarDay} ရက်',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: theme.onSurface.withValues(alpha: 0.85),
                ),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DayDetailScreen(date: d),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
