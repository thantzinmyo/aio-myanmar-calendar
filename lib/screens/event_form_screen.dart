import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/calendar_event.dart';
import '../services/event_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../utils/date_utils.dart';

/// New Event / Edit Event form (rebuilt 2026-12-07).
///
/// Top bar: Cancel / New Event / Add. Add stays disabled until the
/// title is non-empty. One event can cover several dates
/// ([CalendarEvent.extraDates]); the category, priority, tags and
/// per-event colour override are saved on the event itself.
///
/// [homeLocationName] is the saved home location's Burmese name
/// (from the Location setting) — shown as a quick pick that fills
/// the location field. Null hides the quick pick.
class EventFormScreen extends StatefulWidget {
  const EventFormScreen({
    super.key,
    this.existing,
    this.initialDate,
    this.homeLocationName,
  });

  final CalendarEvent? existing;
  final DateTime? initialDate;
  final String? homeLocationName;

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _service = const EventService();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _tagCtrl;
  late final TextEditingController _customReminderCtrl;

  late DateTime _date;
  late List<DateTime> _extraDates;
  late bool _isAllDay;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late EventCategory _category;
  late EventPriority _priority;
  late EventRepeat _repeat;
  late bool _hasReminder;
  late int _reminderMinutes;
  late bool _customReminder;
  late List<String> _tags;
  late int? _colorValue;

  bool _titleTouched = false;
  bool _saving = false;

  /// Colour choices for the per-event override (ARGB ints).
  static const List<int> _palette = <int>[
    0xFFD32F2F, // red
    0xFFF57C00, // orange
    0xFFF9A825, // gold
    0xFF388E3C, // green
    0xFF00897B, // teal
    0xFF1976D2, // blue
    0xFF7B1FA2, // purple
    0xFFD81B60, // pink
    0xFF5D4037, // brown
    0xFF607D8B, // slate
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _locationCtrl = TextEditingController(text: e?.location ?? '');
    _tagCtrl = TextEditingController();
    _customReminderCtrl = TextEditingController(
      text: e != null && e.hasReminder && !_isStandardReminder(e.reminderMinutesBefore)
          ? '${e.reminderMinutesBefore}'
          : '',
    );
    _date = dateOnly(e?.start ?? widget.initialDate ?? DateTime.now());
    _extraDates = (e?.extraDates ?? <DateTime>[])
        .map(dateOnly)
        .where((d) => !isSameDay(d, _date))
        .toSet()
        .toList()
      ..sort();
    _isAllDay = e?.isAllDay ?? true;
    _startTime = e != null
        ? TimeOfDay(hour: e.start.hour, minute: e.start.minute)
        : const TimeOfDay(hour: 9, minute: 0);
    final existingEnd = e?.end;
    _endTime = existingEnd != null
        ? TimeOfDay(hour: existingEnd.hour, minute: existingEnd.minute)
        : const TimeOfDay(hour: 10, minute: 0);
    _category = e?.category ?? EventCategory.personal;
    _priority = e?.priority ?? EventPriority.normal;
    _repeat = e?.repeat ?? EventRepeat.none;
    _hasReminder = e?.hasReminder ?? false;
    _reminderMinutes = e?.reminderMinutesBefore ?? 15;
    _customReminder =
        e != null && e.hasReminder && !_isStandardReminder(e.reminderMinutesBefore);
    _tags = List<String>.from(e?.tags ?? <String>[]);
    _colorValue = e?.colorValue;
  }

