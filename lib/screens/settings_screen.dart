import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/holidays.dart';
import '../layouts/grid_layouts.dart';
import '../services/calendar_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../services/update_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import 'about_screen.dart';

/// Settings + personalisation: themes, layouts, languages, week start,
/// custom colours, notifications, and in-app update check.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _updateStatus = '';
  bool _checking = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(title: Text(my ? 'ဆက်တင်များ' : 'Settings')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          _header(my ? 'Theme' : 'Theme'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allCalendarThemes.map((t) {
              final selected = t.id == settings.themeId;
              return ChoiceChip(
                label: Text(my ? t.nameMy : t.nameEn),
                selected: selected,
                selectedColor: t.accent,
                onSelected: (_) => settings.setTheme(t.id),
              );
            }).toList(),
          ),
          SwitchListTile(
            title: Text(my ? 'အမှောင် ပုံစံ' : 'Dark mode'),
            value: settings.darkMode,
            onChanged: settings.setDarkMode,
          ),
              ],
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          _header(my ? 'အပြင်အဆင်' : 'Grid layout'),
          DropdownButton<String>(
            value: settings.layoutId,
            isExpanded: true,
            items: allGridLayouts
                .map((l) => DropdownMenuItem(
                      value: l.style.name,
                      child: Text(my ? l.nameMy : l.nameEn),
                    ))
                .toList(),
            onChanged: (v) => v == null ? null : settings.setLayout(v),
          ),
              ],
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          _header(my ? 'ဘာသာစကား' : 'Language'),
          ListTile(
            title: Text(my ? 'App ဘာသာစကား' : 'App language'),
            trailing: DropdownButton<String>(
              value: settings.appLanguage,
              items: const [
                DropdownMenuItem(value: 'my', child: Text('မြန်မာ')),
                DropdownMenuItem(value: 'en', child: Text('English')),
              ],
              onChanged: (v) => v == null ? null : settings.setAppLanguage(v),
            ),
          ),
          ListTile(
            title: Text(my ? 'ပြက္ခဒိန် ဘာသာစကား' : 'Calendar language'),
            trailing: DropdownButton<String>(
              value: settings.calendarLanguage,
              items: const [
                DropdownMenuItem(value: 'my', child: Text('မြန်မာ')),
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'zawgyi', child: Text('Zawgyi')),
              ],
              onChanged: (v) => v == null ? null : settings.setCalendarLanguage(v),
            ),
          ),
          ListTile(
            title: Text(my ? 'အပတ် အစနေ့' : 'Week starts on'),
            trailing: DropdownButton<int>(
              value: settings.weekStart,
              items: const [
                DropdownMenuItem(value: 1, child: Text('Monday')),
                DropdownMenuItem(value: 0, child: Text('Sunday')),
              ],
              onChanged: (v) => v == null ? null : settings.setWeekStart(v),
            ),
          ),
          SwitchListTile(
            title: Text(my ? 'သတိပေးချက်များ' : 'Notifications'),
            subtitle: Text(my ? 'ပိတ်ရက် နှင့် အဖြစ်အပျက် သတိပေးချက်' : 'Holiday and event reminders'),
            value: settings.notificationsEnabled,
            onChanged: settings.setNotifications,
          ),
              ],
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          _header(my ? 'သတိပေးချက် — အချိန်ဇယား' : 'Reminders'),
          SwitchListTile(
            title: Text(my ? 'ပိတ်ရက် သတိပေးချက် (တစ်ရက်ကြို)' : 'Holiday reminder (day before)'),
            value: settings.holidayReminderEnabled,
            onChanged: (v) async {
              await settings.setHolidayReminder(v);
              await _rescheduleReminders(settings);
            },
          ),
          if (settings.holidayReminderEnabled)
            ListTile(
              title: Text(my ? 'ပိတ်ရက် သတိပေးချိန်' : 'Holiday reminder time'),
              trailing: Text(_timeLabel(settings.holidayReminderHour, settings.holidayReminderMinute)),
              onTap: () => _pickReminderTime(
                context,
                settings,
                TimeOfDay(hour: settings.holidayReminderHour, minute: settings.holidayReminderMinute),
                (t) async {
                  await settings.setHolidayReminderTime(t.hour, t.minute);
                  await _rescheduleReminders(settings);
                },
              ),
            ),
          SwitchListTile(
            title: Text(my ? 'ဥပုသ် သတိပေးချက် (တစ်ရက်ကြို)' : 'Sabbath reminder (day before)'),
            value: settings.sabbathReminderEnabled,
            onChanged: (v) async {
              await settings.setSabbathReminder(v);
              await _rescheduleReminders(settings);
            },
          ),
          if (settings.sabbathReminderEnabled)
            ListTile(
              title: Text(my ? 'ဥပုသ် သတိပေးချိန်' : 'Sabbath reminder time'),
              trailing: Text(_timeLabel(settings.sabbathReminderHour, settings.sabbathReminderMinute)),
              onTap: () => _pickReminderTime(
                context,
                settings,
                TimeOfDay(hour: settings.sabbathReminderHour, minute: settings.sabbathReminderMinute),
                (t) async {
                  await settings.setSabbathReminderTime(t.hour, t.minute);
                  await _rescheduleReminders(settings);
                },
              ),
            ),
          SwitchListTile(
            title: Text(my ? 'လပြည့် သတိပေးချက်' : 'Full moon reminder'),
            subtitle: Text(my ? 'လပြည့်နေ့ နံနက် ၇:၀၀' : 'Full moon day at 07:00'),
            value: settings.moonReminderEnabled,
            onChanged: (v) async {
              await settings.setMoonReminder(v);
              await _rescheduleReminders(settings);
            },
          ),
          ListTile(
            leading: const Icon(Icons.notifications_active),
            title: Text(my ? 'ခွင့်ပြုချက်' : 'Permissions'),
            subtitle: Text(
              my
                  ? 'Android 13+ တွင် Notification ခွင့်ပြုချက်၊ အချိန်မှန်သတိပေးရန် Exact Alarm ခွင့်ပြုချက် လိုအပ်သည်။ ခွင့်ပြုချက်မပေးပါက သတိပေးချက် နောက်ကျခြင်း / မလာခြင်း ဖြစ်နိုင်သည်။'
                  : 'Android 13+ needs notification permission; exact alarms need the exact-alarm permission. Without them reminders may be late or missing.',
            ),
          ),
              ],
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          _header(my ? 'ဖောင့်' : 'Font'),
          ListTile(
            title: Text(my ? 'မြန်မာဖောင့်' : 'Myanmar font'),
            subtitle: Text(my
                ? 'Padauk — ြ စာလုံးများ မှန်ကန်စွာ ပေါ်သည်'
                : 'Padauk renders medial-RA correctly'),
            trailing: DropdownButton<String>(
              value: settings.fontFamily,
              items: const [
                DropdownMenuItem(value: 'Padauk', child: Text('Padauk')),
                DropdownMenuItem(value: 'Pyidaungsu', child: Text('Pyidaungsu')),
                DropdownMenuItem(value: 'NotoSansMyanmar', child: Text('Noto Sans Myanmar')),
                DropdownMenuItem(value: 'Zawgyi', child: Text('Zawgyi')),
                DropdownMenuItem(value: 'MyanmarFlower', child: Text('Myanmar Flower')),
                DropdownMenuItem(value: 'MyanmarJasmine', child: Text('Myanmar Jasmine')),
                DropdownMenuItem(value: 'MyanmarSagar', child: Text('Myanmar Sagar')),
                DropdownMenuItem(value: 'System', child: Text('System')),
              ],
              onChanged: (v) => v == null ? null : settings.setFontFamily(v),
            ),
          ),
          ListTile(
            title: Text(my ? 'စာလုံးအရွယ်အစား' : 'Font size'),
            subtitle: Text(
              my
                  ? 'စာလုံးအကြီး / အသေး စိတ်ကြိုက်ချိန်နိုင်သည် — ${(settings.fontScale * 100).round()}%'
                  : 'Adjust text size to your liking — ${(settings.fontScale * 100).round()}%',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text('A', style: TextStyle(fontSize: 14)),
                Expanded(
                  child: Slider(
                    value: settings.fontScale,
                    min: AppSettings.minFontScale,
                    max: AppSettings.maxFontScale,
                    divisions: 9,
                    label: '${(settings.fontScale * 100).round()}%',
                    onChanged: (v) => settings.setFontScale(v),
                  ),
                ),
                const Text('A', style: TextStyle(fontSize: 24)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                _fontSizeChip(my, settings, 0.9, my ? 'သေး' : 'Small'),
                _fontSizeChip(my, settings, 1.0, my ? 'ပုံမှန်' : 'Normal'),
                _fontSizeChip(my, settings, 1.15, my ? 'ကြီး' : 'Large'),
                _fontSizeChip(my, settings, 1.30, my ? 'အကြီးဆုံး' : 'Extra Large'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GlassCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    my ? 'အစမ်းကြည့်ရန်' : 'Preview',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text('ပြင်ဆင်နေပါတယ် | ကြည့်ရှုပါ'),
                  const SizedBox(height: 2),
                  const Text('၁၃၈၈ တန်ဆောင်မုန်း လဆုတ် ၈ ရက်'),
                ],
              ),
            ),
          ),
              ],
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          _header(my ? 'App Update' : 'App update'),
          ListTile(
            title: Text(my ? 'Update စစ်ဆေးရန်' : 'Check for updates'),
            subtitle: Text(_updateStatus.isEmpty
                ? (my ? 'GitHub Releases မှ စစ်ဆေးသည်' : 'Checked via GitHub Releases')
                : _updateStatus),
            trailing: _checking
                ? const CircularProgressIndicator()
                : const Icon(Icons.system_update),
            onTap: () async {
              setState(() => _checking = true);
              final info = await checkForUpdate(
                currentVersion: '1.0.0',
                currentBuildNumber: 1,
                updateCheckUrl: settings.updateCheckUrl.isEmpty ? null : settings.updateCheckUrl,
              );
              if (!mounted) return;
              setState(() {
                _checking = false;
                _updateStatus = info == null
                    ? (my ? 'Update မတွေ့ပါ / စစ်ဆေး၍ မရပါ' : 'No update found / check failed')
                    : (my
                        ? 'Update အသစ်: ${info.latestVersion}'
                        : 'Update available: ${info.latestVersion}');
              });
              if (info != null && mounted) {
                final go = await showDialog<bool>(
                  context: context,
                  builder: (_) => GlassAlertDialog(
                    title: Text(my ? 'Update အသစ် ${info.latestVersion}' : 'Update ${info.latestVersion} available'),
                    content: Text(info.releaseNotes.isEmpty ? info.releaseUrl : info.releaseNotes),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: Text(my ? 'နောက်မှ' : 'Later')),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(my ? 'Download' : 'Download'),
                      ),
                    ],
                  ),
                );
                if (go == true) {
                  final uri = Uri.parse(info.apkUrl.isEmpty ? info.releaseUrl : info.apkUrl);
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              }
            },
          ),
              ],
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          _header(my ? 'အကြောင်း' : 'About'),
          ListTile(
            leading: const Icon(Icons.info),
            title: Text(my ? 'AIO HUB PSM အကြောင်း' : 'About AIO HUB PSM'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
            ),
          ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text('AIO Myanmar Calendar v1.0.0+1 | Made by AIO HUB PSM'),
          ),
          const SizedBox(height: 4),
          const Center(child: Text('Developer By Thant Zin Myo')),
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

  /// Re-schedules holiday / Sabbath / full-moon reminders from settings.
  Future<void> _rescheduleReminders(AppSettings settings) async {
    final now = DateTime.now();
    DateTime nextHoliday() {
      for (var i = 1; i < 400; i++) {
        final d = DateTime(now.year, now.month, now.day + i);
        if (holidaysOnWestern(d).isNotEmpty) return d;
      }
      return DateTime(now.year + 1, 1, 1);
    }

    await ReminderScheduler.scheduleAll(
      holidayEnabled: settings.holidayReminderEnabled,
      holidayHour: settings.holidayReminderHour,
      holidayMinute: settings.holidayReminderMinute,
      sabbathEnabled: settings.sabbathReminderEnabled,
      sabbathHour: settings.sabbathReminderHour,
      sabbathMinute: settings.sabbathReminderMinute,
      moonEnabled: settings.moonReminderEnabled,
      nextHolidayDate: nextHoliday,
      nextSabbathDate: () =>
          CalendarService.nextSabbath(now) ?? now.add(const Duration(days: 7)),
      nextFullMoonDate: () =>
          CalendarService.nextFullMoon(now) ?? now.add(const Duration(days: 15)),
      holidayName: (d) {
        final found = holidaysOnWestern(d);
        return found.isEmpty ? 'ပိတ်ရက်' : found.first.nameMy;
      },
    );
  }

  Widget _fontSizeChip(bool my, AppSettings settings, double scale, String label) {
    final selected = (settings.fontScale - scale).abs() < 0.001;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => settings.setFontScale(scale),
    );
  }

  Widget _header(String title) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      );
}
