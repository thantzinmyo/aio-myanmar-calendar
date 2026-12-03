import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/holidays.dart';
import '../services/calendar_service.dart';
import '../services/settings_service.dart';
import '../services/widget_backend.dart';
import '../services/widget_service.dart';
import '../themes/app_themes.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';

/// Widgets screen (Settings → Widgets).
///
/// Shows the four home-screen widgets — Today, Moon, Week, Countdown —
/// as preview cards rendered in Flutter from live data, in the current
/// theme colours (bold/crisp, Burmese/English per the app language).
/// The native previews in android/.../drawable/widget_preview_*.png
/// exist too (the system pin dialog shows them), but these cards are
/// the deliverable: they follow the theme, the PNGs cannot.
///
/// Tapping a card pins that widget to the home screen. Android does NOT
/// let an app silently place a widget: the flow is
/// AppWidgetManager.requestPinAppWidget(), exposed by home_widget 0.9.4
/// as [HomeWidget.requestPinWidget] (checked in the published plugin —
/// no custom MethodChannel was needed, so MainActivity.kt is untouched).
/// The system shows a confirmation dialog and, on confirm, the launcher
/// adds the widget. Launchers that do not support pinning get a plain
/// Burmese message telling the user to long-press the home screen →
/// Widgets → AIO Myanmar Calendar instead.
class WidgetsScreen extends StatelessWidget {
  const WidgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    final theme = themeById(settings.themeId);
    final now = LiveClock.now();
    final today = CalendarService.dayFor(now);
    final fullMoon = CalendarService.nextFullMoon(now);
    final fullIn = fullMoon == null ? -1 : fullMoon.difference(now).inDays;
    final next = _nextPublicHoliday(now);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'Widgets' : 'Widgets'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Text(
              my
                  ? 'Widget တစ်ခုကို နှိပ်ပြီး Home screen မှာ တင်ပါ။ ဖုန်းက အတည်ပြုချက် တောင်းပါမယ်။'
                  : 'Tap a widget to pin it to your home screen. Your phone will ask for confirmation.',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          _WidgetCard(
            title: my ? 'ဒီနေ့' : 'Today',
            subtitle: my
                ? 'ရက်စွဲကြီး + မြန်မာရက် + နာရီ'
                : 'Big date + Myanmar date + clock',
            onPin: () => _pin(context, _WidgetKind.today),
            child: _TodayPreview(today: today, theme: theme, my: my),
          ),
          _WidgetCard(
            title: my ? 'လ' : 'Moon',
            subtitle: my
                ? 'လအခြေအနေ + လပြည့်အထိ ရက်'
                : 'Moon phase + days to full moon',
            onPin: () => _pin(context, _WidgetKind.moon),
            child: _MoonPreview(
              today: today,
              fullIn: fullIn,
              theme: theme,
              my: my,
            ),
          ),
          _WidgetCard(
            title: my ? 'တစ်ပတ်' : 'Week',
            subtitle: my
                ? '၇ ရက် + ဒီနေ့ကို အမှတ်အသားပြု'
                : '7-day strip with today highlighted',
            onPin: () => _pin(context, _WidgetKind.week),
            child: _WeekPreview(now: now, theme: theme, my: my),
          ),
          _WidgetCard(
            title: my ? 'ရေတွက်မှု' : 'Countdown',
            subtitle: my
                ? 'နောက်ပိတ်ရက်အထိ ရက်'
                : 'Days to the next holiday',
            onPin: () => _pin(context, _WidgetKind.countdown),
            child: _CountdownPreview(next: next, theme: theme, my: my),
          ),
        ],
      ),
    );
  }

  /// Next public holiday (within a year), mirroring
  /// WidgetService.updateTodayWidget's own search.
  static ({String nameMy, String nameEn, int inDays, DateTime date})?
  _nextPublicHoliday(DateTime today) {
    for (var i = 1; i < 366; i++) {
      final check = DateTime(today.year, today.month, today.day + i);
      final found = holidaysOnWestern(
        check,
      ).where((h) => h.type == HolidayType.public).toList();
      if (found.isNotEmpty) {
        return (
          nameMy: found.first.nameMy,
          nameEn: found.first.nameEn,
          inDays: i,
          date: check,
        );
      }
    }
    return null;
  }

  static String _moonLabel(String phase, bool my) {
    switch (phase) {
      case 'full':
        return my ? 'လပြည့်' : 'Full moon';
      case 'new':
        return my ? 'လကွယ်' : 'New moon';
      case 'waning':
        return my ? 'လဆုတ်' : 'Waning';
      case 'waxing':
      default:
        return my ? 'လဆန်း' : 'Waxing';
    }
  }

  /// Tap → pin flow. Pushes fresh widget data first so the pinned
  /// widget renders at once, then asks the system to pin. Every
  /// failure lands on the manual-add message — never a crash, never
  /// a silent nothing.
  ///
  /// The pin request itself never reports refusal: home_widget passes
  /// a null callback to requestPinAppWidget, so the call always looks
  /// successful — even when the user dismisses the system dialog or
  /// the launcher refuses. The only proof is the home screen itself,
  /// so the installed-widget count is compared before and after, with
  /// a short wait for the user to confirm the dialog. If no new
  /// instance lands, the manual-add message is shown.
  static Future<void> _pin(BuildContext context, _WidgetKind kind) async {
    final settings = context.read<AppSettings>();
    final my = settings.isMyanmar;
    final messenger = ScaffoldMessenger.of(context);
    void tell(String message) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }

    if (kIsWeb) {
      tell(
        my
            ? 'Web မှာ home widget မရပါ — Android အက်ပ်တွင်သာ ရပါသည်။'
            : 'Home widgets are not available on web — Android app only.',
      );
      return;
    }
    // Fresh data for the native widget before pinning.
    try {
      await WidgetService.updateTodayWidget();
    } catch (_) {
      // Best-effort: pinning can still go ahead with the last data.
    }
    bool supported = false;
    try {
      supported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      supported = false;
    }
    if (!supported) {
      tell(
        my
            ? 'ဒီဖုန်းမှာ widget တိုက်ရိုက်တင်လို့ မရပါ။ Home screen ကို ကြာကြာဖိပြီး Widgets → AIO Myanmar Calendar ကို ရွေးပါ။'
            : 'This phone cannot pin widgets directly. Long-press the home screen → Widgets → AIO Myanmar Calendar.',
      );
      return;
    }
    final before = await WidgetService.installedWidgetCount(
      kind.qualifiedName,
    );
    try {
      await HomeWidget.requestPinWidget(
        qualifiedAndroidName: kind.qualifiedName,
      );
    } catch (_) {
      tell(
        my
            ? 'Widget တင်၍ မရပါ။ Home screen ကို ကြာကြာဖိပြီး Widgets → AIO Myanmar Calendar ကို ရွေးပါ။'
            : 'Could not pin the widget. Long-press the home screen → Widgets → AIO Myanmar Calendar.',
      );
      return;
    }
    final landed = await WidgetService.waitForWidgetInstalled(
      kind.qualifiedName,
      before,
    );
    if (!landed) {
      tell(
        my
            ? 'Widget တင်၍ မရပါ။ Home screen ကို ကြာကြာဖိပြီး Widgets → AIO Myanmar Calendar ကို ရွေးပါ။'
            : 'Could not pin the widget. Long-press the home screen → Widgets → AIO Myanmar Calendar.',
      );
    }
  }
}

