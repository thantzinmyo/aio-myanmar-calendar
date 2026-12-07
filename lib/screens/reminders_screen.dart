import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';

/// Dedicated Reminders screen (Settings → Reminders).
///
/// The notification master toggle, the holiday / Sabbath / full-moon
/// day-before toggles + reminder-time pickers and the Android
/// permission explainer that used to sit inline in Settings. Every
/// toggle/time change re-schedules via
/// [ReminderScheduler.rescheduleFromSettings], exactly as Settings did.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'သတိပေးချက်' : 'Reminders'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _section(my ? 'သတိပေးချက်' : 'Reminders', [
            // Web has no local notifications: the toggles below only
            // store settings; nothing is ever scheduled there.
            if (kIsWeb)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.info_outline),
                title: Text(
                  my ? 'Web ဗားရှင်းတွင် မရနိုင်ပါ' : 'Not available on web',
                ),
                subtitle: Text(
                  my
                      ? 'သတိပေးချက်များသည် Android အက်ပ်တွင်သာ အလုပ်လုပ်သည်။'
                      : 'Reminders only work in the Android app.',
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(my ? 'သတိပေးချက်များ' : 'Notifications'),
              subtitle: Text(
                my
                    ? 'ပိတ်ရက် နှင့် အဖြစ်အပျက် သတိပေးချက်'
                    : 'Holiday and event reminders',
              ),
              value: settings.notificationsEnabled,
              onChanged: settings.setNotifications,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                my
                    ? 'ပိတ်ရက် သတိပေးချက် (တစ်ရက်ကြို)'
                    : 'Holiday reminder (day before)',
              ),
              subtitle: Text(
                my
                    ? 'ပိတ်ရက်မတိုင်ခင် တစ်ရက်ကြို သတိပေးမည်'
                    : 'Reminds you the day before a holiday',
              ),
              value: settings.holidayReminderEnabled,
              onChanged: (v) async {
                await settings.setHolidayReminder(v);
                await ReminderScheduler.rescheduleFromSettings(settings);
              },
            ),
            if (settings.holidayReminderEnabled)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  my ? 'ပိတ်ရက် သတိပေးချိန်' : 'Holiday reminder time',
                ),
                subtitle: Text(
                  my
                      ? 'သတိပေးချက် ဘယ်အချိန်မှာ လာမလဲ'
                      : 'What time the reminder arrives',
                ),
                trailing: Text(
                  _timeLabel(
                    settings.holidayReminderHour,
                    settings.holidayReminderMinute,
                  ),
                ),
                onTap: () => _pickReminderTime(
                  context,
                  settings,
                  TimeOfDay(
                    hour: settings.holidayReminderHour,
                    minute: settings.holidayReminderMinute,
                  ),
                  (t) async {
                    await settings.setHolidayReminderTime(t.hour, t.minute);
                    await ReminderScheduler.rescheduleFromSettings(settings);
                  },
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                my
                    ? 'ဥပုသ် သတိပေးချက် (တစ်ရက်ကြို)'
                    : 'Sabbath reminder (day before)',
              ),
              subtitle: Text(
                my
                    ? 'ဥပုသ်နေ့မတိုင်ခင် တစ်ရက်ကြို သတိပေးမည်'
                    : 'Reminds you the day before a Sabbath day',
              ),
              value: settings.sabbathReminderEnabled,
              onChanged: (v) async {
                await settings.setSabbathReminder(v);
                await ReminderScheduler.rescheduleFromSettings(settings);
              },
            ),
            if (settings.sabbathReminderEnabled)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'ဥပုသ် သတိပေးချိန်' : 'Sabbath reminder time'),
                subtitle: Text(
                  my
                      ? 'သတိပေးချက် ဘယ်အချိန်မှာ လာမလဲ'
                      : 'What time the reminder arrives',
                ),
                trailing: Text(
                  _timeLabel(
                    settings.sabbathReminderHour,
                    settings.sabbathReminderMinute,
                  ),
                ),
                onTap: () => _pickReminderTime(
                  context,
                  settings,
                  TimeOfDay(
                    hour: settings.sabbathReminderHour,
                    minute: settings.sabbathReminderMinute,
                  ),
                  (t) async {
                    await settings.setSabbathReminderTime(t.hour, t.minute);
                    await ReminderScheduler.rescheduleFromSettings(settings);
                  },
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(my ? 'လပြည့် သတိပေးချက်' : 'Full moon reminder'),
              subtitle: Text(
                my ? 'လပြည့်နေ့ နံနက် ၇:၀၀' : 'Full moon day at 07:00',
              ),
              value: settings.moonReminderEnabled,
              onChanged: (v) async {
                await settings.setMoonReminder(v);
                await ReminderScheduler.rescheduleFromSettings(settings);
              },
            ),
            // Android-only permission note — hidden on web.
            if (!kIsWeb)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.notifications_active),
                title: Text(my ? 'ခွင့်ပြုချက်' : 'Permissions'),
                subtitle: Text(
                  my
                      ? 'Android 13+ တွင် Notification ခွင့်ပြုချက်၊ အချိန်မှန်သတိပေးရန် Exact Alarm ခွင့်ပြုချက် လိုအပ်သည်။ ခွင့်ပြုချက်မပေးပါက သတိပေးချက် နောက်ကျခြင်း / မလာခြင်း ဖြစ်နိုင်သည်။'
                      : 'Android 13+ needs notification permission; exact alarms need the exact-alarm permission. Without them reminders may be late or missing.',
                ),
              ),
          ]),
        ],
      ),
    );
  }

  String _timeLabel(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  Future<void> _pickReminderTime(
    BuildContext context,
    AppSettings settings,
    TimeOfDay initial,
    Future<void> Function(TimeOfDay) onPicked,
  ) async {
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) await onPicked(picked);
  }

  Widget _section(String title, List<Widget> children) => GlassCard(
    margin: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_header(title), ...children],
    ),
  );

  Widget _header(String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      title,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
    ),
  );
}
