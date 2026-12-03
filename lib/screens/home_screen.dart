import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/holidays.dart';
import '../layouts/grid_layouts.dart';
import '../services/calendar_service.dart';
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
    final theme = themeById(settings.themeId);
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
          _todayHero(theme, today, my),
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
    final nextFull = CalendarService.nextFullMoon(LiveClock.now());
    final fullIn = nextFull == null
        ? null
        : nextFull.difference(LiveClock.now()).inDays;
    // Hero fill differs by theme (frosted gold for glass, solid primary
    // otherwise) — hero text must be readable on BOTH. Hardcoded dark
    // text was unreadable on 7/14 themes (dark primaries: Royal 1.47,
    // Lacquer 1.74, ...). textOn() picks dark-on-light / white-on-dark.
    final heroFill =
        theme.isGlass ? const Color(0xFFD4AF37) : theme.primary;
    final heroText = textOn(heroFill);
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
        if (today.isSabbath)
          Chip(
            // Inverted pill: hero-text fill with hero-fill label, so the
            // Sabbath badge is readable on every theme (the default chip
            // background is dark in dark themes, where dark text vanished).
            backgroundColor: heroText,
            label: Text(
              my ? 'ဥပုသ် နေ့' : 'Sabbath day',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: heroFill,
              ),
            ),
          ),
        if (fullIn != null)
          Text(
            my
                ? 'လပြည့်နေ့အထိ $fullIn ရက် လိုပါသေးတယ်'
                : '$fullIn days to full moon',
            style: TextStyle(
              color: heroText,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
    // Soft Glass: frosted gold-tinted hero; other themes: solid gold card.
    if (theme.isGlass) {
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

  /// One-tap PWA install button (web only, shown only while Chrome
  /// holds a deferred install prompt). Gold fill + readable text, the
  /// same treatment as the hero card, so it fits the Soft Glass look.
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

  // Tappable search entry: a full-width bar, not a 4th AppBar action.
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
