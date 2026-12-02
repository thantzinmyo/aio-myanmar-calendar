import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/holidays.dart';
import '../layouts/grid_layouts.dart';
import '../services/backup_service.dart';
import '../services/calendar_service.dart';
import '../services/event_service.dart';
import '../services/merit_service.dart';
import '../services/notes_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../services/update_service.dart';
import '../themes/app_themes.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import 'about_screen.dart';
import 'calendar_config_screen.dart';
import 'studio_screen.dart';
import 'whats_new_screen.dart';

/// Settings, organised one topic per section so every row can say
/// what it does: Appearance, Language, Calendar, Reminders,
/// Privacy & Data, Font, App Update, About.
///
/// Nothing here resets onboarding, and every pre-existing behaviour
/// (reminder re-scheduling, update check, font controls) is kept.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _updateStatus = '';
  bool _checking = false;
  bool _backingUp = false;
  bool _restoring = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'ဆက်တင်များ' : 'Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // ------------------------------------------------ Appearance
          _section(
            my ? 'အသွင်အပြင်' : 'Appearance',
            [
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
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'Theme ပုံစံ' : 'Theme mode'),
                subtitle: Text(
                  my
                      ? 'အလင်း / အမှောင် / ဖုန်းဆက်တင်အတိုင်း'
                      : 'Light, dark, or follow your phone',
                ),
              ),
              SegmentedButton<String>(
                segments: <ButtonSegment<String>>[
                  ButtonSegment(
                    value: 'light',
                    label: Text(my ? 'အလင်း' : 'Light'),
                    icon: const Icon(Icons.light_mode),
                  ),
                  ButtonSegment(
                    value: 'dark',
                    label: Text(my ? 'အမှောင်' : 'Dark'),
                    icon: const Icon(Icons.dark_mode),
                  ),
                  ButtonSegment(
                    value: 'system',
                    label: Text(my ? 'စနစ်' : 'System'),
                    icon: const Icon(Icons.settings_suggest),
                  ),
                ],
                selected: <String>{settings.themeMode},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    settings.setThemeMode(selection.first),
              ),
              const SizedBox(height: 4),
            ],
          ),
          // -------------------------------------------------- Language
          _section(
            my ? 'ဘာသာစကား' : 'Language',
            [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'App ဘာသာစကား' : 'App language'),
                subtitle: Text(
                  my
                      ? 'မီနူးနှင့် စာသားများ ဘယ်ဘာသာနဲ့ ပြမလဲ'
                      : 'The language of menus and labels',
                ),
                trailing: DropdownButton<String>(
                  value: settings.appLanguage,
                  items: const [
                    DropdownMenuItem(value: 'my', child: Text('မြန်မာ')),
                    DropdownMenuItem(value: 'en', child: Text('English')),
                  ],
                  onChanged: (v) =>
                      v == null ? null : settings.setAppLanguage(v),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'ပြက္ခဒိန် ဘာသာစကား' : 'Calendar language'),
                subtitle: Text(
                  my
                      ? 'မြန်မာရက်စွဲများ ဘယ်စာနဲ့ ပြမလဲ'
                      : 'How the Myanmar dates themselves are shown',
                ),
                trailing: DropdownButton<String>(
                  value: settings.calendarLanguage,
                  items: const [
                    DropdownMenuItem(value: 'my', child: Text('မြန်မာ')),
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'zawgyi', child: Text('Zawgyi')),
                  ],
                  onChanged: (v) => v == null
                      ? null
                      : settings.setCalendarLanguage(v),
                ),
              ),
            ],
          ),
          // -------------------------------------------------- Calendar
          _section(
            my ? 'ပြက္ခဒိန်' : 'Calendar',
            [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune),
                title: Text(
                  my ? 'ပြက္ခဒိန် ပြင်ဆင်မှု' : 'Calendar Configuration',
                ),
                subtitle: Text(
                  my
                      ? 'အပတ်အစနေ့၊ အချိန်ဇုန်၊ ဘာသာစကား'
                      : 'Week start, time zone, languages',
                ),
                trailing: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('UTC+6:30'),
                    SizedBox(width: 4),
                    Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CalendarConfigScreen(),
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.design_services),
                title: Text(my ? 'Calendar Studio' : 'Calendar Studio'),
                subtitle: Text(
                  my
                      ? 'နံရံ / စားပွဲ / ဆိုရှယ် ပြက္ခဒိန် ဒီဇိုင်းဆွဲရန်'
                      : 'Design wall, desk and social calendars',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StudioScreen(),
                  ),
                ),
              ),
              const Divider(),
              _header(my ? 'ပြသမှု' : 'Display Preferences'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'ဖတ်ရလွယ်သော စာလုံး' : 'Easy reading'),
                subtitle: Text(
                  my
                      ? 'စာလုံးအရွယ်ကို Large (ကြီး) ထက် မသေးစေပါ'
                      : 'Keeps text at Large size or bigger',
                ),
                value: settings.easyReading,
                onChanged: settings.setEasyReading,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'ဇယား ပုံစံ' : 'Grid layout'),
                subtitle: Text(
                  my
                      ? 'လပြက္ခဒိန် ဇယား ဘယ်ပုံစံနဲ့ ပြမလဲ'
                      : 'How the month grid is laid out',
                ),
                trailing: DropdownButton<String>(
                  value: settings.layoutId,
                  items: allGridLayouts
                      .map((l) => DropdownMenuItem(
                            value: l.style.name,
                            child: Text(my ? l.nameMy : l.nameEn),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      v == null ? null : settings.setLayout(v),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'အပတ် အစနေ့' : 'Week starts on'),
                subtitle: Text(
                  my
                      ? 'ဇယားရဲ့ ပထမကော်လံ ဘယ်နေ့က စမလဲ'
                      : 'Which day is the first column of the grid',
                ),
                trailing: DropdownButton<int>(
                  value: settings.weekStart,
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Monday')),
                    DropdownMenuItem(value: 0, child: Text('Sunday')),
                  ],
                  onChanged: (v) =>
                      v == null ? null : settings.setWeekStart(v),
                ),
              ),
            ],
          ),
          // ------------------------------------------------- Reminders
          _section(
            my ? 'သတိပေးချက်' : 'Reminders',
            [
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
                  await _rescheduleReminders(settings);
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
                      await _rescheduleReminders(settings);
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
                  await _rescheduleReminders(settings);
                },
              ),
              if (settings.sabbathReminderEnabled)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    my ? 'ဥပုသ် သတိပေးချိန်' : 'Sabbath reminder time',
                  ),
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
                      await _rescheduleReminders(settings);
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
                  await _rescheduleReminders(settings);
                },
              ),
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
            ],
          ),
          // -------------------------------------------- Privacy & Data
          _section(
            my ? 'ကိုယ်ရေးအချက်အလက်နှင့် ဒေတာ' : 'Privacy & Data',
            [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  my ? 'အသုံးပြုမှု စာရင်း' : 'Usage statistics',
                ),
                subtitle: Text(
                  my
                      ? 'ပိတ်ထားသည် (မူလ) — ဖွင့်လျှင်လည်း သင့်ဖုန်းထဲမှာပဲ သိမ်းသည်၊ အပြင်ကို ဘာမှ မပို့ပါ'
                      : 'Off by default — even when on, it stays on your phone; nothing leaves the device',
                ),
                value: settings.usageStats,
                onChanged: settings.setUsageStats,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'အမှားအစီရင်ခံစာ' : 'Crash reports'),
                subtitle: Text(
                  my
                      ? 'ပိတ်ထားသည် (မူလ) — ဖွင့်လျှင်လည်း သင့်ဖုန်းထဲမှာပဲ သိမ်းသည်၊ အပြင်ကို ဘာမှ မပို့ပါ'
                      : 'Off by default — even when on, it stays on your phone; nothing leaves the device',
                ),
                value: settings.crashReports,
                onChanged: settings.setCrashReports,
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _backingUp
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.backup),
                title: Text(my ? 'Backup ထုတ်ရန်' : 'Back up my data'),
                subtitle: Text(
                  my
                      ? 'အဖြစ်အပျက်၊ မှတ်စု၊ ကုသိုလ်မှတ်တမ်းတို့ကို .json ဖိုင်တစ်ဖိုင်အဖြစ် သိမ်းမည်'
                      : 'Saves your events, notes and merit diary as one .json file',
                ),
                onTap: _backingUp ? null : () => _exportBackup(settings),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _restoring
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.restore),
                title: Text(my ? 'Backup ပြန်သွင်းရန်' : 'Restore from backup'),
                subtitle: Text(
                  my
                      ? 'ထုတ်ထားသော .json ဖိုင်ကို ရွေးပြီး ယခု ဒေတာအစား ပြန်သွင်းမည်'
                      : 'Pick an exported .json file — it replaces your current data',
                ),
                onTap: _restoring ? null : () => _importBackup(settings),
              ),
            ],
          ),
          // ------------------------------------------------------ Font
          _section(
            my ? 'ဖောင့်' : 'Font',
            [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'မြန်မာဖောင့်' : 'Myanmar font'),
                subtitle: Text(
                  my
                      ? 'Padauk — ြ စာလုံးများ မှန်ကန်စွာ ပေါ်သည်'
                      : 'Padauk renders medial-RA correctly',
                ),
                trailing: DropdownButton<String>(
                  value: settings.fontFamily,
                  items: const [
                    DropdownMenuItem(value: 'Padauk', child: Text('Padauk')),
                    DropdownMenuItem(
                      value: 'Pyidaungsu',
                      child: Text('Pyidaungsu'),
                    ),
                    DropdownMenuItem(
                      value: 'NotoSansMyanmar',
                      child: Text('Noto Sans Myanmar'),
                    ),
                    DropdownMenuItem(value: 'Zawgyi', child: Text('Zawgyi')),
                    DropdownMenuItem(
                      value: 'MyanmarFlower',
                      child: Text('Myanmar Flower'),
                    ),
                    DropdownMenuItem(
                      value: 'MyanmarJasmine',
                      child: Text('Myanmar Jasmine'),
                    ),
                    DropdownMenuItem(
                      value: 'MyanmarSagar',
                      child: Text('Myanmar Sagar'),
                    ),
                    DropdownMenuItem(value: 'System', child: Text('System')),
                  ],
                  onChanged: (v) =>
                      v == null ? null : settings.setFontFamily(v),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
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
                    _fontSizeChip(
                      my,
                      settings,
                      1.30,
                      my ? 'အကြီးဆုံး' : 'Extra Large',
                    ),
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
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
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
          // ------------------------------------------------ App Update
          _section(
            my ? 'App Update' : 'App update',
            [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(my ? 'Update စစ်ဆေးရန်' : 'Check for updates'),
                subtitle: Text(
                  _updateStatus.isEmpty
                      ? (my
                          ? 'GitHub Releases မှ စစ်ဆေးသည်'
                          : 'Checked via GitHub Releases')
                      : _updateStatus,
                ),
                trailing: _checking
                    ? const CircularProgressIndicator()
                    : const Icon(Icons.system_update),
                onTap: _checking ? null : () => _checkForUpdate(settings),
              ),
            ],
          ),
          // ----------------------------------------------------- About
          _section(
            my ? 'အကြောင်း' : 'About',
            [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.info),
                title: Text(
                  my ? 'AIO HUB PSM အကြောင်း' : 'About AIO HUB PSM',
                ),
                subtitle: Text(
                  my
                      ? 'ထုတ်လုပ်သူ၊ ဆက်သွယ်ရန်နှင့် လိုင်စင်'
                      : 'Maker, contacts and licence',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AboutScreen(),
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.new_releases),
                title: Text(my ? 'အသစ်အပြောင်းအလဲများ' : "What's New"),
                subtitle: Text(
                  my
                      ? 'ဗားရှင်းအသစ်မှာ ဘာတွေ ပါလာလဲ'
                      : 'What each version brought',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const WhatsNewScreen(),
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.article),
                title: Text(
                  my ? 'Open Source လိုင်စင်များ' : 'Open Source Licenses',
                ),
                subtitle: Text(
                  my
                      ? 'ဤအက်ပ်မှာ အသုံးပြုထားသော open source စာကြည့်တိုက်များ'
                      : 'The open source libraries used in this app',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'AIO Myanmar Calendar',
                  applicationVersion: '1.0.0+1',
                ),
              ),
            ],
          ),
          _section(
            my ? 'ပြန်လည်သတ်မှတ်ခြင်း' : 'Reset',
            [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.restart_alt, color: Colors.red),
                title: Text(
                  my ? 'ဆက်တင်အားလုံး ပြန်လည်သတ်မှတ်မည်' : 'Reset All Settings',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  my
                      ? 'Theme, ဘာသာစကား, သတိပေးချက်များ အားလုံး မူလအတိုင်း ပြန်ဖြစ်မည်။ အဖြစ်အပျက်၊ မှတ်စုနှင့် ကုသိုလ်မှတ်တမ်းများ မထိခိုက်ပါ။'
                      : 'Theme, language and reminders go back to defaults. Events, notes and merit entries are not touched.',
                ),
                onTap: () => _confirmReset(settings),
              ),
            ],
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

  // ------------------------------------------------------------------
  // Backup & restore
  // ------------------------------------------------------------------

  Future<void> _exportBackup(AppSettings settings) async {
    setState(() => _backingUp = true);
    try {
      await const BackupService().exportBackup(
        eventService: const EventService(),
        notesService: const NotesService(),
        meritService: const MeritService(),
        settings: settings,
      );
      if (!mounted) return;
      _snack(
        settings.isMyanmar
            ? 'Backup ဖိုင်ကို မျှဝေရန် အဆင်သင့်ဖြစ်ပါပြီ'
            : 'Backup file ready to share',
      );
    } catch (e) {
      if (!mounted) return;
      _snack(
        settings.isMyanmar
            ? 'Backup ထုတ်၍ မရပါ: $e'
            : 'Could not create the backup: $e',
      );
    } finally {
      if (mounted) setState(() => _backingUp = false);
    }
  }

  Future<void> _importBackup(AppSettings settings) async {
    setState(() => _restoring = true);
    try {
      final summary = await const BackupService().importBackup(
        eventService: const EventService(),
        notesService: const NotesService(),
        meritService: const MeritService(),
        settings: settings,
      );
      if (!mounted) return;
      if (summary == null) return; // user cancelled the picker
      await _rescheduleReminders(settings);
      final my = settings.isMyanmar;
      _snack(
        my
            ? 'ပြန်သွင်းပြီးပါပြီ — အဖြစ်အပျက် ${summary.events} ခု, '
                'မှတ်စု ${summary.notes} ခု, ကုသိုလ် ${summary.merit} ခု'
                '${summary.skipped > 0 ? ' (ပျက်နေသော ${summary.skipped} ခု ကျော်သွားသည်)' : ''}'
            : 'Restored — ${summary.events} events, ${summary.notes} notes, '
                '${summary.merit} merit entries'
                '${summary.skipped > 0 ? ' (${summary.skipped} broken entries skipped)' : ''}',
      );
    } on BackupException catch (e) {
      if (!mounted) return;
      _snack(e.message);
    } catch (e) {
      if (!mounted) return;
      _snack(
        settings.isMyanmar
            ? 'Backup ပြန်သွင်း၍ မရပါ: $e'
            : 'Could not restore the backup: $e',
      );
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Reset All Settings: confirm first, then restore fresh-install
  /// defaults (events, notes and merit entries are not touched).
  Future<void> _confirmReset(AppSettings settings) async {
    final my = settings.isMyanmar;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => GlassAlertDialog(
        title: Text(
          my ? 'ဆက်တင်အားလုံး ပြန်လည်သတ်မှတ်မလား?' : 'Reset all settings?',
        ),
        content: Text(
          my
              ? 'Theme, ဘာသာစကား, သတိပေးချက်များ အားလုံး မူလအတိုင်း ပြန်ဖြစ်မည်။ အဖြစ်အပျက်၊ မှတ်စုနှင့် ကုသိုလ်မှတ်တမ်းများ မထိခိုက်ပါ။'
              : 'Theme, language and reminders go back to defaults. Events, notes and merit entries are not touched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(my ? 'မလုပ်ပါ' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(my ? 'ပြန်လည်သတ်မှတ်မည်' : 'Reset'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await settings.resetAll();
    if (!mounted) return;
    _snack(
      my ? 'ဆက်တင်များ မူလအတိုင်း ပြန်ဖြစ်သွားပါပြီ' : 'Settings reset to defaults',
    );
  }

  // ------------------------------------------------------------------
  // Update check (unchanged behaviour)
  // ------------------------------------------------------------------

  Future<void> _checkForUpdate(AppSettings settings) async {
    final my = settings.isMyanmar;
    setState(() => _checking = true);
    final info = await checkForUpdate(
      currentVersion: '1.0.0',
      currentBuildNumber: 1,
      updateCheckUrl:
          settings.updateCheckUrl.isEmpty ? null : settings.updateCheckUrl,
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
          title: Text(
            my
                ? 'Update အသစ် ${info.latestVersion}'
                : 'Update ${info.latestVersion} available',
          ),
          content: Text(
            info.releaseNotes.isEmpty ? info.releaseUrl : info.releaseNotes,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(my ? 'နောက်မှ' : 'Later'),
            ),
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

  Widget _section(String title, List<Widget> children) => GlassCard(
        margin: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(title),
            ...children,
          ],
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
