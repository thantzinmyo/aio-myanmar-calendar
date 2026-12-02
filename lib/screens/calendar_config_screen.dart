// Calendar Configuration — the calendar's own ground rules:
// which day the week starts on, which timezone it runs on, which
// language the dates are shown in, and where the numbers come from.
// Original AIO wording; the engine itself is never credited here.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/calendar_service.dart';
import '../services/settings_service.dart';
import '../widgets/glass_card.dart';

/// Calendar Configuration: week start, timezone, languages, and the
/// Shan year for today (the engine already exposes it).
class CalendarConfigScreen extends StatefulWidget {
  const CalendarConfigScreen({super.key});

  @override
  State<CalendarConfigScreen> createState() => _CalendarConfigScreenState();
}

class _CalendarConfigScreenState extends State<CalendarConfigScreen> {
  late Timer _clock;
  DateTime _myanmarNow = _myanmarTime();

  /// Current time in Myanmar Standard Time (UTC+6:30), derived from UTC
  /// so it is right whatever the phone's own timezone is set to.
  static DateTime _myanmarTime() =>
      DateTime.now().toUtc().add(const Duration(hours: 6, minutes: 30));

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _myanmarNow = _myanmarTime()),
    );
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  String _clockLabel(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}:'
      '${t.second.toString().padLeft(2, '0')}';

  String _dateLabel(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}/'
      '${t.month.toString().padLeft(2, '0')}/${t.year}';

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    final today = DateTime.now();
    final shanYear = CalendarService.shanYear(today);
    final myanmarDay = CalendarService.dayFor(today);

    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'ပြက္ခဒိန် ပြင်ဆင်မှု' : 'Calendar Configuration'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(my ? 'အချိန်ဇုန်' : 'Time zone'),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text(
                    my
                        ? 'မြန်မာ စံတော်ချိန် — UTC+6:30'
                        : 'Myanmar Standard Time — UTC+6:30',
                  ),
                  subtitle: Text(
                    my
                        ? 'ရက်စွဲအားလုံး မြန်မာစံတော်ချိန်ဖြင့် တွက်ချက်သည်'
                        : 'Every date in this app is calculated in Myanmar Standard Time',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.access_time),
                  title: Text(
                    my ? 'ယခု မြန်မာအချိန်' : 'Current Myanmar time',
                  ),
                  trailing: Text(
                    _clockLabel(_myanmarNow),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(_dateLabel(_myanmarNow)),
                ),
              ],
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(my ? 'ရက်သတ္တပတ်' : 'Week'),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(my ? 'အပတ် အစနေ့' : 'Week starts on'),
                  subtitle: Text(
                    my
                        ? 'ပြက္ခဒိန်ဇယားရဲ့ ပထမကော်လံ ဘယ်နေ့က စမလဲ ရွေးပါ'
                        : 'Choose which day is the first column of the calendar grid',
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
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(my ? 'ဘာသာစကား' : 'Language'),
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
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(my ? 'ယနေ့' : 'Today'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(my ? 'ရှမ်းနှစ်ကို ဦးစားပေးပြမည်' : 'Prefer Shan Year'),
                  subtitle: Text(
                    my
                        ? 'ဖွင့်ထားလျှင် ရှမ်းနှစ်ကို မြန်မာရက်ထက် အရင်ပြမည်'
                        : 'When on, the Shan year is shown before the Myanmar date',
                  ),
                  value: settings.preferShanYear,
                  onChanged: settings.setPreferShanYear,
                ),
                if (shanYear.isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month),
                    title: Text(my ? 'ရှမ်းနှစ်' : 'Shan year'),
                    subtitle: Text(
                      my
                          ? 'ယနေ့အတွက် ရှမ်းပြက္ခဒိန်နှစ်'
                          : 'The Shan calendar year for today',
                    ),
                    trailing: Text(
                      shanYear,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.nightlight_round),
                  title: Text(my ? 'ယနေ့ မြန်မာရက်' : "Today's Myanmar date"),
                  subtitle: Text(myanmarDay.formattedMyanmar),
                ),
              ],
            ),
          ),
          GlassCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.offline_bolt),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    my
                        ? 'ရက်စွဲအားလုံး သင့်ဖုန်းထဲမှာပဲ တွက်ချက်သည် — အင်တာနက် မလိုပါ။'
                        : 'Every date is calculated on your phone — no internet needed.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(String title) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      );
}
