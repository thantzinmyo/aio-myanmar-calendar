/// Calendar Studio: printable / shareable page templates and saved projects.
///
/// Templates are original designs for AIO Myanmar Calendar. Sizes are in
/// millimetres so a template can be rendered for print (A3/A4/desk) or for
/// social sharing (square, portrait, story, landscape).
library;

import 'package:flutter/material.dart';

import '../themes/app_themes.dart';

enum StudioPageSize {
  wallA3,
  wallA4,
  desk,
  socialSquare,
  socialPortrait,
  story,
  landscape,
}

/// One printable / shareable calendar template.
class StudioTemplate {
  final String id;
  final String nameMy;
  final String nameEn;
  final StudioPageSize size;
  final double widthMm;
  final double heightMm;
  final int primaryColor;
  final int accentColor;
  final int backgroundColor;
  final String layout;
  final String descriptionMy;
  final String descriptionEn;

  const StudioTemplate({
    required this.id,
    required this.nameMy,
    required this.nameEn,
    required this.size,
    required this.widthMm,
    required this.heightMm,
    required this.primaryColor,
    required this.accentColor,
    required this.backgroundColor,
    required this.layout,
    required this.descriptionMy,
    required this.descriptionEn,
  });
}

/// All built-in Studio templates.
const List<StudioTemplate> allStudioTemplates = <StudioTemplate>[
  StudioTemplate(
    id: 'gold_wall',
    nameMy: 'ရွှေရောင် နံရံ',
    nameEn: 'Gold Wall',
    size: StudioPageSize.wallA3,
    widthMm: 297,
    heightMm: 420,
    primaryColor: 0xFFD4AF37,
    accentColor: 0xFFC9A227,
    backgroundColor: 0xFF0D0D0D,
    layout: 'grid',
    descriptionMy: 'A3 နံရံကပ်ပြက္ခဒိန် — ရွှေရောင်နှင့် အနက်ရောင် အထူးပုံစံ။',
    descriptionEn: 'A3 wall calendar in AIO gold on black.',
  ),
  StudioTemplate(
    id: 'pagoda_wall',
    nameMy: 'စေတီတော် နံရံ',
    nameEn: 'Pagoda Wall',
    size: StudioPageSize.wallA3,
    widthMm: 297,
    heightMm: 420,
    primaryColor: 0xFFB8860B,
    accentColor: 0xFFFFD700,
    backgroundColor: 0xFF1A120B,
    layout: 'hero',
    descriptionMy: 'စေတီပုံကြီးဖြင့် A3 နံရံကပ်ပြက္ခဒိန်။',
    descriptionEn: 'A3 wall calendar with a large hero pagoda motif.',
  ),
  StudioTemplate(
    id: 'desk_classic',
    nameMy: 'စားပွဲတင် ဂန္ထဝင်',
    nameEn: 'Desk Classic',
    size: StudioPageSize.desk,
    widthMm: 210,
    heightMm: 148,
    primaryColor: 0xFF8B5E3C,
    accentColor: 0xFFD4AF37,
    backgroundColor: 0xFFFAF3E3,
    layout: 'grid',
    descriptionMy: 'စားပွဲတင် ပြက္ခဒိန် — ရိုးရှင်းသော ဂန္ထဝင်ပုံစံ။',
    descriptionEn: 'Classic desk calendar, warm and plain.',
  ),
  StudioTemplate(
    id: 'thingyan_social',
    nameMy: 'သင်္ကြန် လူမှု',
    nameEn: 'Thingyan Social',
    size: StudioPageSize.socialSquare,
    widthMm: 108,
    heightMm: 108,
    primaryColor: 0xFF00ACC1,
    accentColor: 0xFF4DD0E1,
    backgroundColor: 0xFFE0F7FA,
    layout: 'poster',
    descriptionMy: 'သင်္ကြန်ပို့စ် — စတုရန်းပုံ လူမှုကွန်ရက်အတွက်။',
    descriptionEn: 'Square Thingyan poster for social sharing.',
  ),
  StudioTemplate(
    id: 'thadingyut_story',
    nameMy: 'သီတင်းကျွတ် စတိုရီ',
    nameEn: 'Thadingyut Story',
    size: StudioPageSize.story,
    widthMm: 108,
    heightMm: 192,
    primaryColor: 0xFFFF8C00,
    accentColor: 0xFFFFC107,
    backgroundColor: 0xFF120A1A,
    layout: 'hero',
    descriptionMy: 'သီတင်းကျွတ် မီးပုံးပုံစံ ၉:၁၆ စတိုရီ။',
    descriptionEn: '9:16 Thadingyut lantern story in warm orange and gold.',
  ),
  StudioTemplate(
    id: 'minimal_month',
    nameMy: 'ရိုးရှင်း လ',
    nameEn: 'Minimal Month',
    size: StudioPageSize.wallA4,
    widthMm: 210,
    heightMm: 297,
    primaryColor: 0xFF37474F,
    accentColor: 0xFF90A4AE,
    backgroundColor: 0xFFFFFFFF,
    layout: 'grid',
    descriptionMy: 'A4 ရိုးရှင်းသော လပြက္ခဒိန် — အဖြူရောင်နောက်ခံ။',
    descriptionEn: 'Clean A4 month page on a white background.',
  ),
  StudioTemplate(
    id: 'lunar_poster',
    nameMy: 'လစန်း ပိုစတာ',
    nameEn: 'Lunar Poster',
    size: StudioPageSize.socialPortrait,
    widthMm: 108,
    heightMm: 135,
    primaryColor: 0xFF4A148C,
    accentColor: 0xFFD4AF37,
    backgroundColor: 0xFF0F0A1A,
    layout: 'ribbon',
    descriptionMy: 'လအဆင့်များကို ဖဲကြိုးပုံစံဖြင့် ပြသော ဒေါင်လိုက်ပိုစတာ။',
    descriptionEn: 'Portrait poster with the moon phases as a ribbon.',
  ),
  StudioTemplate(
    id: 'festival_landscape',
    nameMy: 'ပွဲတော် အလျားလိုက်',
    nameEn: 'Festival Landscape',
    size: StudioPageSize.landscape,
    widthMm: 297,
    heightMm: 210,
    primaryColor: 0xFFAD1457,
    accentColor: 0xFFF48FB1,
    backgroundColor: 0xFFFDF0F5,
    layout: 'ribbon',
    descriptionMy: 'ပွဲတော်များအတွက် အလျားလိုက် ပိုစတာ။',
    descriptionEn: 'Landscape festival poster with a ribbon of event days.',
  ),
];

