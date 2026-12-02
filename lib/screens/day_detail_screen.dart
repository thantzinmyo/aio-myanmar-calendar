import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/holidays.dart';
import '../services/calendar_service.dart';
import '../services/event_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';

/// Day details + astrology, in Burmese wording as people say it.
class DayDetailScreen extends StatelessWidget {
  final DateTime date;

  const DayDetailScreen({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    final day = CalendarService.dayFor(date);
    final nextFull = CalendarService.nextFullMoon(date);
    final nextNew = CalendarService.nextNewMoon(date);
    final nextSabbath = CalendarService.nextSabbath(date);
    final holidays = holidaysOnWestern(date);
    final shan = CalendarService.shanYear(date);
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'နေ့အသေးစိတ်' : 'Day details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _card(
            context,
            theme,
            title: my ? 'မြန်မာရက်' : 'Myanmar date',
            children: [
              // Prefer Shan Year: the Shan year leads the card when on,
              // otherwise it sits after the Sasana year as before.
              if (settings.preferShanYear && shan.isNotEmpty)
                _row(my ? 'ရှမ်းနှစ်' : 'Shan year', shan),
              _row(my ? 'မြန်မာနှစ်' : 'Myanmar year', '${day.myanmarYear}'),
              _row(
                my ? 'မြန်မာလ' : 'Myanmar month',
                my
                    ? myanmarMonthNamesMy[day.myanmarMonth - 1]
                    : myanmarMonthNamesEn[day.myanmarMonth - 1],
              ),
              _row(my ? 'ရက်' : 'Day', '${day.myanmarDay}'),
              _row(my ? 'သာသနာနှစ်' : 'Sasana year', '${day.sasanaYear}'),
              if (!settings.preferShanYear && shan.isNotEmpty)
                _row(my ? 'ရှမ်းနှစ်' : 'Shan year', shan),
              if (day.formattedMyanmar.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    day.formattedMyanmar,
                    style: TextStyle(
                      color: theme.accentText,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
            ],
          ),
          _card(
            context,
            theme,
            title: my ? 'လ နှင့် နက္ခတ်' : 'Moon & astrology',
            children: [
              _row(my ? 'လအခြေအနေ' : 'Moon phase', _moonMy(day.moonPhase, my)),
              if (nextFull != null)
                _row(
                  my ? 'နောက်လပြည့်' : 'Next full moon',
                  '${nextFull.day}/${nextFull.month}/${nextFull.year}',
                ),
              if (nextNew != null)
                _row(
                  my ? 'နောက်လကွယ်' : 'Next new moon',
                  '${nextNew.day}/${nextNew.month}/${nextNew.year}',
                ),
              if (nextSabbath != null)
                _row(
                  my ? 'နောက်ဥပုသ်' : 'Next Sabbath',
                  '${nextSabbath.day}/${nextSabbath.month}/${nextSabbath.year}',
                ),
              if (day.isSabbath)
                Chip(label: Text(my ? 'ဥပုသ် နေ့' : 'Sabbath day')),
              const SizedBox(height: 8),
              _row(my ? 'ရက်ရာဇာ' : 'Yatyaza', day.yatyaza.isEmpty ? '—' : day.yatyaza),
              _row(my ? 'ပြဿဒါး' : 'Pyathada', day.pyathada.isEmpty ? '—' : day.pyathada),
              _row(my ? 'နက္ခတ်' : 'Nakhat', day.nakhat.isEmpty ? '—' : day.nakhat),
              if (day.yearName.isNotEmpty)
                _row(my ? 'နှစ်အမည်' : 'Year name', day.yearName),
              const SizedBox(height: 12),
              _nagahle(theme, my),
            ],
          ),
          if (holidays.isNotEmpty)
            _card(
              context,
              theme,
              title: my ? 'ပိတ်ရက် / အထိမ်းအမှတ်' : 'Holidays',
              children: holidays
                  .map(
                    (h) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        my ? h.nameMy : h.nameEn,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        my ? h.descriptionMy : h.descriptionEn,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: theme.onSurface.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          _card(
            context,
            theme,
            title: my ? 'ဒီနေ့ရဲ့ အဖြစ်အပျက်များ' : "Today's events",
            children: [
              FutureBuilder<List<dynamic>>(
                future: EventService().eventsOn(date),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const CircularProgressIndicator();
                  }
                  final events = snap.data ?? [];
                  if (events.isEmpty) {
                    return Text(
                      my ? 'အဖြစ်အပျက် မရှိပါ' : 'No events',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    );
                  }
                  return Column(
                    children: events
                        .map((e) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                e.title as String,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                e.location ?? '',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: theme.onSurface
                                      .withValues(alpha: 0.85),
                                ),
                              ),
                            ))
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, CalendarTheme theme,
      {required String title, required List<Widget> children}) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.onSurface,
            ),
          ),
          const Divider(),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  String _moonMy(String phase, bool my) {
    if (!my) return phase;
    switch (phase) {
      case 'full':
        return 'လပြည့်';
      case 'new':
        return 'လကွယ်';
      case 'waxing':
        return 'လဆန်း';
      case 'waning':
        return 'လဆုတ်';
      default:
        return phase;
    }
  }

  /// Nagahle (နဂါးလှည့်) compass — which way the dragon's head turns.
  /// Traditional rule: the head turns by weekday; shown as a simple compass.
  Widget _nagahle(CalendarTheme theme, bool my) {
    const heads = ['အရှေ့', 'အနောက်', 'တောင်', 'မြောက်', 'အရှေ့တောင်', 'အနောက်မြောက်', 'အရှေ့မြောက်'];
    final dir = heads[date.weekday % heads.length];
    return GlassCard(
      padding: const EdgeInsets.all(12),
      borderColor: theme.accent,
      borderRadius: 16,
      child: Row(
        children: [
          Icon(Icons.explore, size: 28, color: theme.accentText),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              my
                  ? 'နဂါးခေါင်း လှည့်ရာ: $dir'
                  : 'Nagahle head turns: $dir',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
