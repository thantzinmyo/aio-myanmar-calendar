import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../layouts/grid_layouts.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';

/// Display Preferences (reference: the mCal Display Preferences
/// screen): what the month grid and its legend show. All toggles are
/// ON by default, so existing screens look unchanged until the user
/// turns something off.
class DisplayPrefsScreen extends StatelessWidget {
  const DisplayPrefsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'ပြသမှု ရွေးချယ်စရာများ' : 'Display Preferences'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _toggle(
            context,
            theme,
            icon: Icons.celebration,
            title: my ? 'ပိတ်ရက်များ ပြရန်' : 'Show Holidays',
            subtitle: my
                ? 'ပိတ်ရက်နေ့များကို ဇယားကွက်တွင် အမှတ်အသားပြုရန်'
                : 'Mark holiday days in the month grid',
            value: settings.showHolidays,
            onChanged: settings.setShowHolidays,
          ),
          _toggle(
            context,
            theme,
            icon: Icons.nights_stay,
            title: my ? 'ဥပုသ် ပြရန်' : 'Show Sabbath',
            subtitle: my
                ? 'ဥပုသ်နေ့များကို ဇယားကွက်တွင် အမှတ်အသားပြုရန်'
                : 'Mark Sabbath days in the month grid',
            value: settings.showSabbath,
            onChanged: settings.setShowSabbath,
          ),
          _toggle(
            context,
            theme,
            icon: Icons.auto_awesome,
            title: my ? 'နက္ခတ် ပြရန်' : 'Show Astrology',
            subtitle: my
                ? 'ရက်ရာဇာ နှင့် ပြဿဒါး အမှတ်အသားများ ပြရန်'
                : 'Show Yatyaza and Pyathada markers',
            value: settings.showAstrology,
            onChanged: settings.setShowAstrology,
          ),
          _toggle(
            context,
            theme,
            icon: Icons.calendar_today,
            title: my ? 'အနောက်ရက်စွဲ ပြရန်' : 'Show Western Dates',
            subtitle: my
                ? 'ဂရီဂေါရီ ရက်စွဲ နံပါတ်များ ပြရန်'
                : 'Show the Gregorian date numbers',
            value: settings.showWesternDates,
            onChanged: settings.setShowWesternDates,
          ),
          _toggle(
            context,
            theme,
            icon: Icons.nightlight_round,
            title: my ? 'မြန်မာရက်စွဲ ပြရန်' : 'Show Myanmar Dates',
            subtitle: my
                ? 'လဆန်း / လဆုတ် မြန်မာရက်စွဲ ပြရန်'
                : 'Show the Myanmar lunar dates',
            value: settings.showMyanmarDates,
            onChanged: settings.setShowMyanmarDates,
          ),
          _toggle(
            context,
            theme,
            icon: Icons.text_fields,
            title: my ? 'ဖတ်ရလွယ်ကူသော စာသား' : 'Easy Reading',
            subtitle: my
                ? 'ရက်စွဲ နံပါတ်များကို ပိုကြီးပြီး ပိုထင်ရှားအောင် ပြရန်'
                : 'Larger, higher-contrast day text',
            value: settings.easyReading,
            onChanged: settings.setEasyReading,
          ),
          _layoutPicker(context, theme, settings, my),
          _weekStartPicker(context, theme, settings, my),
        ],
      ),
    );
  }

  /// Grid layout picker: a row showing the current layout, opening
  /// a dialog that lists every layout (same list as the Home
  /// AppBar's layout menu). Tapping one saves it at once.
  Widget _layoutPicker(
    BuildContext context,
    CalendarTheme theme,
    AppSettings settings,
    bool my,
  ) {
    final current = layoutById(settings.layoutId);
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(Icons.grid_view, color: theme.accent),
        title: Text(
          my ? 'ဇယားကွက် အပြင်အဆင်' : 'Grid Layout',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          my ? current.nameMy : current.nameEn,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: theme.onSurface.withValues(alpha: 0.8),
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showLayoutDialog(context, theme, settings, my),
      ),
    );
  }

  Future<void> _showLayoutDialog(
    BuildContext context,
    CalendarTheme theme,
    AppSettings settings,
    bool my,
  ) async {
    final picked = await showGlassDialog<String>(
      context: context,
      title: Text(my ? 'ဇယားကွက် အပြင်အဆင် ရွေးပါ' : 'Choose grid layout'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: allGridLayouts.map((layout) {
            final selected = layout.id == settings.layoutId;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                my ? layout.nameMy : layout.nameEn,
                style: TextStyle(
                  fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              subtitle: Text(
                my ? layout.descriptionMy : layout.descriptionEn,
              ),
              trailing: selected
                  ? Icon(Icons.check_circle, color: theme.accent)
                  : null,
              onTap: () => Navigator.of(context).pop(layout.id),
            );
          }).toList(),
        ),
      ),
    );
    if (picked != null && picked != settings.layoutId) {
      await settings.setLayout(picked);
    }
  }

  /// Week-start picker: Sunday / Monday segmented control, wired to
  /// [AppSettings.setWeekStart] (DateTime.weekday values: 7 = Sunday,
  /// 1 = Monday). A stored 0 (the old Sunday encoding used by
  /// Settings / Studio) is shown as Sunday.
  Widget _weekStartPicker(
    BuildContext context,
    CalendarTheme theme,
    AppSettings settings,
    bool my,
  ) {
    final selected =
        settings.weekStart == DateTime.sunday || settings.weekStart == 0
        ? DateTime.sunday
        : DateTime.monday;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_view_week, color: theme.accent),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        my ? 'အပတ် အစနေ့' : 'Week Starts On',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        my
                            ? 'ဇယားရဲ့ ပထမကော်လံ ဘယ်နေ့က စမလဲ'
                            : 'Which day is the first column of the grid',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: theme.onSurface.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: [
                ButtonSegment<int>(
                  value: DateTime.sunday,
                  label: Text(my ? 'တနင်္ဂနွေ' : 'Sunday'),
                ),
                ButtonSegment<int>(
                  value: DateTime.monday,
                  label: Text(my ? 'တနင်္လာ' : 'Monday'),
                ),
              ],
              selected: <int>{selected},
              onSelectionChanged: (s) => settings.setWeekStart(s.first),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggle(
    BuildContext context,
    CalendarTheme theme, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: SwitchListTile(
        secondary: Icon(icon, color: theme.accent),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: theme.onSurface.withValues(alpha: 0.8),
          ),
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
