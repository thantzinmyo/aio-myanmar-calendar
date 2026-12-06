import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:myanmar_calendar_dart/ai.dart';
import 'package:myanmar_calendar_dart/myanmar_calendar_dart.dart'
    hide Holiday;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/holidays.dart';
import '../models/calendar_event.dart';
import '../models/day_note.dart';
import '../services/calendar_service.dart';
import '../services/day_types.dart';
import '../services/event_service.dart';
import '../services/notes_service.dart';
import '../services/platform_file.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/day_share_card.dart';
import '../widgets/glass_card.dart';

/// Day details + astrology, in Burmese wording as people say it.
/// The share action renders the day as a card and shares it as a PNG.
class DayDetailScreen extends StatefulWidget {
  final DateTime date;

  const DayDetailScreen({super.key, required this.date});

  @override
  State<DayDetailScreen> createState() => _DayDetailScreenState();
}

class _DayDetailScreenState extends State<DayDetailScreen> {
  final GlobalKey _shareKey = GlobalKey();
  List<CalendarEvent> _events = <CalendarEvent>[];
  DayNote? _note;
  bool _loading = true;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _loadDayData();
  }

  Future<void> _loadDayData() async {
    final List<CalendarEvent> events =
        await const EventService().eventsOn(widget.date);
    final DayNote? note =
        await const NotesService().noteFor(widget.date);
    if (!mounted) return;
    setState(() {
      _events = events;
      _note = note;
      _loading = false;
    });
  }

  /// Share preview: shows the card first, then captures it as a PNG
  /// and opens the system share sheet (on web the PNG downloads).
  Future<void> _showSharePreview(
    BuildContext context,
    MyanmarDay day,
    List<Holiday> holidays,
    bool my,
  ) async {
    final double cardWidth =
        (MediaQuery.of(context).size.width - 48).clamp(280.0, 360.0);
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RepaintBoundary(
                  key: _shareKey,
                  child: DayShareCard(
                    date: widget.date,
                    day: day,
                    holidays: holidays,
                    events: _events,
                    note: _note,
                    width: cardWidth,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _sharing
                          ? null
                          : () => Navigator.of(dialogContext).pop(),
                      child: Text(my ? 'ပိတ်မယ်' : 'Close'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _sharing
                          ? null
                          : () => _shareCard(dialogContext, my),
                      icon: _sharing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.share),
                      label: Text(my ? 'မျှဝေမယ်' : 'Share'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _shareCard(BuildContext dialogContext, bool my) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final RenderObject? obj =
          _shareKey.currentContext?.findRenderObject();
      final RenderRepaintBoundary? boundary =
          obj is RenderRepaintBoundary ? obj : null;
      if (boundary == null) throw StateError('share card not rendered');
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? bytes =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('share card render failed');
      final String name =
          'aio-day-${widget.date.year}${widget.date.month.toString().padLeft(2, '0')}${widget.date.day.toString().padLeft(2, '0')}.png';
      final String path = await saveBytesToTempFile(
        bytes.buffer.asUint8List(),
        name,
        mimeType: 'image/png',
      );
      await shareFile(path, text: 'AIO Myanmar Calendar');
      if (!mounted) return;
      Navigator.of(dialogContext).pop();
      if (kIsWeb) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(my ? 'ပုံ ဒေါင်းလိုက်ပါပြီ' : 'Image downloaded'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            my ? 'မျှဝေ၍ မရပါ — ထပ်စမ်းကြည့်ပါ' : 'Could not share — try again',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  /// AI Horoscope Prompt: copies a ready-made prompt for this day
  /// (nakhat, mahabote, astro days, naga head) built by the engine's
  /// AIPromptService, in the current UI language.
  Future<void> _copyAiPrompt(BuildContext context, bool my) async {
    final complete = MyanmarCalendar.getCompleteDateFor(
      widget.date.year,
      widget.date.month,
      widget.date.day,
    );
    final prompt = AIPromptService.generatePrompt(
      complete,
      language: my ? Language.myanmar : Language.english,
    );
    await Clipboard.setData(ClipboardData(text: prompt));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          my ? 'AI prompt ကို ကူးယူပြီးပါပြီ' : 'AI prompt copied',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    final day = CalendarService.dayFor(widget.date);
    final nextFull = CalendarService.nextFullMoon(widget.date);
    final nextNew = CalendarService.nextNewMoon(widget.date);
    final nextSabbath = CalendarService.nextSabbath(widget.date);
    final holidays = holidaysOnWestern(widget.date);
    final shan = CalendarService.shanYear(widget.date);
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'နေ့အသေးစိတ်' : 'Day details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: my ? 'မျှဝေရန်' : 'Share',
            onPressed: () => _showSharePreview(context, day, holidays, my),
          ),
        ],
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
              // Values come from the engine as English keys ('Yatyaza',
              // 'Afternoon Pyathada', 'Human', 'Bhadrapaha'); the Burmese
              // UI shows the engine's own Burmese translation instead.
              _row(my ? 'ရက်ရာဇာ' : 'Yatyaza',
                  _dayTypeValue(day.yatyaza, my)),
              _row(my ? 'ပြဿဒါး' : 'Pyathada',
                  _dayTypeValue(day.pyathada, my)),
              _row(my ? 'နက္ခတ်' : 'Nakhat',
                  _dayTypeValue(day.nakhat, my)),
              if (day.yearName.isNotEmpty)
                _row(my ? 'နှစ်အမည်' : 'Year name',
                    _dayTypeValue(day.yearName, my)),
              const SizedBox(height: 12),
              _nagahle(theme, my),
            ],
          ),
          // AI Horoscope Prompt: one tap copies a ready-made prompt
          // for this day (see reference row: purple sparkle icon,
          // title + subtitle + chevron).
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => _copyAiPrompt(context, my),
              borderRadius: BorderRadius.circular(22),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C5CF6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          my ? 'AI ဗေဒင် Prompt' : 'AI Horoscope Prompt',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          my
                              ? 'ဒီနေ့အတွက် အဆင်သင့် prompt ကို ကူးယူပါ'
                              : 'Copy a ready-made prompt for this day',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color:
                                theme.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: theme.onSurface.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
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
              if (_loading)
                const CircularProgressIndicator()
              else if (_events.isEmpty)
                Text(
                  my ? 'အဖြစ်အပျက် မရှိပါ' : 'No events',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                )
              else
                Column(
                  children: _events
                      .map((e) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              e.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              e.location ?? '',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: theme.onSurface
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.share),
                              tooltip:
                                  my ? 'မျှဝေရန်' : 'Share',
                              onPressed: () => _shareEvent(e),
                            ),
                          ))
                      .toList(),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Share one event as plain text through the system share sheet
  /// (share_plus — already a dependency, used by the Studio export).
  Future<void> _shareEvent(CalendarEvent e) async {
    final lines = <String>[e.title];
    final d = widget.date;
    lines.add('${d.day}/${d.month}/${d.year}');
    if (e.location != null && e.location!.isNotEmpty) {
      lines.add(e.location!);
    }
    if (e.notes != null && e.notes!.isNotEmpty) {
      lines.add(e.notes!);
    }
    lines.add('— AIO Myanmar Calendar');
    await Share.share(lines.join('\n'));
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

  /// Display value for one engine day-type string: '—' when empty,
  /// the engine's Burmese translation in the Burmese UI, the raw
  /// English value in the English UI.
  String _dayTypeValue(String value, bool my) {
    if (value.isEmpty) return '—';
    return my ? burmeseDayType(value) : value;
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
    final dir = heads[widget.date.weekday % heads.length];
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