/// The four native providers (package com.aiohub.psm.calendar).
enum _WidgetKind {
  today('com.aiohub.psm.calendar.AioTodayWidget'),
  moon('com.aiohub.psm.calendar.AioMoonWidget'),
  week('com.aiohub.psm.calendar.AioWeekWidget'),
  countdown('com.aiohub.psm.calendar.AioCountdownWidget');

  final String qualifiedName;
  const _WidgetKind(this.qualifiedName);
}

/// One tappable preview card: header + Flutter-rendered preview +
/// "tap to add" hint. Text on the card follows the theme (onSurface
/// body, accentText labels, textOn() on solid fills).
class _WidgetCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onPin;
  final Widget child;

  const _WidgetCard({
    required this.title,
    required this.subtitle,
    required this.onPin,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    final theme = themeById(settings.themeId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onPin,
        borderRadius: BorderRadius.circular(22),
        child: GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: theme.onSurface.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.add_to_home_screen, color: theme.accentText),
                ],
              ),
              const SizedBox(height: 12),
              child,
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.touch_app, size: 16, color: theme.accentText),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      my
                          ? 'နှိပ်ပြီး Home screen မှာ တင်ပါ'
                          : 'Tap to add to home screen',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: theme.accentText,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today preview: big day number + Myanmar date + western date +
