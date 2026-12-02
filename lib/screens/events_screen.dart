import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/calendar_event.dart';
import '../services/event_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import '../utils/date_utils.dart';

/// Events: list, create, edit, delete. Repeats + timetables via EventService.
class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final _service = EventService();
  List<CalendarEvent> _events = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final all = await _service.loadAll();
    all.sort((a, b) => a.start.compareTo(b.start));
    if (!mounted) return;
    setState(() {
      _events = all;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'အဖြစ်အပျက်များ' : 'Events'),
      ),
      body: _loading
          ? const GlassLoading()
          : _events.isEmpty
          ? GlassEmptyState(
              icon: Icons.event_note,
              text: my ? 'အဖြစ်အပျက် မရှိသေးပါ' : 'No events yet',
            )
          : ListView.builder(
              itemCount: _events.length,
              itemBuilder: (_, i) {
                final e = _events[i];
                return Dismissible(
                  key: ValueKey(e.id),
                  background: Container(color: Colors.red),
                  onDismissed: (_) async {
                    await _service.delete(e.id);
                    _reload();
                  },
                  child: GlassCard(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.accent,
                        child: Text(
                          '${e.start.day}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: textOn(theme.accent),
                          ),
                        ),
                      ),
                      title: Text(
                        e.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${formatWestern(e.start)}'
                        '${e.repeat != EventRepeat.none ? ' | ${_repeatMy(e.repeat, my)}' : ''}'
                        '${e.location != null ? ' | ${e.location}' : ''}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: theme.onSurface.withValues(alpha: 0.85),
                        ),
                      ),
                      trailing: e.priority == EventPriority.high
                          ? const Icon(Icons.priority_high, color: Colors.red)
                          : null,
                      onTap: () => _editEvent(context, e),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.accent,
        onPressed: () => _editEvent(context, null),
        child: const Icon(Icons.add),
      ),
    );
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

  Future<void> _editEvent(BuildContext context, CalendarEvent? existing) async {
    final settings = context.read<AppSettings>();
    final my = settings.isMyanmar;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final locCtrl = TextEditingController(text: existing?.location ?? '');
    var date = existing?.start ?? DateTime.now();
    var repeat = existing?.repeat ?? EventRepeat.none;
    var category = existing?.category ?? EventCategory.personal;
    var hasReminder = existing?.hasReminder ?? false;
    var reminderMinutes = existing?.reminderMinutesBefore ?? 15;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => GlassAlertDialog(
          title: Text(
            existing == null
                ? (my ? 'အဖြစ်အပျက် အသစ်' : 'New event')
                : (my ? 'ပြင်ဆင်ရန်' : 'Edit event'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: my ? 'ခေါင်းစဉ်' : 'Title',
                  ),
                ),
                TextField(
                  controller: locCtrl,
                  decoration: InputDecoration(
                    labelText: my ? 'နေရာ' : 'Location',
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    my ? 'ရက်စွဲ' : 'Date',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    formatWestern(date),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final p = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (p != null) setD(() => date = p);
                  },
                ),
                DropdownButton<EventRepeat>(
                  value: repeat,
                  isExpanded: true,
                  items: EventRepeat.values
                      .map(
                        (r) => DropdownMenuItem(
                          value: r,
                          child: Text(_repeatMy(r, my)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setD(() => repeat = v ?? EventRepeat.none),
                ),
                DropdownButton<EventCategory>(
                  value: category,
                  isExpanded: true,
                  items: EventCategory.values
                      .map(
                        (c) => DropdownMenuItem(value: c, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: (v) =>
                      setD(() => category = v ?? EventCategory.personal),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(my ? 'သတိပေးချက်' : 'Reminder'),
                  value: hasReminder,
                  onChanged: (v) => setD(() => hasReminder = v),
                ),
                if (hasReminder)
                  DropdownButton<int>(
                    value: reminderMinutes,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(
                        value: 15,
                        child: Text(my ? '၁၅ မိနစ် ကြို' : '15 minutes before'),
                      ),
                      DropdownMenuItem(
                        value: 60,
                        child: Text(my ? '၁ နာရီ ကြို' : '1 hour before'),
                      ),
                      DropdownMenuItem(
                        value: 1440,
                        child: Text(my ? '၁ ရက် ကြို' : '1 day before'),
                      ),
                    ],
                    onChanged: (v) => setD(() => reminderMinutes = v ?? 15),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(my ? 'မလုပ်တော့' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(my ? 'သိမ်းမည်' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != true || titleCtrl.text.trim().isEmpty) return;
    final event =
        (existing ??
                CalendarEvent(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: '',
                  start: date,
                ))
            .copyWith(
              title: titleCtrl.text.trim(),
              location: locCtrl.text.trim().isEmpty
                  ? null
                  : locCtrl.text.trim(),
              start: DateTime(date.year, date.month, date.day, 9),
              repeat: repeat,
              category: category,
              hasReminder: hasReminder,
              reminderMinutesBefore: reminderMinutes,
            );
    if (existing == null) {
      await _service.add(event);
    } else {
      await _service.update(event);
    }
    // Schedule (or cancel) the reminder for the first occurrence.
    // Web has no local notifications — the event itself is still
    // saved above; only the scheduling is skipped.
    if (!kIsWeb) {
      final notifId = (event.start.millisecondsSinceEpoch ~/ 1000) % 2147483647;
      if (hasReminder) {
        await NotificationService.scheduleAt(
          id: notifId,
          title: event.title,
          body: my ? 'အဖြစ်အပျက် သတိပေးချက်' : 'Event reminder',
          when: NotificationService.reminderTrigger(
            eventStart: event.start,
            minutesBefore: reminderMinutes,
          ),
        );
      } else {
        await NotificationService.cancel(notifId);
      }
    }
    _reload();
  }
}
