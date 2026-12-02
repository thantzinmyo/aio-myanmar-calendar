import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/holidays.dart';
import '../layouts/grid_layouts.dart';
import '../services/calendar_service.dart';
import '../services/event_service.dart';
import '../services/notes_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import '../widgets/month_grid.dart';
import 'day_detail_screen.dart';
import 'views_screen.dart';

/// Home calendar: month grid with Myanmar + Western dates together.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late DateTime _shownMonth;
  DateTime? _selected;
  List<DateTime> _eventDays = [];
  final _eventService = EventService();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _shownMonth = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    final from = DateTime(_shownMonth.year, _shownMonth.month - 1, 1);
    final to = DateTime(_shownMonth.year, _shownMonth.month + 2, 0);
    final events = await _eventService.upcoming(from, to.difference(from).inDays + 1);
    // Notes also mark their day with a dot.
    final noteDays = await const NotesService().datesWithNotes();
    if (!mounted) return;
    setState(() {
      _eventDays = [
        ...events.map((e) => DateTime(e.start.year, e.start.month, e.start.day)),
        ...noteDays,
      ];
    });
  }

  void _shiftMonth(int delta) {
    setState(() {
      _shownMonth = DateTime(_shownMonth.year, _shownMonth.month + delta);
    });
    _loadEvents();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final layout = layoutById(settings.layoutId);
    final my = settings.isMyanmar;
    final today = CalendarService.dayFor(DateTime.now());
    final holidayDays = holidaysInMonth(_shownMonth.year, _shownMonth.month)
        .map((h) => DateTime(
              _shownMonth.year,
              _shownMonth.month,
              h.westernDay ?? 1,
            ))
        .toSet();
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'AIO မြန်မာ ပြက္ခဒိန်' : 'AIO Myanmar Calendar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.dashboard),
            tooltip: my ? 'ရှုထောင့်များ' : 'Views',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ViewsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: my ? 'ဒီနေ့' : 'Today',
            onPressed: () {
              final now = DateTime.now();
              setState(() {
                _shownMonth = DateTime(now.year, now.month);
                _selected = DateTime(now.year, now.month, now.day);
              });
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.grid_view),
            tooltip: my ? 'အပြင်အဆင်' : 'Layout',
            onSelected: (id) => settings.setLayout(id),
            itemBuilder: (_) => allGridLayouts
                .map((l) => PopupMenuItem<String>(
                      value: l.style.name,
                      child: Text(my ? l.nameMy : l.nameEn),
                    ))
                .toList(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _todayHero(theme, today, my),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shiftMonth(-1),
              ),
              InkWell(
                onTap: () => _pickMonth(context),
                child: Text(
                  '${_shownMonth.year} — ${_monthName(_shownMonth.month, my)}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: theme.onSurface,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _shiftMonth(1),
              ),
            ],
          ),
          GlassCard(
            padding: const EdgeInsets.all(8),
            borderRadius: 16,
            child: MonthGrid(
              year: _shownMonth.year,
            month: _shownMonth.month,
            theme: theme,
            layout: layout,
            eventDays: _eventDays.toSet(),
            holidayDays: holidayDays,
            selectedDay: _selected,
            onDayTap: (d) {
              setState(() => _selected = d);
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DayDetailScreen(date: d),
                ),
              );
            },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            my
                ? 'အပြင်အဆင်: ${layout.nameMy}  |  Theme: ${theme.nameMy}'
                : 'Layout: ${layout.nameEn}  |  Theme: ${theme.nameEn}',
            // Contrast pass: pale-gold accent on the light background
            // was nearly invisible (contrast ~2.1); dark-gold text form.
            style: TextStyle(
              color: theme.accentText,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _legend(theme, my),
        ],
      ),
    );
  }

  Widget _todayHero(CalendarTheme theme, MyanmarDay today, bool my) {
    final nextFull = CalendarService.nextFullMoon(DateTime.now());
    final fullIn = nextFull == null
        ? null
        : nextFull.difference(DateTime.now()).inDays;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          my ? 'ဒီနေ့' : 'Today',
          // Dark text on the gold hero card: gold-on-gold was unreadable.
          style: const TextStyle(
            color: Color(0xFF5C4300),
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          today.formattedMyanmar.isNotEmpty
              ? today.formattedMyanmar
              : '${today.myanmarYear} ${myanmarMonthNamesMy[today.myanmarMonth - 1]} ${today.myanmarDay} ရက်',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
        Text(
          '${DateTime.now().day} ${_monthName(DateTime.now().month, my)} ${DateTime.now().year}',
          style: const TextStyle(
            color: Color(0xFF333333),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.schedule, size: 14, color: Color(0xFF5C4300)),
            const SizedBox(width: 4),
            LiveClock(
              label: my ? 'အချိန်' : 'Time',
              style: const TextStyle(
                color: Color(0xFF333333),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        if (today.isSabbath)
          Chip(
            label: Text(
              my ? 'ဥပုသ် နေ့' : 'Sabbath day',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
        if (fullIn != null)
          Text(
            my
                ? 'လပြည့်နေ့အထိ $fullIn ရက် လိုပါသေးတယ်'
                : '$fullIn days to full moon',
            style: const TextStyle(
              color: Color(0xFF333333),
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
    // Soft Glass: frosted gold-tinted hero; other themes: solid gold card.
    if (theme.isGlass) {
      return GlassCard(
        color: const Color(0xFFD4AF37),
        child: content,
      );
    }
    return Card(
      color: theme.primary,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: content,
      ),
    );
  }

  Widget _legend(CalendarTheme theme, bool my) {
    Widget dot(Color c, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: theme.onSurface,
              ),
            ),
          ],
        );
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 16,
      children: [
        dot(theme.sabbathColor, my ? 'ဥပုသ်' : 'Sabbath'),
        dot(theme.holidayColor, my ? 'ပိတ်ရက်' : 'Holiday'),
        dot(theme.accent, my ? 'အဖြစ်အပျက်' : 'Event'),
        ],
      ),
    );
  }

  Future<void> _pickMonth(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _shownMonth,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked != null) {
      setState(() => _shownMonth = DateTime(picked.year, picked.month));
      _loadEvents();
    }
  }

  String _monthName(int m, bool my) {
    const en = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    const myNames = [
      'ဇန်နဝါရီ', 'ဖေဖော်ဝါရီ', 'မတ်', 'ဧပြီ', 'မေ', 'ဇွန်',
      'ဇူလိုင်', 'သြဂုတ်', 'စက်တင်ဘာ', 'အောက်တိုဘာ', 'နိုဝင်ဘာ', 'ဒီဇင်ဘာ',
    ];
    return my ? myNames[m - 1] : en[m - 1];
  }
}