  static bool _isStandardReminder(int minutes) =>
      minutes == 15 || minutes == 60 || minutes == 1440;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _locationCtrl.dispose();
    _tagCtrl.dispose();
    _customReminderCtrl.dispose();
    super.dispose();
  }

  bool get _canAdd => _titleCtrl.text.trim().isNotEmpty;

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

  String _priorityMy(EventPriority p) {
    switch (p) {
      case EventPriority.low:
        return 'အနိမ့်';
      case EventPriority.normal:
        return 'ပုံမှန်';
      case EventPriority.high:
        return 'အမြင့်';
      case EventPriority.urgent:
        return 'အရေးပေါ်';
    }
  }

  String _repeatMy(EventRepeat r) {
    switch (r) {
      case EventRepeat.none:
        return 'မထပ်ပါ';
      case EventRepeat.daily:
        return 'နေ့စဉ်';
      case EventRepeat.weekly:
        return 'အပတ်စဉ်';
      case EventRepeat.monthly:
        return 'လစဉ်';
      case EventRepeat.yearly:
        return 'နှစ်စဉ်';
    }
  }

  String _reminderMy(int minutes) {
    switch (minutes) {
      case 15:
        return '၁၅ မိနစ် ကြို';
      case 60:
        return '၁ နာရီ ကြို';
      case 1440:
        return '၁ ရက် ကြို';
      default:
        return '$minutes မိနစ် ကြို';
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = dateOnly(picked));
    }
  }

  Future<void> _addExtraDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'ရက်ထပ်ထည့်ပါ',
    );
    if (picked == null) return;
    final day = dateOnly(picked);
    if (isSameDay(day, _date)) return;
    if (_extraDates.any((d) => isSameDay(d, day))) return;
    setState(() {
      _extraDates.add(day);
      _extraDates.sort();
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  void _addTag(String raw) {
    final tag = raw.trim();
    if (tag.isEmpty || _tags.contains(tag)) return;
    setState(() {
      _tags.add(tag);
      _tagCtrl.clear();
    });
  }

  int _effectiveReminderMinutes() {
    if (!_customReminder) return _reminderMinutes;
    final parsed = int.tryParse(_customReminderCtrl.text.trim());
    if (parsed == null) return 15;
    return parsed.clamp(1, 10080);
  }

  Future<void> _save() async {
    if (!_canAdd || _saving) return;
    setState(() => _saving = true);
    final title = _titleCtrl.text.trim();
    final notes = _notesCtrl.text.trim();
    final location = _locationCtrl.text.trim();
    final start = _isAllDay
        ? DateTime(_date.year, _date.month, _date.day, 9)
        : DateTime(
            _date.year,
            _date.month,
            _date.day,
            _startTime.hour,
            _startTime.minute,
          );
    final end = _isAllDay
        ? null
        : DateTime(
            _date.year,
            _date.month,
            _date.day,
            _endTime.hour,
            _endTime.minute,
          );
    final hasReminder = _hasReminder;
    final reminderMinutes =
        hasReminder ? _effectiveReminderMinutes() : _reminderMinutes;

    final CalendarEvent event;
    if (widget.existing == null) {
      event = CalendarEvent(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        notes: notes.isEmpty ? null : notes,
        start: start,
        end: end,
        repeat: _repeat,
        category: _category,
        priority: _priority,
        location: location.isEmpty ? null : location,
        tags: List<String>.from(_tags),
        reminderMinutesBefore: reminderMinutes,
        hasReminder: hasReminder,
        isAllDay: _isAllDay,
        colorValue: _colorValue,
        extraDates: _extraDates.map(dateOnly).toList(),
      );
      await _service.add(event);
    } else {
      event = widget.existing!.copyWith(
        title: title,
        notes: notes.isEmpty ? null : notes,
        start: start,
        // copyWith cannot null out `end`; an all-day edit keeps the old
        // end value, which the UI never shows for all-day events.
        end: end ?? widget.existing!.end,
        repeat: _repeat,
        category: _category,
        priority: _priority,
        location: location.isEmpty ? null : location,
        tags: List<String>.from(_tags),
        reminderMinutesBefore: reminderMinutes,
        hasReminder: hasReminder,
        isAllDay: _isAllDay,
        colorValue: _colorValue,
        clearColorValue: _colorValue == null,
        extraDates: _extraDates.map(dateOnly).toList(),
      );
      await _service.update(event);
    }

    // Schedule (or cancel) the reminder for the first occurrence.
    // Web has no local notifications — the event itself is still
    // saved above; only the scheduling is skipped. A reminder
    // failure must never lose the saved event, so it is caught.
    if (!kIsWeb) {
      try {
        final notifId =
            (event.start.millisecondsSinceEpoch ~/ 1000) % 2147483647;
        if (hasReminder) {
          await NotificationService.scheduleAt(
            id: notifId,
            title: event.title,
            body: 'အဖြစ်အပျက် သတိပေးချက်',
            when: NotificationService.reminderTrigger(
              eventStart: event.start,
              minutesBefore: reminderMinutes,
            ),
          );
        } else {
          await NotificationService.cancel(notifId);
        }
      } catch (_) {
        // The event is saved; the reminder just did not schedule.
      }
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    final isEdit = widget.existing != null;
    final categoryColor = Color(categoryColorValues[_category]!);
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(my ? 'မလုပ်တော့' : 'Cancel'),
        ),
        title: Text(
          isEdit
              ? (my ? 'ပြင်ဆင်ရန်' : 'Edit event')
              : (my ? 'အဖြစ်အပျက် အသစ်' : 'New Event'),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              key: const ValueKey('event_form_add'),
              onPressed: _canAdd && !_saving ? _save : null,
              child: Text(
                isEdit ? (my ? 'သိမ်းမည်' : 'Save') : (my ? 'ထည့်မည်' : 'Add'),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const ValueKey('event_form_title'),
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: my ? 'ခေါင်းစဉ်' : 'Title',
                hintText: my ? 'ခေါင်းစဉ် ရိုက်ထည့်ပါ' : 'Event title',
                errorText:
                    _titleTouched && !_canAdd
                        ? (my
                              ? 'အဖြစ်အပျက် ခေါင်းစဉ် ထည့်ပေးပါ'
                              : 'Event title cannot be empty')
                        : null,
              ),
              onChanged: (_) {
                // Rebuild so Add enables/disables as the title changes,
                // and the empty-title error shows once the field was
                // typed in and cleared.
                setState(() => _titleTouched = true);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              maxLines: 3,
              minLines: 2,
              decoration: InputDecoration(
                labelText: my ? 'အသေးစိတ်' : 'Description',
                hintText: my ? 'အသေးစိတ် ရေးနိုင်ပါတယ်' : 'Details (optional)',
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle(my ? 'ရက်စွဲ' : 'Date'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(formatWestern(_date)),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickDate,
            ),
            if (_extraDates.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                children: [
                  for (final d in _extraDates)
                    Chip(
                      label: Text(formatWestern(d)),
                      onDeleted: () =>
                          setState(() => _extraDates.remove(d)),
                    ),
                ],
              ),
              const SizedBox(height: 4),
            ],
            TextButton.icon(
              onPressed: _addExtraDate,
              icon: const Icon(Icons.add),
              label: Text(my ? 'ရက်ထပ်ထည့်ပါ' : 'Add more dates'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(my ? 'တစ်နေ့လုံး' : 'All day'),
              value: _isAllDay,
              onChanged: (v) => setState(() => _isAllDay = v),
            ),
            if (!_isAllDay) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'စချိန်' : 'Start time'),
                trailing: Text(_formatTimeOfDay(_startTime)),
                onTap: () => _pickTime(isStart: true),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'ပြီးချိန်' : 'End time'),
                trailing: Text(_formatTimeOfDay(_endTime)),
                onTap: () => _pickTime(isStart: false),
              ),
            ],
            const SizedBox(height: 20),
            _sectionTitle(my ? 'အမျိုးအစား' : 'Category'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in formCategories)
                  _categoryChip(c, my),
              ],
            ),
            const SizedBox(height: 20),
            _sectionTitle(my ? 'အရေးကြီးမှု' : 'Priority'),
            const SizedBox(height: 8),
            SegmentedButton<EventPriority>(
              segments: [
                for (final p in EventPriority.values)
                  ButtonSegment<EventPriority>(
                    value: p,
                    label: Text(_priorityMy(p)),
                  ),
              ],
              selected: <EventPriority>{_priority},
              onSelectionChanged: (s) =>
                  setState(() => _priority = s.first),
            ),
            const SizedBox(height: 20),
            _sectionTitle(my ? 'နေရာ' : 'Location'),
            const SizedBox(height: 8),
            TextField(
              controller: _locationCtrl,
              decoration: InputDecoration(
                labelText: my ? 'နေရာ' : 'Location',
                hintText: my ? 'နေရာ ရိုက်ထည့်ပါ' : 'Add a location',
                prefixIcon: const Icon(Icons.place_outlined),
              ),
            ),
            if (widget.homeLocationName != null) ...[
              const SizedBox(height: 8),
              ActionChip(
                avatar: const Icon(Icons.home, size: 18),
                label: Text(
                  '${my ? 'အိမ်' : 'Home'} — ${widget.homeLocationName!}',
                ),
                onPressed: () => setState(
                  () => _locationCtrl.text = widget.homeLocationName!,
                ),
              ),
            ],
            const SizedBox(height: 20),
            _sectionTitle(my ? 'ထပ်လုပ်ခြင်း' : 'Repeat'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in EventRepeat.values)
                  ChoiceChip(
                    label: Text(_repeatMy(r)),
                    selected: _repeat == r,
                    onSelected: (_) => setState(() => _repeat = r),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            _sectionTitle(my ? 'သတိပေးချက်များ' : 'Reminders'),
            const SizedBox(height: 8),
            if (!_hasReminder)
              OutlinedButton.icon(
                onPressed: () => setState(() => _hasReminder = true),
                icon: const Icon(Icons.alarm_add),
                label: Text(
                  my ? 'သတိပေးချက် ထည့်ပါ' : 'Add reminder',
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<int>(
                      value: _customReminder ? null : _reminderMinutes,
                      isExpanded: true,
                      hint: Text(my ? 'စိတ်ကြိုက်' : 'Custom'),
                      items: [
                        for (final m in const <int>[15, 60, 1440])
                          DropdownMenuItem(
                            value: m,
                            child: Text(_reminderMy(m)),
                          ),
                        DropdownMenuItem<int>(
                          value: -1,
                          child: Text(my ? 'စိတ်ကြိုက်' : 'Custom'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          if (v == -1) {
                            _customReminder = true;
                          } else {
                            _customReminder = false;
                            _reminderMinutes = v;
                          }
                        });
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: my ? 'ဖျက်ပါ' : 'Remove',
                    onPressed: () => setState(() {
                      _hasReminder = false;
                      _customReminder = false;
                    }),
                  ),
                ],
              ),
              if (_customReminder)
                TextField(
                  controller: _customReminderCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: my ? 'မိနစ် အရေအတွက်' : 'Minutes before',
                    hintText: '30',
                    suffixText: my ? 'မိနစ် ကြို' : 'minutes before',
                  ),
                ),
            ],
            const SizedBox(height: 20),
            _sectionTitle(my ? 'တဂ်များ' : 'Tags'),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('event_form_tag'),
              controller: _tagCtrl,
              decoration: InputDecoration(
                labelText: my ? 'တဂ်' : 'Tag',
                hintText: my
                    ? 'တဂ်တစ်ခု ရိုက်ပြီး Enter နှိပ်ပါ'
                    : 'Add a tag and press return',
                prefixIcon: const Icon(Icons.tag),
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: _addTag,
            ),
            if (_tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final t in _tags)
                    Chip(
                      label: Text(t),
                      onDeleted: () => setState(() => _tags.remove(t)),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            _sectionTitle(my ? 'အရောင်' : 'Colour'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _colourSwatch(
                  color: categoryColor,
                  selected: _colorValue == null,
                  label: my ? 'အမျိုးအစား အရောင်' : 'Category colour',
                  onTap: () => setState(() => _colorValue = null),
                ),
                for (final c in _palette)
                  _colourSwatch(
                    color: Color(c),
                    selected: _colorValue == c,
                    onTap: () => setState(() => _colorValue = c),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
    );
  }

  Widget _categoryChip(EventCategory c, bool my) {
    final color = Color(categoryColorValues[c]!);
    final selected = _category == c;
    return GestureDetector(
      onTap: () => setState(() => _category = c),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: selected ? Colors.white : color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              _categoryMy(c),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected
                    ? (color.computeLuminance() > 0.45
                          ? Colors.black87
                          : Colors.white)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _colourSwatch({
    required Color color,
    required bool selected,
    String? label,
    required VoidCallback onTap,
  }) {
    final swatch = GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.white : Colors.transparent,
            width: 2,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.6),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: selected
            ? const Icon(Icons.check, size: 20, color: Colors.white)
            : null,
      ),
    );
    if (label == null) return swatch;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
      ],
    );
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final period = t.hour < 12 ? 'AM' : 'PM';
    var h = t.hour % 12;
    if (h == 0) h = 12;
    return '$h:${t.minute.toString().padLeft(2, '0')} $period';
  }
}
