import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/holidays.dart';
import '../layouts/grid_layouts.dart';
import '../services/calendar_service.dart';
import '../services/day_types.dart';
import '../services/event_service.dart';
import '../services/install_service.dart';
import '../services/notes_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import '../widgets/month_grid.dart';
import 'day_detail_screen.dart';
import 'search_screen.dart';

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
  // One-tap PWA install (web only): Chrome fires beforeinstallprompt
  // shortly after load, sometimes after the first paint, so the screen
  // polls briefly instead of checking once in initState.
  bool _canInstall = false;
  bool _installing = false;
  Timer? _installPoll;
  int _installPollTries = 0;

  @override
  void initState() {
    super.initState();
    final now = LiveClock.now();
    _shownMonth = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
    _loadEvents();
    if (kIsWeb) _startInstallPoll();
  }

  @override
  void dispose() {
    _installPoll?.cancel();
    super.dispose();
  }

  void _startInstallPoll() {
    if (_checkInstall()) return;
    _installPoll = Timer.periodic(const Duration(seconds: 2), (_) {
      _installPollTries++;
      if (_checkInstall() || _installPollTries >= 15) {
        _installPoll?.cancel();
        _installPoll = null;
      }
    });
  }

  /// Re-reads the stored install prompt; returns true when installable.
  bool _checkInstall() {
    final can = InstallService.canInstall;
    if (can != _canInstall && mounted) {
      setState(() => _canInstall = can);
    }
    return can;
  }

  Future<void> _promptInstall(bool my) async {
    if (_installing) return;
    setState(() => _installing = true);
    final outcome = await InstallService.promptInstall();
    if (!mounted) return;
    setState(() {
      _installing = false;
      // The prompt is one-shot: after it is shown the stored event is
      // cleared, so the button hides itself.
      _canInstall = InstallService.canInstall;
    });
    if (outcome == 'accepted') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(my ? 'App Install လုပ်ပြီးပါပြီ' : 'App installed'),
        ),
      );
    }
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
    final theme = settings.currentTheme;
    final layout = layoutById(settings.layoutId);
    final my = settings.isMyanmar;
    final today = CalendarService.dayFor(LiveClock.now());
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
          // Search lives in the top bar now (Views moved to the
          // bottom nav). Opens the same search screen as the bar
          // below the hero; the title still fits beside 3 actions.
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: my ? 'ရှာဖွေရန်' : 'Search',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SearchScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: my ? 'ဒီနေ့' : 'Today',
            onPressed: () {
              final now = LiveClock.now();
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
          _todayHero(theme, today, my, settings.useGlass),
          if (kIsWeb && _canInstall) ...[
            const SizedBox(height: 12),
            _installButton(theme, my),
          ],
          const SizedBox(height: 12),
          _searchBar(theme, my),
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
            showHolidays: settings.showHolidays,
            showSabbath: settings.showSabbath,
            showAstrology: settings.showAstrology,
            showWesternDates: settings.showWesternDates,
            showMyanmarDates: settings.showMyanmarDates,
            useGlass: settings.useGlass,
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
          _legend(theme, my, settings),
        ],
      ),
    );
  }

  Widget _todayHero(
    CalendarTheme theme,
    MyanmarDay today,
    bool my,
    bool useGlass,
  ) {
    // Hero fill follows the theme's primary colour (gold on AIO Gold,
    // green on Jade, red on Red...) — the old hardcoded gold fill
    // stayed gold on every theme while the rest of the UI followed the
    // palette. Hero text uses textOn() so it reads on every primary.
    final heroFill = theme.primary;
    final heroText = textOn(heroFill);
    final todayHoliday = today.holidays.isNotEmpty ||
        holidaysOnWestern(LiveClock.now()).isNotEmpty;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          my ? 'ဒီနေ့' : 'Today',
          // Dark text on the gold hero card: gold-on-gold was unreadable.
          style: TextStyle(
            color: heroText,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          today.formattedMyanmar.isNotEmpty
              ? today.formattedMyanmar
              : '${today.myanmarYear} ${myanmarMonthNamesMy[today.myanmarMonth - 1]} ${today.myanmarDay} ရက်',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: heroText,
          ),
        ),
        Text(
          '${LiveClock.now().day} ${_monthName(LiveClock.now().month, my)} ${LiveClock.now().year}',
          style: TextStyle(
            color: heroText,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.schedule, size: 14, color: heroText),
            const SizedBox(width: 4),
            LiveClock(
              label: my ? 'အချိန်' : 'Time',
              style: TextStyle(
                color: heroText,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Day-type pills AND the days-to-full-moon countdown: the
        // countdown line was dropped in v1.2.0 when the pills arrived
        // — both belong in the hero (pills say what today IS, the
        // countdown says when the next full moon comes).
        DayTypePills(
          theme: theme,
          day: today,
          isHoliday: todayHoliday,
          heroText: heroText,
          my: my,
        ),
        const SizedBox(height: 6),
        _fullMoonCountdown(theme, heroText, my),
      ],
    );
    // Glass is the design language on every palette: frosted hero
    // on all themes (see app_themes.dart).
    if (theme.isGlass && useGlass) {
      return GlassCard(
        color: heroFill,
        child: content,
      );
    }
    return Card(
      color: heroFill,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: content,
      ),
    );
  }

  /// Days-to-full-moon countdown under the day-type pills:
  /// "လပြည့်နေ့အထိ X ရက်" (whole days from now, like the old hero
  /// line and the Moon widget), or "ဒီနေ့ လပြည့်နေ့" on the day
  /// itself. Hidden only when no full moon is found in 40 days.
  Widget _fullMoonCountdown(CalendarTheme theme, Color heroText, bool my) {
    final nextFull = CalendarService.nextFullMoon(LiveClock.now());
    if (nextFull == null) return const SizedBox.shrink();
    final days = nextFull.difference(LiveClock.now()).inDays;
    final String label;
    if (days <= 0) {
      label = my ? 'ဒီနေ့ လပြည့်နေ့' : 'Full moon today';
    } else {
      label = my ? 'လပြည့်နေ့အထိ $days ရက်' : 'Full moon in $days days';
    }
    return Row(
      children: [
        Icon(Icons.nightlight_round, size: 14, color: heroText),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: heroText,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  /// One-tap PWA install button (web only, shown only while Chrome
  /// holds a deferred install prompt). Gold fill + readable text, the
  /// same treatment as the hero card, so it fits the glass look.
  Widget _installButton(CalendarTheme theme, bool my) {
    final fill = theme.primary;
    final fg = textOn(fill);
    return GlassCard(
      color: fill,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: 16,
      child: InkWell(
        onTap: _installing ? null : () => _promptInstall(my),
        borderRadius: BorderRadius.circular(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_installing)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: fg),
              )
            else
              Icon(Icons.download, color: fg),
            const SizedBox(width: 8),
            Text(
              my ? 'App Install လုပ်မယ်' : 'Install App',
              style: TextStyle(
                color: fg,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tappable search entry: a full-width bar below the hero (the main
  // search entry; the AppBar search icon is the quick way in).
  // The AppBar title ('AIO မြန်မာ ပြက္ခဒိန်') only just fits beside
  // its 3 existing actions; a 4th icon truncates it, and the ellipsis
  // ('…') has no glyph in Padauk so it renders as a tofu box.
  Widget _searchBar(CalendarTheme theme, bool my) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: 16,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const SearchScreen(),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            Icon(Icons.search, color: theme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                my
                    ? 'Event, မှတ်စု, ကုသိုလ် ရှာပါ...'
                    : 'Search events, notes, merit...',
                style: TextStyle(
                  color: theme.onSurface.withValues(alpha: 0.6),
                  fontSize: 15,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: theme.onSurface.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(CalendarTheme theme, bool my, AppSettings settings) {
    Widget marker(Color c, String label, {bool square = false}) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: c,
                shape: square ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: square ? BorderRadius.circular(2) : null,
              ),
            ),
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
        runSpacing: 8,
        children: [
          // Legend order matches the grid markers: Yatyaza and Pyathada
          // are squares, Sabbath / Holiday / Event are circles.
          // Hidden items drop out of the legend with their markers.
          if (settings.showAstrology)
            marker(theme.yatyazaColor, my ? 'ရက်ရာဇာ' : 'Yatyaza',
                square: true),
          if (settings.showAstrology)
            marker(theme.pyathadaColor, my ? 'ပြဿဒါး' : 'Pyathada',
                square: true),
          if (settings.showSabbath)
            marker(theme.sabbathColor, my ? 'ဥပုသ်' : 'Sabbath'),
          if (settings.showHolidays)
            marker(theme.holidayColor, my ? 'ပိတ်ရက်' : 'Holiday'),
          marker(theme.accent, my ? 'အဖြစ်အပျက်' : 'Event'),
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

/// Today's day-type pills for the hero card: one filled pill per type
/// that applies today — ရက်ရာဇာ, ပြဿဒါး, ဥပုသ်, ပိတ်ရက် — each in
/// its type colour with textOn() text (contrast >= 4.5, locked in
/// tests). The Pyathada pill shows the specific value: plain ပြဿဒါး
/// or မွန်းလွဲ ပြဿဒါး for an afternoon Pyathada. When no type
/// applies, a single outline "သာမန်နေ့" pill shows instead, so the
/// card never has an empty gap. Labels are Burmese in the Burmese UI;
/// the English UI keeps the engine's English values.
class DayTypePills extends StatelessWidget {
  final CalendarTheme theme;
  final MyanmarDay day;
  final bool isHoliday;
  final Color heroText;
  final bool my;

  const DayTypePills({
    super.key,
    required this.theme,
    required this.day,
    required this.isHoliday,
    required this.heroText,
    required this.my,
  });

  @override
  Widget build(BuildContext context) {
    final pills = <Widget>[];
    if (hasYatyazaDay(day)) {
      pills.add(_filled(
        theme.yatyazaColor,
        my ? 'ရက်ရာဇာ' : 'Yatyaza',
      ));
    }
    if (hasPyathadaDay(day)) {
      pills.add(_filled(
        theme.pyathadaColor,
        my ? burmeseDayType(day.pyathada) : day.pyathada,
      ));
    }
    if (day.isSabbath) {
      pills.add(_filled(
        theme.sabbathColor,
        my ? 'ဥပုသ်' : 'Sabbath',
      ));
    }
    if (isHoliday) {
      pills.add(_filled(
        theme.holidayColor,
        my ? 'ပိတ်ရက်' : 'Holiday',
      ));
    }
    if (pills.isEmpty) {
      pills.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(color: heroText),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            my ? 'သာမန်နေ့' : 'Ordinary day',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: heroText,
            ),
          ),
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: pills,
    );
  }

  Widget _filled(Color fill, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: textOn(fill),
        ),
      ),
    );
  }
}
