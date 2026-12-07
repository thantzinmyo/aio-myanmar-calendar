import 'package:flutter/material.dart';

import '../themes/app_themes.dart';

/// A colourful rounded-square icon tile (the reference app's style):
/// a solid section colour with a clear glyph in the readable text
/// colour for that fill. The colour always comes from the active
/// theme's roles (primary / accent / today / sabbath / holiday /
/// yatyaza / pyathada), so tiles follow the theme — gold in AIO Gold,
/// green in Jade, red in Red — instead of one fixed accent.
///
/// One accent per section: Calendar = primary, Holidays = holiday,
/// Events = accent, Studio = yatyaza, Converter = pyathada,
/// Settings = sabbath. Views hub and Settings rows reuse the same
/// mapping so the same section always wears the same colour.
class SectionIcon extends StatelessWidget {
  final Color color;
  final IconData icon;
  final double size;
  final double iconSize;
  final double radius;

  const SectionIcon({
    super.key,
    required this.color,
    required this.icon,
    this.size = 44,
    this.iconSize = 24,
    this.radius = 13,
  });

  /// Section colour for one of the six bottom-nav sections, from the
  /// active theme. [section] is the nav index: 0 Calendar, 1 Holidays,
  /// 2 Events, 3 Studio, 4 Converter, 5 Settings.
  static Color sectionColor(CalendarTheme theme, int section) {
    switch (section) {
      case 0:
        return theme.primary;
      case 1:
        return theme.holidayColor;
      case 2:
        return theme.accent;
      case 3:
        return theme.yatyazaColor;
      case 4:
        return theme.pyathadaColor;
      case 5:
        return theme.sabbathColor;
      default:
        return theme.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: textOn(color), size: iconSize),
    );
  }
}

/// A small rounded-square number badge (day numbers in Week / Agenda /
/// Day lists): the same tile shape as [SectionIcon], with a bold day
/// number instead of a glyph.
class SectionNumber extends StatelessWidget {
  final Color color;
  final String text;
  final double size;
  final double fontSize;

  const SectionNumber({
    super.key,
    required this.color,
    required this.text,
    this.size = 36,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: fontSize,
          color: textOn(color),
        ),
      ),
    );
  }
}
