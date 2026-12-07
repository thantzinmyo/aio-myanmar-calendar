import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import 'custom_colours_screen.dart';

/// Dedicated Theme screen (Settings → Theme).
///
/// Live preview at the top — hero strip, a sample month-grid row and a
/// sample button — re-rendered in the tapped theme immediately (the
/// screen watches [AppSettings], so [setPalette] rebuilds it), then the
/// theme-mode control and the 5 palettes as selectable cards. Each card
/// shows its palette in the currently active light/dark variant.
///
/// Contrast rules used here (see test/contrast_test.dart):
/// * text on a theme's own surface uses that theme's [CalendarTheme.onSurface];
/// * accent-coloured text uses [CalendarTheme.accentText], never the raw accent;
/// * text on a solid accent/primary/today fill uses [textOn] (dark on
///   light fills, white on dark fills).
class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    final theme = settings.currentTheme;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'Theme' : 'Theme'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _section(my ? 'အစမ်းကြည့်ရန်' : 'Live preview', [
            _LivePreview(theme: theme, my: my),
          ]),
          _section(my ? 'App ပုံစံ' : 'App style', [
            Text(
              my
                  ? 'အလိုအလျောက် — Android မှာ Material၊ iPhone/iPad/Mac/Web မှာ Clear ပုံစံ။ အရောင်နဲ့ အကြောင်းအရာ အတူတူပဲ — ဘားနဲ့ စာရင်းပုံစံပဲ ပြောင်းပါတယ်။'
                  : 'Automatic is Material on Android and Clear on iPhone, iPad, Mac and web. Colours and content stay the same — only bars, lists and controls change.',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: theme.onSurface.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: <ButtonSegment<String>>[
                ButtonSegment(
                  value: 'automatic',
                  label: Text(my ? 'အလိုအလျောက်' : 'Automatic'),
                  icon: const Icon(Icons.auto_awesome),
                ),
                ButtonSegment(
                  value: 'clear',
                  label: const Text('Clear'),
                  icon: const Icon(Icons.blur_on),
                ),
                ButtonSegment(
                  value: 'material',
                  label: const Text('Material'),
                  icon: const Icon(Icons.layers),
                ),
              ],
              selected: <String>{settings.appStyle},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  settings.setAppStyle(selection.first),
            ),
          ]),
          _section(my ? 'Theme ပုံစံ' : 'Theme mode', [
            Text(
              my
                  ? 'အလင်း / အမှောင် / ဖုန်းဆက်တင်အတိုင်း'
                  : 'Light, dark, or follow your phone',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: theme.onSurface.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 8),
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
          ]),
          _section(my ? 'Theme ရွေးချယ်ရန်' : 'Choose a theme', [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: paletteIds.map((palette) {
                // The card shows the palette in the variant the
                // current mode resolves to (light / dark / system).
                final variant = themeById(
                  resolveThemeId(
                    palette,
                    mode: settings.themeMode,
                    platformDark:
                        MediaQuery.platformBrightnessOf(context) ==
                        Brightness.dark,
                  ),
                );
                final selected = paletteOf(settings.themeId) == palette;
                return _ThemeCard(
                  theme: variant,
                  selected: selected,
                  my: my,
                  onTap: () => settings.setPalette(palette),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            _CustomColoursRow(my: my),
          ]),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => GlassCard(
    margin: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
        ...children,
      ],
    ),
  );
}

/// "Custom colours..." row under the five presets: opens the advanced
/// editor. Shows the picked accent dot + checkmark when the custom
/// palette is active. There is no App Icon row — the app ships one
/// launcher icon and no real icon variants exist (no activity-alias).
class _CustomColoursRow extends StatelessWidget {
  final bool my;

  const _CustomColoursRow({required this.my});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final selected = paletteOf(settings.themeId) == customPaletteId;
    final accent = settings.customAccent;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const CustomColoursScreen(),
        ),
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? theme.accent
                : theme.onSurface.withValues(alpha: 0.25),
            width: selected ? 2.5 : 1,
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accent != null
                    ? Color(accent)
                    : theme.onSurface.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.palette,
                color: accent != null
                    ? textOn(Color(accent))
                    : theme.onSurface,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    my ? 'Custom colours...' : 'Custom colours...',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    my
                        ? 'ကိုယ့်အရောင်ရွေးပြီး အလင်း / အမှောင် ပုံစံပါ ပြောင်းမည်'
                        : 'Pick your own accent — the light and dark schemes follow it',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.accentText,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              CircleAvatar(
                radius: 11,
                backgroundColor: theme.accent,
                child: Icon(
                  Icons.check,
                  size: 14,
                  color: textOn(theme.accent),
                ),
              )
            else
              Icon(
                Icons.chevron_right,
                color: theme.onSurface.withValues(alpha: 0.5),
              ),
          ],
        ),
      ),
    );
  }
}

/// One theme as a selectable card, rendered in ITS OWN palette so the
/// user sees each theme before tapping it.
class _ThemeCard extends StatelessWidget {
  final CalendarTheme theme;
  final bool selected;
  final bool my;
  final VoidCallback onTap;

  const _ThemeCard({
    required this.theme,
    required this.selected,
    required this.my,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? t.accent : t.onSurface.withValues(alpha: 0.25),
            width: selected ? 2.5 : 1,
          ),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Colour preview swatch: primary / accent / today dots.
                _dot(t.primary),
                const SizedBox(width: 5),
                _dot(t.accent),
                const SizedBox(width: 5),
                _dot(t.todayColor),
                const Spacer(),
                if (selected)
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: t.accent,
                    child: Icon(
                      Icons.check,
                      size: 14,
                      color: textOn(t.accent),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              my ? t.nameMy : t.nameEn,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: t.onSurface,
              ),
            ),
            Text(
              my ? t.nameEn : t.nameMy,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: t.accentText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color color) => Container(
    width: 16,
    height: 16,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Live preview in the CURRENT theme: hero strip + sample month-grid
/// row + sample button, mirroring the Home screen's shapes.
class _LivePreview extends StatelessWidget {
  final CalendarTheme theme;
  final bool my;

  const _LivePreview({required this.theme, required this.my});

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final now = LiveClock.now();
    final monday = now.subtract(Duration(days: (now.weekday - 1) % 7));
    const weekdays = ['လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ', 'နွေ'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hero strip: solid primary fill, textOn(primary) text — the
        // pattern the Home hero must use too (dark text on a dark
        // primary is unreadable on 7 themes; see contrast_test.dart).
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: t.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                my ? 'ဒီနေ့' : 'Today',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: textOn(t.primary),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${now.day} / ${now.month} / ${now.year}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textOn(t.primary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Sample month-grid row: weekday headers in accentText, today
        // highlighted with a solid today fill + textOn(today) number.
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
                    weekdays[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: t.accentText,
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
                          : Border.all(
                              color: t.accent.withValues(alpha: 0.4),
                            ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isToday
                            ? textOn(t.todayColor)
                            : t.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        // Sample button: solid accent fill, textOn(accent) label.
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: t.accent,
              foregroundColor: textOn(t.accent),
            ),
            onPressed: () {},
            child: Text(
              my ? 'ယနေ့ကြည့်ရန်' : 'View today',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
