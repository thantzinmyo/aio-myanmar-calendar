import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/holidays.dart';
import '../services/calendar_service.dart';
import '../services/event_service.dart';
import '../services/good_days_service.dart';
import '../services/notes_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import 'day_detail_screen.dart';
import 'good_days_screen.dart';
import 'holidays_screen.dart';
import 'merit_screen.dart';
import 'notes_screen.dart';

/// Views hub (like the reference app's Views screen): Week, Myanmar
/// Month, Agenda, Day View, Merit diary, Notes; Explore: Holidays,
/// Good days. Reached from Home — the bottom nav keeps its 6 tabs.
class ViewsScreen extends StatelessWidget {
  const ViewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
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
          _sectionTitle(my ? 'Views' : 'Views'),
          _tile(context, Icons.view_week, my ? 'အပတ်စဉ်' : 'Week',
              my ? '၇ ရက် — မြန်မာရက် နှင့် လအခြေအနေ' : '7 days with Myanmar dates and moon',
              () => _open(context, const WeekViewScreen())),
          _tile(context, Icons.calendar_month, my ? 'မြန်မာလ' : 'Myanmar Month',
              my ? 'လဆန်း နှင့် လဆုတ် အလိုက်' : 'By waxing and waning fortnights',
              () => _open(context, const MyanmarMonthViewScreen())),
          _tile(context, Icons.list_alt, my ? 'Agenda' : 'Agenda',
              my ? 'လာမည့် ရက် ၃၀ — ပိတ်ရက်၊ ဥပုသ်၊ လ၊ အဖြစ်အပျက်' : 'Next 30 days: holidays, Sabbath, moon, events',
              () => _open(context, const AgendaViewScreen())),
          _tile(context, Icons.today, my ? 'နေ့အလိုက် ကြည့်ရန်' : 'Day View',
              my ? 'ရက်ရွေးပြီး နေ့အသေးစိတ် ကြည့်ရန်' : 'Pick a date to see its details',
              () => _pickDay(context)),
          _tile(context, Icons.volunteer_activism, my ? 'ကုသိုလ် မှတ်တမ်း' : 'Merit diary',
              my ? 'လှူဒါန်းမှု၊ သီလ၊ တရားထိုင်မှတ်တမ်း' : 'Donations, precepts, meditation log',
              () => _open(context, const MeritScreen())),
          _tile(context, Icons.note_alt, my ? 'မှတ်စုများ' : 'Notes',
              my ? 'နေ့စွဲ အလိုက် မှတ်စုများ' : 'Notes attached to dates',
              () => _open(context, const NotesScreen())),
          const SizedBox(height: 16),
          _sectionTitle(my ? 'Explore' : 'Explore'),
          _tile(context, Icons.celebration, my ? 'ပိတ်ရက်များ' : 'Holidays',
              my
                  ? 'အများပြည်သူ ပိတ်ရက် $publicCount ရက်'
                  : '$publicCount public holidays',
              () => _open(context, const HolidaysScreen())),
          _tile(context, Icons.star, my ? 'ရက်ကောင်းများ' : 'Good days',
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
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final content = ListTile(
      leading: CircleAvatar(
        backgroundColor: theme.accent,
        child: Icon(icon, color: textOn(theme.accent)),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: theme.onSurface.withValues(alpha: 0.85),
        ),
      ),
      trailing: Icon(Icons.chevron_right,
          color: theme.onSurface.withValues(alpha: 0.85)),
      onTap: onTap,
    );
    if (theme.isGlass) {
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
    final theme = themeById(settings.themeId);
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
              leading: CircleAvatar(
                backgroundColor: theme.accent,
                child: Text(
                  '${d.day}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: textOn(theme.accent),
                  ),
                ),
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
    final calTheme = themeById(context.read<AppSettings>().themeId);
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
                        leading: CircleAvatar(
                          backgroundColor:
                              themeById(settings.themeId).accent,
                          child: Text(
                            '${r.date.day}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: textOn(
                                  themeById(settings.themeId).accent),
                            ),
                          ),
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
                            color: themeById(settings.themeId)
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
