import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/calendar_event.dart';
import '../services/event_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../utils/date_utils.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import 'event_form_screen.dart';

/// Events list, rebuilt 2026-12-07: title + "..." menu, a horizontal
/// day strip that scrolls both ways (back to the earliest saved
/// event), and the selected day's events below it.
class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final _service = const EventService();
  final _stripController = ScrollController();

  List<CalendarEvent> _allEvents = [];
  List<CalendarEvent> _dayEvents = [];
  Set<DateTime> _eventDays = {};
  bool _loading = true;

  late DateTime _today;
  late DateTime _selectedDay;
  late DateTime _rangeStart;
  late DateTime _rangeEnd;
  late List<DateTime> _stripDays;
  EventCategory? _categoryFilter;
  bool _scrolledToToday = false;

  static const double _dayWidth = 56;

  /// Day-cell pitch in the strip: width + the 2px margins on both sides.
  /// _scrollToDay must use the pitch, not the width, or "today" lands
  /// one cell off (verified in the events golden).
  static const double _dayPitch = 60;

  /// Burmese weekday abbreviations for the day strip.
  static const List<String> _weekdayMy = <String>[
    'လာ', // Mon
    'ဂါ', // Tue
    'ဟူး', // Wed
    'တေး', // Thu
    'ကြာ', // Fri
    'နေ', // Sat
    'နွေ', // Sun
  ];

  static const List<String> _monthNamesFull = <String>[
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

  @override
  void initState() {
    super.initState();
    _today = dateOnly(LiveClock.now());
    _selectedDay = _today;
    _rangeStart = _today.subtract(const Duration(days: 56));
    _rangeEnd = _today.add(const Duration(days: 28));
    _rebuildStripDays();
    _reload();
  }

  @override
  void dispose() {
    _stripController.dispose();
    super.dispose();
  }

  void _rebuildStripDays() {
    _stripDays = List<DateTime>.generate(
      daysBetween(_rangeStart, _rangeEnd) + 1,
      (i) => _rangeStart.add(Duration(days: i)),
    );
  }

  Future<void> _reload() async {
    final all = await _service.loadAll();
    final earliest = await _service.earliestEventDate();
    // The strip reaches back to the earliest saved event (at least
    // 8 weeks back when there is nothing older), and 4 weeks forward.
    final start = earliest == null
        ? _today.subtract(const Duration(days: 56))
        : (earliest.isBefore(_today.subtract(const Duration(days: 56)))
              ? earliest
              : _today.subtract(const Duration(days: 56)));
    final end = _today.add(const Duration(days: 28));
    final days = <DateTime>{};
    for (final e in all) {
      for (final occ in e.occurrencesBetween(start, end)) {
        days.add(dateOnly(occ));
      }
    }
    final dayEvents = await _service.eventsOn(_selectedDay);
    if (!mounted) return;
    setState(() {
      _allEvents = all;
      _rangeStart = start;
      _rangeEnd = end;
      _eventDays = days;
      _dayEvents = _filtered(dayEvents);
      _loading = false;
      _rebuildStripDays();
    });
    if (!_scrolledToToday) {
      _scrolledToToday = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToDay(_selectedDay, animate: false),
      );
    }
  }

  List<CalendarEvent> _filtered(List<CalendarEvent> events) {
    var list = events;
    if (_categoryFilter != null) {
      list = list.where((e) => e.category == _categoryFilter).toList();
    }
    // All-day events first, then by time of day.
    list.sort((a, b) {
      if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
      return _occurrenceOn(a, _selectedDay)
          .compareTo(_occurrenceOn(b, _selectedDay));
    });
    return list;
  }

  DateTime _occurrenceOn(CalendarEvent e, DateTime day) {
    final occ = e.occurrencesBetween(day, day);
    if (occ.isNotEmpty) return occ.first;
    return e.start;
  }

  void _scrollToDay(DateTime day, {bool animate = true}) {
    if (!_stripController.hasClients) return;
    final index = daysBetween(_rangeStart, dateOnly(day));
    if (index < 0 || index >= _stripDays.length) return;
    final viewport = _stripController.position.viewportDimension;
    final target =
        (index * _dayPitch + _dayPitch / 2 - viewport / 2).clamp(
      0.0,
      _stripController.position.maxScrollExtent,
    );
    if (animate) {
      _stripController.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      _stripController.jumpTo(target);
    }
  }

  Future<void> _selectDay(DateTime day) async {
    final d = dateOnly(day);
    if (d.isBefore(_rangeStart) || d.isAfter(_rangeEnd)) {
      // A picked date outside the strip widens the range to include it.
      if (d.isBefore(_rangeStart)) _rangeStart = d;
      if (d.isAfter(_rangeEnd)) _rangeEnd = d.add(const Duration(days: 28));
      _rebuildStripDays();
    }
    final dayEvents = await _service.eventsOn(d);
    if (!mounted) return;
    setState(() {
      _selectedDay = d;
      _dayEvents = _filtered(dayEvents);
    });
    _scrollToDay(d);
  }

  /// The saved home location's Burmese name for the form's quick pick.
  ///
  /// NOTE: the Location feature (lib/data/myanmar_locations.dart +
  /// AppSettings.currentLocation) is landing in parallel and is not
  /// in this tree yet — wiring this to
  /// `settings.currentLocation.nameMy` is the one-line follow-up
  /// once it lands. Until then the form hides the quick pick.
  String? _homeLocationName(AppSettings settings) =>
      settings.isMyanmar
          ? settings.currentLocation.nameMy
          : settings.currentLocation.nameEn;

  Future<void> _openForm(CalendarEvent? existing) async {
    final settings = context.read<AppSettings>();
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => EventFormScreen(
          existing: existing,
          initialDate: _selectedDay,
          homeLocationName: _homeLocationName(settings),
        ),
      ),
    );
    if (saved == true) _reload();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) _selectDay(picked);
  }

  Future<void> _showCategories() async {
    final settings = context.read<AppSettings>();
    final my = settings.isMyanmar;
    // Returns the picked category, '__all__' for "All", or null when
    // the dialog is dismissed without choosing.
    final picked = await showDialog<Object?>(
      context: context,
      builder: (ctx) => GlassAlertDialog(
        title: Text(my ? 'အမျိုးအစားများ' : 'Categories'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _categoryFilterRow(
                ctx,
                null,
                my ? 'အားလုံး' : 'All',
                _allEvents.length,
              ),
              for (final c in EventCategory.values)
                _categoryFilterRow(
                  ctx,
                  c,
                  _categoryMy(c),
                  _allEvents.where((e) => e.category == c).length,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(my ? 'ပိတ်ပါ' : 'Close'),
          ),
        ],
      ),
    );
    if (picked == null) return; // dismissed, keep the current filter
    final dayEvents = await _service.eventsOn(_selectedDay);
    if (!mounted) return;
    setState(() {
      _categoryFilter =
          picked == '__all__' ? null : picked as EventCategory;
      _dayEvents = _filtered(dayEvents);
    });
  }

  Widget _categoryFilterRow(
    BuildContext ctx,
    EventCategory? category,
    String label,
    int count,
  ) {
    final color = category == null
        ? null
        : Color(categoryColorValues[category]!);
    final selected = _categoryFilter == category;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color ?? Colors.grey,
          shape: BoxShape.circle,
        ),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$count'),
          if (selected) ...[
            const SizedBox(width: 8),
            const Icon(Icons.check, size: 20),
          ],
        ],
      ),
      onTap: () =>
          Navigator.pop(ctx, category ?? '__all__'),
    );
  }

  String _categoryMy(EventCategory c) {
    switch (c) {
      case EventCategory.personal:
        return 'ကိုယ်ရေး';
      case EventCategory.work:
        return 'အလုပ်';
      case EventCategory.religious:
        return 'ဘာသာရေး';
      case EventCategory.family:
        return 'မိသားစု';
      case EventCategory.health:
        return 'ကျန်းမာရေး';
      case EventCategory.study:
        return 'စာသင်ခြင်း';
      case EventCategory.other:
        return 'အခြား';
    }
  }

  String _repeatMy(EventRepeat r, bool my) {
    switch (r) {
      case EventRepeat.none:
        return my ? 'တစ်ကြိမ်' : 'Once';
      case EventRepeat.daily:
        return my ? 'နေ့စဉ်' : 'Daily';
      case EventRepeat.weekly:
        return my ? 'အပတ်စဉ်' : 'Weekly';
      case EventRepeat.monthly:
        return my ? 'လစဉ်' : 'Monthly';
      case EventRepeat.yearly:
        return my ? 'နှစ်စဉ်' : 'Yearly';
    }
  }

  String _formatTime12(DateTime d) {
    final period = d.hour < 12 ? 'AM' : 'PM';
    var h = d.hour % 12;
    if (h == 0) h = 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} $period';
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'အဖြစ်အပျက်များ' : 'Events'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: my ? 'ရွေးချယ်စရာများ' : 'More options',
            onSelected: (value) {
              switch (value) {
                case 'pick_date':
                  _pickDate();
                case 'today':
                  _selectDay(_today);
                case 'refresh':
                  _reload();
                case 'categories':
                  _showCategories();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'pick_date',
                child: Text(my ? 'ရက်စွဲ ရွေးပါ' : 'Pick a date'),
              ),
              PopupMenuItem(
                value: 'today',
                child: Text(my ? 'ယနေ့သို့ သွားပါ' : 'Jump to today'),
              ),
              PopupMenuItem(
                value: 'refresh',
                child: Text(my ? 'ပြန်ဖွင့်ပါ' : 'Refresh'),
              ),
              PopupMenuItem(
                value: 'categories',
                child: Text(my ? 'အမျိုးအစားများ' : 'Categories'),
              ),
            ],
          ),
        ],
      ),
      body: _loading
          ? const GlassLoading()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      Text(
                        '${_monthNamesFull[_selectedDay.month - 1]} '
                        '${_selectedDay.year}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _dayEvents.isEmpty
                            ? ''
                            : my
                                ? '${_dayEvents.length} ခု'
                                : '${_dayEvents.length} events',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: theme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 78,
                  child: ListView.builder(
                    controller: _stripController,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: _stripDays.length,
                    itemBuilder: (_, i) => _dayCell(_stripDays[i], theme, my),
                  ),
                ),
                if (_categoryFilter != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Chip(
                      avatar: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Color(
                            categoryColorValues[_categoryFilter]!,
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                      label: Text(_categoryMy(_categoryFilter!)),
                      onDeleted: () async {
                        final dayEvents =
                            await _service.eventsOn(_selectedDay);
                        if (!mounted) return;
                        setState(() {
                          _categoryFilter = null;
                          _dayEvents = _filtered(dayEvents);
                        });
                      },
                    ),
                  ),
                const SizedBox(height: 8),
                Expanded(
                  child: _dayEvents.isEmpty
                      ? _emptyState(my)
                      : ListView.builder(
                          itemCount: _dayEvents.length,
                          itemBuilder: (_, i) =>
                              _eventRow(_dayEvents[i], theme, my),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.accent,
        onPressed: () => _openForm(null),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _dayCell(DateTime day, CalendarTheme theme, bool my) {
    final selected = isSameDay(day, _selectedDay);
    final isToday = isSameDay(day, _today);
    final hasEvents = _eventDays.contains(dateOnly(day));
    final bg = selected ? theme.accent : Colors.transparent;
    final fg = selected
        ? textOn(theme.accent)
        : theme.onSurface;
    return GestureDetector(
      key: ValueKey(
        'strip-day-${day.year}-${day.month}-${day.day}',
      ),
      onTap: () => _selectDay(day),
      child: Container(
        width: _dayWidth,
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: !selected && isToday
              ? Border.all(color: theme.accent, width: 2)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _weekdayMy[day.weekday - 1],
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg.withValues(alpha: selected ? 0.9 : 0.7),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: hasEvents
                    ? (selected ? fg : theme.accent)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(bool my) {
    final isToday = isSameDay(_selectedDay, _today);
    final line1 = isToday
        ? (my ? 'ယနေ့တွင် အဖြစ်အပျက် မရှိပါ' : 'No events today')
        : (my
              ? '${formatWestern(_selectedDay)} တွင် အဖြစ်အပျက် မရှိပါ'
              : 'No events on ${formatWestern(_selectedDay)}');
    return Center(
      child: GlassCard(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_note,
              size: 40,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              line1,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              my
                  ? 'အခြားရက် ရွေးပါ သို့မဟုတ် အသစ်ဖန်တီးပါ။'
                  : 'Pick another day or create one.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _openForm(null),
              icon: const Icon(Icons.add),
              label: Text(my ? 'အဖြစ်အပျက် အသစ်' : 'New Event'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventRow(CalendarEvent e, CalendarTheme theme, bool my) {
    final color = Color(e.effectiveColorValue);
    final occ = _occurrenceOn(e, _selectedDay);
    final timeText = e.isAllDay
        ? (my ? 'တစ်နေ့လုံး' : 'All day')
        : () {
            var text = _formatTime12(occ);
            if (e.end != null) {
              final dur = e.end!.difference(e.start);
              text += ' – ${_formatTime12(occ.add(dur))}';
            }
            return text;
          }();
    final subtitle = [
      _categoryMy(e.category),
      if (e.repeat != EventRepeat.none) _repeatMy(e.repeat, my),
      if (e.location != null) e.location!,
      if (e.tags.isNotEmpty) e.tags.map((t) => '#$t').join(' '),
    ].join(' | ');
    return Dismissible(
      key: ValueKey(e.id),
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      direction: DismissDirection.endToStart,
      onDismissed: (_) async {
        await _service.delete(e.id);
        _reload();
      },
      child: GlassCard(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: EdgeInsets.zero,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 5,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(22),
                    bottomLeft: Radius.circular(22),
                  ),
                ),
              ),
              Expanded(
                child: ListTile(
                  leading: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        timeText,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  title: Text(
                    e.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    subtitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.onSurface.withValues(alpha: 0.85),
                    ),
                  ),
                  trailing: e.priority == EventPriority.high
                      ? const Icon(Icons.priority_high, color: Colors.orange)
                      : e.priority == EventPriority.urgent
                          ? const Icon(Icons.priority_high, color: Colors.red)
                          : null,
                  onTap: () => _openForm(e),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