/// Look up a Studio template by [id]; falls back to the Gold Wall template.
StudioTemplate studioTemplateById(String id) {
  for (final StudioTemplate template in allStudioTemplates) {
    if (template.id == id) return template;
  }
  return allStudioTemplates.first;
}

/// WCAG contrast ratio between two colours (1.0–21.0), from relative
/// luminance. Used to decide whether a text colour actually reads on a
/// template background instead of guessing from the hue.
double studioContrastRatio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// Whether [foreground] reads against [background] at [minRatio].
/// 3.0 is WCAG AA for large/bold text — the Studio title, footer and tile
/// names are bold, the grid day numbers semibold.
bool studioContrasts(
  Color foreground,
  Color background, [
  double minRatio = 3.0,
]) => studioContrastRatio(foreground, background) >= minRatio;

/// Whether a template background is light. Same 0.5 luminance rule the
/// template tile size text already uses.
bool studioBackgroundIsLight(Color background) =>
    background.computeLuminance() > 0.5;

/// Primary text colour on [background]: near-black on light backgrounds,
/// white on dark ones.
Color studioTextColorOn(Color background) =>
    studioBackgroundIsLight(background) ? Colors.black87 : Colors.white;

/// Secondary text colour on [background] (subtitle, tile size line).
/// White70 on a light template is ~1.0:1 — invisible — so light
/// backgrounds get black54 instead.
Color studioSecondaryTextColorOn(Color background) =>
    studioBackgroundIsLight(background) ? Colors.black54 : Colors.white70;