/// moon phase + ticking clock + weekday — the native layout's shape.
class _TodayPreview extends StatelessWidget {
  final MyanmarDay today;
  final CalendarTheme theme;
  final bool my;

  const _TodayPreview({
    required this.today,
    required this.theme,
    required this.my,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final weekday = WidgetService.myanmarWeekdayNames[(today.western.weekday - 1) % 7];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${today.western.day}',
          style: TextStyle(
            fontSize: 44,
            fontWeight: FontWeight.bold,
            color: t.onSurface,
            height: 1,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                today.formattedMyanmar.isNotEmpty
                    ? today.formattedMyanmar
                    : '${today.myanmarYear} ${myanmarMonthNamesMy[today.myanmarMonth - 1]} ${today.myanmarDay} ရက်',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: t.onSurface,
                ),
              ),
              Text(
                '${today.western.day}/${today.western.month}/${today.western.year}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: t.onSurface.withValues(alpha: 0.85),
                ),
              ),
              Text(
                WidgetsScreen._moonLabel(today.moonPhase, my),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: t.sabbathColor,
                ),
              ),
              const SizedBox(height: 6),
              LiveClock(
                label: my ? 'အချိန်' : 'Time',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: t.sabbathColor,
                ),
              ),
              Text(
                my ? weekday : _weekdayEn(today.western.weekday),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: t.sabbathColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _weekdayEn(int weekday) => const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ][(weekday - 1) % 7];
}

/// Moon preview: phase label + days to full moon.
class _MoonPreview extends StatelessWidget {
  final MyanmarDay today;
  final int fullIn;
  final CalendarTheme theme;
  final bool my;

  const _MoonPreview({
    required this.today,
    required this.fullIn,
    required this.theme,
    required this.my,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          my ? 'လအခြေအနေ' : 'Moon phase',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: t.accentText,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.nightlight_round, size: 28, color: t.accentText),
            const SizedBox(width: 8),
            Text(
              WidgetsScreen._moonLabel(today.moonPhase, my),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: t.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          fullIn < 0
              ? (my ? 'လပြည့်ရက် မသိရသေးပါ' : 'Full moon date unknown')
              : (my
                    ? 'လပြည့်နေ့အထိ $fullIn ရက်'
                    : '$fullIn days to full moon'),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: t.onSurface.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}

/// Week preview: 7-day strip (Monday-first) with today highlighted.
class _WeekPreview extends StatelessWidget {
  final DateTime now;
  final CalendarTheme theme;
  final bool my;

  const _WeekPreview({required this.now, required this.theme, required this.my});

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final monday = now.subtract(Duration(days: (now.weekday - 1) % 7));
    const weekdaysMy = ['လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ', 'နွေ'];
    const weekdaysEn = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          my ? 'ဒီအပတ်' : 'This week',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: t.accentText,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: List.generate(7, (i) {
            final day = monday.add(Duration(days: i));
            final isToday =
                day.day == now.day &&
                day.month == now.month &&
                day.year == now.year;
            return Expanded(
              child: Column(
                children: [
                  Text(
                    my ? weekdaysMy[i] : weekdaysEn[i],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: t.onSurface.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isToday ? t.todayColor : null,
                      borderRadius: BorderRadius.circular(10),
                      border: isToday
                          ? null
                          : Border.all(color: t.accent.withValues(alpha: 0.4)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isToday ? textOn(t.todayColor) : t.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// Countdown preview: big days-to-go + holiday name + date.
class _CountdownPreview extends StatelessWidget {
  final ({String nameMy, String nameEn, int inDays, DateTime date})? next;
  final CalendarTheme theme;
  final bool my;

  const _CountdownPreview({required this.next, required this.theme, required this.my});

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final n = next;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          my ? 'နောက်ပိတ်ရက်' : 'Next holiday',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: t.accentText,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              n == null ? '—' : '${n.inDays}',
              style: TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.bold,
                color: t.accentText,
                height: 1,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n == null
                        ? (my ? 'ပိတ်ရက် မရှိပါ' : 'No holiday found')
                        : (my ? n.nameMy : n.nameEn),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: t.onSurface,
                    ),
                  ),
                  if (n != null)
                    Text(
                      '${n.date.day}/${n.date.month}/${n.date.year} · ${my ? '${n.inDays} ရက် လိုပါသေးတယ်' : 'in ${n.inDays} days'}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: t.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
