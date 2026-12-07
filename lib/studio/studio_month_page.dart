import 'package:flutter/material.dart';

import '../layouts/grid_layouts.dart';
import '../themes/app_themes.dart';
import '../widgets/month_grid.dart';
import 'preset_art.dart';
import 'studio_templates.dart';

/// One Studio calendar page: cover art, title, one [MonthGrid] and the
/// "Made by AIO HUB PSM" footer, on the template's background.
///
/// This is the exact page the editor previews on screen; the PDF/PNG
/// export renders this same widget offscreen (see studio_export.dart),
/// so the exported pages always match what the editor shows.
class StudioMonthPage extends StatelessWidget {
  final StudioTemplate template;
  final String title;
  final int year;
  final int month;
  final CalendarTheme previewTheme;
  final GridLayoutInfo layout;
  final bool myanmar;
  final String? headingFont;

  /// First weekday ([DateTime.weekday]); null falls back to the app
  /// setting via [MonthGrid]'s provider lookup.
  final int? weekStart;

  const StudioMonthPage({
    super.key,
    required this.template,
    required this.title,
    required this.year,
    required this.month,
    required this.previewTheme,
    required this.layout,
    required this.myanmar,
    this.headingFont,
    this.weekStart,
  });

  @override
  Widget build(BuildContext context) {
    final bg = Color(template.backgroundColor);
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(16),
            ),
            child: SizedBox(
              height: 72,
              width: double.infinity,
              child: PresetCover(
                art: template.art,
                primary: Color(template.primaryColor),
                accent: Color(template.accentColor),
                background: bg,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: headingFont,
                    color: studioAccentTextColorFor(template),
                  ),
                ),
                Text(
                  '$year  |  ${myanmar ? 'မြန်မာ ပြက္ခဒိန်' : 'Myanmar Calendar'}',
                  style: TextStyle(
                    color: studioSecondaryTextColorOn(bg),
                  ),
                ),
                const SizedBox(height: 12),
                MonthGrid(
                  year: year,
                  month: month,
                  theme: previewTheme,
                  layout: layout,
                  weekStart: weekStart,
                ),
                const SizedBox(height: 8),
                Text(
                  'Made by AIO HUB PSM',
                  style: TextStyle(
                    color: studioAccentTextColorFor(template),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
