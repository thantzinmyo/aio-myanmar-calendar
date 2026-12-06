import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
    final theme = themeById(settings.themeId);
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
        ],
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