/// Accent text colour for a template: the template accent when it
/// contrasts with the template background, otherwise the plain readable
/// text colour from [studioTextColorOn]. Keeps gold-on-black where it
/// works; fixes the light templates where the accent was nearly invisible
/// (thingyan 1.65:1, festival 2.01:1, desk 1.90:1, minimal 2.59:1).
Color studioAccentTextColorFor(StudioTemplate template) {
  final Color bg = Color(template.backgroundColor);
  final Color accent = Color(template.accentColor);
  if (studioContrasts(accent, bg)) return accent;
  return studioTextColorOn(bg);
}

/// A copy of [base] whose text colours read against [template]'s
/// background, for the Studio preview [MonthGrid].
///
/// The grid normally uses the app theme's colours, so a dark app theme on
/// a light template (light day numbers on cream) or a light app theme on
/// a dark template (dark day numbers on black) made the grid unreadable.
/// Every role colour is kept from the app theme when it contrasts with the
/// template background, and replaced with a luminance-chosen fallback
/// when it does not. Glass is off in the preview: the glass cell borders
/// (white 0.35) and translucent surfaces assume the app background, not
/// the template's.
CalendarTheme studioPreviewTheme(StudioTemplate template, CalendarTheme base) {
  final Color bg = Color(template.backgroundColor);
  final Color onSurface = studioTextColorOn(bg);
  final Color accent = studioAccentTextColorFor(template);
  Color readable(Color candidate, Color fallback) =>
      studioContrasts(candidate, bg) ? candidate : fallback;
  return CalendarTheme(
    id: '${base.id}_studio_preview',
    nameMy: base.nameMy,
    nameEn: base.nameEn,
    primary: base.primary,
    accent: accent,
    background: bg,
    surface: bg,
    onSurface: onSurface,
    sabbathColor: readable(base.sabbathColor, onSurface),
    holidayColor: readable(base.holidayColor, onSurface),
    yatyazaColor: readable(base.yatyazaColor, onSurface),
    pyathadaColor: readable(base.pyathadaColor, onSurface),
    todayColor: readable(base.todayColor, accent),
    isDark: !studioBackgroundIsLight(bg),
    motif: base.motif,
    isGlass: false,
  );
}

/// A saved Calendar Studio project: one month rendered from one template.
class StudioPage {
  String id;
  String templateId;
  String title;
  int month;
  int year;
  String themeId;
  List<String> notes;
  DateTime createdAt;
  DateTime updatedAt;

  StudioPage({
    required this.id,
    required this.templateId,
    required this.title,
    required this.month,
    required this.year,
    required this.themeId,
    List<String>? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : notes = notes ?? <String>[],
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// The template this page was built from, or the Gold Wall fallback.
  StudioTemplate get template => studioTemplateById(templateId);

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'templateId': templateId,
      'title': title,
      'month': month,
      'year': year,
      'themeId': themeId,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory StudioPage.fromJson(Map<String, dynamic> json) {
    return StudioPage(
      id: json['id'] as String? ?? '',
      templateId: json['templateId'] as String? ?? 'gold_wall',
      title: json['title'] as String? ?? '',
      month: (json['month'] as num?)?.toInt() ?? 1,
      year: (json['year'] as num?)?.toInt() ?? DateTime.now().year,
      themeId: json['themeId'] as String? ?? 'aio_gold',
      notes:
          (json['notes'] as List<dynamic>?)
              ?.map((dynamic e) => e.toString())
              .toList() ??
          <String>[],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
