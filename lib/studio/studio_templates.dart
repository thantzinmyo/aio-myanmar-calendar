/// Calendar Studio: printable / shareable page templates and saved projects.
///
/// Templates are original designs for AIO Myanmar Calendar. Sizes are in
/// millimetres so a template can be rendered for print (A3/A4/desk) or for
/// social sharing (square, portrait, story, landscape).
library;

import 'package:flutter/material.dart';

import '../themes/app_themes.dart';
import 'preset_art.dart';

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
  final PresetArtKind art;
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
    required this.art,
    required this.descriptionMy,
    required this.descriptionEn,
  });

  /// Turn a preset-gallery entry into a full template so the Studio
  /// preview / PDF / PNG export works unchanged. The id is prefixed
  /// with `preset_` so a preset never collides with a built-in template.
  factory StudioTemplate.fromPreset(StudioPreset preset) {
    final StudioPageSize size;
    switch (preset.size) {
      case StudioPresetSize.wall:
        size = StudioPageSize.wallA3;
      case StudioPresetSize.desk:
        size = StudioPageSize.desk;
      case StudioPresetSize.social:
        size = StudioPageSize.socialSquare;
      case StudioPresetSize.story:
        size = StudioPageSize.story;
      case StudioPresetSize.annual:
        size = StudioPageSize.landscape;
    }
    return StudioTemplate(
      id: 'preset_${preset.id}',
      nameMy: preset.nameMy,
      nameEn: preset.nameEn,
      size: size,
      widthMm: preset.widthMm,
      heightMm: preset.heightMm,
      primaryColor: preset.primaryColor,
      accentColor: preset.accentColor,
      backgroundColor: preset.backgroundColor,
      layout: preset.layout,
      art: preset.art,
      descriptionMy:
          '${preset.sizeLabelMy} — ${preset.moodLabelMy} ပုံစံ preset။',
      descriptionEn:
          '${preset.sizeLabelMy} preset in the ${preset.mood.name} mood.',
    );
  }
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
    art: PresetArtKind.sunburst,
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
    art: PresetArtKind.pagoda,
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
    art: PresetArtKind.lacquer,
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
    art: PresetArtKind.lacquer,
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
    art: PresetArtKind.lantern,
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
    art: PresetArtKind.clouds,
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
    art: PresetArtKind.moonPhases,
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
    art: PresetArtKind.patternBand,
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

/// Preset gallery sizes: wall (A3), desk, social (square), story (9:16)
/// and annual (year overview, landscape).
enum StudioPresetSize { wall, desk, social, story, annual }

/// Preset gallery moods. Every mood is an original AIO colour story —
/// nothing copied from any other calendar app's preset gallery.
enum StudioPresetMood { calm, warm, night, bold, heritage }

/// One preset-gallery entry: a size × mood combination with its own
/// original colours and layout. Selecting a preset turns it into a
/// [StudioTemplate] (see [StudioTemplate.fromPreset]) so the existing
/// preview / PDF / PNG export works unchanged — presets are a quick
/// starting point, the custom design (title, month, template tweaks)
/// stays fully editable.
class StudioPreset {
  final String id;
  final String nameMy;
  final String nameEn;
  final StudioPresetSize size;
  final StudioPresetMood mood;
  final double widthMm;
  final double heightMm;
  final int primaryColor;
  final int accentColor;
  final int backgroundColor;
  final String layout;
  final PresetArtKind art;

  const StudioPreset({
    required this.id,
    required this.nameMy,
    required this.nameEn,
    required this.size,
    required this.mood,
    required this.widthMm,
    required this.heightMm,
    required this.primaryColor,
    required this.accentColor,
    required this.backgroundColor,
    required this.layout,
    required this.art,
  });

  /// Size label in Burmese, e.g. "နံရံ (A3)".
  String get sizeLabelMy {
    switch (size) {
      case StudioPresetSize.wall:
        return 'နံရံ (A3)';
      case StudioPresetSize.desk:
        return 'စားပွဲတင်';
      case StudioPresetSize.social:
        return 'ဆိုရှယ်';
      case StudioPresetSize.story:
        return 'စတိုရီ (9:16)';
      case StudioPresetSize.annual:
        return 'နှစ်ချုပ်';
    }
  }

  /// Mood label in Burmese.
  String get moodLabelMy {
    switch (mood) {
      case StudioPresetMood.calm:
        return 'အေးဆေး';
      case StudioPresetMood.warm:
        return 'နွေးထွေး';
      case StudioPresetMood.night:
        return 'ည';
      case StudioPresetMood.bold:
        return 'ရဲရင့်';
      case StudioPresetMood.heritage:
        return 'အမွေ';
    }
  }

  /// Pages in the printed calendar: one per month, except the
  /// single-page social post and the one-page annual overview.
  int get pages {
    switch (size) {
      case StudioPresetSize.social:
      case StudioPresetSize.annual:
        return 1;
      case StudioPresetSize.wall:
      case StudioPresetSize.desk:
      case StudioPresetSize.story:
        return 12;
    }
  }

  /// "နံရံ | A3 ဒေါင်လိုက် | 12 မျက်နှာ" for the detail sheet.
  String get sizeDisplayMy {
    final orientation = heightMm > widthMm ? 'ဒေါင်လိုက်' : 'အလျားလိုက်';
    final sizeName = switch (size) {
      StudioPresetSize.wall => 'နံရံ',
      StudioPresetSize.desk => 'စားပွဲတင်',
      StudioPresetSize.social => 'ဆိုရှယ်',
      StudioPresetSize.story => 'စတိုရီ',
      StudioPresetSize.annual => 'နှစ်ချုပ်',
    };
    final paper = widthMm == 297 && heightMm == 420
        ? 'A3'
        : widthMm == 210 && heightMm == 297
            ? 'A4'
            : '${widthMm.toInt()}×${heightMm.toInt()} mm';
    return '$sizeName | $paper $orientation | $pages မျက်နှာ';
  }

  /// "Wall | A3 portrait | 12 pages" for the detail sheet.
  String get sizeDisplayEn {
    final orientation = heightMm > widthMm ? 'portrait' : 'landscape';
    final sizeName = switch (size) {
      StudioPresetSize.wall => 'Wall',
      StudioPresetSize.desk => 'Desk',
      StudioPresetSize.social => 'Social',
      StudioPresetSize.story => 'Story',
      StudioPresetSize.annual => 'Annual',
    };
    final paper = widthMm == 297 && heightMm == 420
        ? 'A3'
        : widthMm == 210 && heightMm == 297
            ? 'A4'
            : '${widthMm.toInt()}×${heightMm.toInt()} mm';
    return '$sizeName | $paper $orientation | $pages pages';
  }
}

/// All 23 preset-gallery entries: Wall 5, Desk 5, Social 5, Story 4,
/// Annual 4. Colours and names are original AIO designs.
const List<StudioPreset> allStudioPresets = <StudioPreset>[
  // ---------------------------------------------------------- Wall (A3)
  StudioPreset(
    id: 'wall_calm',
    nameMy: 'တိမ်ဖြူ နံရံ',
    nameEn: 'Calm Cloud Wall',
    size: StudioPresetSize.wall,
    mood: StudioPresetMood.calm,
    widthMm: 297,
    heightMm: 420,
    primaryColor: 0xFF5D6D7E,
    accentColor: 0xFFAEB6BF,
    backgroundColor: 0xFFF8F9F9,
    layout: 'grid',
    art: PresetArtKind.clouds,
  ),
  StudioPreset(
    id: 'wall_warm',
    nameMy: 'မီးအိမ် နံရံ',
    nameEn: 'Warm Lantern Wall',
    size: StudioPresetSize.wall,
    mood: StudioPresetMood.warm,
    widthMm: 297,
    heightMm: 420,
    primaryColor: 0xFF7B2D26,
    accentColor: 0xFFD4AF37,
    backgroundColor: 0xFFFDF0E6,
    layout: 'hero',
    art: PresetArtKind.lantern,
  ),
  StudioPreset(
    id: 'wall_night',
    nameMy: 'ညအိပ် နံရံ',
    nameEn: 'Night Sky Wall',
    size: StudioPresetSize.wall,
    mood: StudioPresetMood.night,
    widthMm: 297,
    heightMm: 420,
    primaryColor: 0xFF1B2A4A,
    accentColor: 0xFF7FB3D5,
    backgroundColor: 0xFF0D1526,
    layout: 'grid',
    art: PresetArtKind.stars,
  ),
  StudioPreset(
    id: 'wall_bold',
    nameMy: 'ရဲရင့် နံရံ',
    nameEn: 'Bold Red Wall',
    size: StudioPresetSize.wall,
    mood: StudioPresetMood.bold,
    widthMm: 297,
    heightMm: 420,
    primaryColor: 0xFF9B111E,
    accentColor: 0xFFFFD54F,
    backgroundColor: 0xFFFFFFFF,
    layout: 'grid',
    art: PresetArtKind.sunburst,
  ),
  StudioPreset(
    id: 'wall_heritage',
    nameMy: 'စေတီတော် နံရံ',
    nameEn: 'Heritage Pagoda Wall',
    size: StudioPresetSize.wall,
    mood: StudioPresetMood.heritage,
    widthMm: 297,
    heightMm: 420,
    primaryColor: 0xFF6D4C41,
    accentColor: 0xFFFFD700,
    backgroundColor: 0xFFF5EFE0,
    layout: 'hero',
    art: PresetArtKind.pagoda,
  ),
  // ---------------------------------------------------------- Desk
  StudioPreset(
    id: 'desk_calm',
    nameMy: 'အေးဆေး စားပွဲတင်',
    nameEn: 'Calm Desk',
    size: StudioPresetSize.desk,
    mood: StudioPresetMood.calm,
    widthMm: 210,
    heightMm: 148,
    primaryColor: 0xFF4A6572,
    accentColor: 0xFF90A4AE,
    backgroundColor: 0xFFECEFF1,
    layout: 'grid',
    art: PresetArtKind.jadeHills,
  ),
  StudioPreset(
    id: 'desk_warm',
    nameMy: 'နွေးထွေး စားပွဲတင်',
    nameEn: 'Warm Desk',
    size: StudioPresetSize.desk,
    mood: StudioPresetMood.warm,
    widthMm: 210,
    heightMm: 148,
    primaryColor: 0xFF8B5E3C,
    accentColor: 0xFFD4AF37,
    backgroundColor: 0xFFFAF3E3,
    layout: 'grid',
    art: PresetArtKind.lacquer,
  ),
  StudioPreset(
    id: 'desk_night',
    nameMy: 'ည စားပွဲတင်',
    nameEn: 'Night Desk',
    size: StudioPresetSize.desk,
    mood: StudioPresetMood.night,
    widthMm: 210,
    heightMm: 148,
    primaryColor: 0xFF263238,
    accentColor: 0xFF80CBC4,
    backgroundColor: 0xFF121E24,
    layout: 'grid',
    art: PresetArtKind.moonPhases,
  ),
  StudioPreset(
    id: 'desk_bold',
    nameMy: 'ရဲရင့် စားပွဲတင်',
    nameEn: 'Bold Desk',
    size: StudioPresetSize.desk,
    mood: StudioPresetMood.bold,
    widthMm: 210,
    heightMm: 148,
    primaryColor: 0xFFB71C1C,
    accentColor: 0xFFFF8A65,
    backgroundColor: 0xFFFFF3E0,
    layout: 'grid',
    art: PresetArtKind.patternBand,
  ),
  StudioPreset(
    id: 'desk_heritage',
    nameMy: 'အမွေ စားပွဲတင်',
    nameEn: 'Heritage Desk',
    size: StudioPresetSize.desk,
    mood: StudioPresetMood.heritage,
    widthMm: 210,
    heightMm: 148,
    primaryColor: 0xFF5D4037,
    accentColor: 0xFFC9A227,
    backgroundColor: 0xFFEFEBE9,
    layout: 'grid',
    art: PresetArtKind.templeRoof,
  ),
  // ---------------------------------------------------------- Social
  StudioPreset(
    id: 'social_calm',
    nameMy: 'အေးဆေး ဆိုရှယ်',
    nameEn: 'Calm Social',
    size: StudioPresetSize.social,
    mood: StudioPresetMood.calm,
    widthMm: 108,
    heightMm: 108,
    primaryColor: 0xFF607D8B,
    accentColor: 0xFFB0BEC5,
    backgroundColor: 0xFFFAFAFA,
    layout: 'poster',
    art: PresetArtKind.lotus,
  ),
  StudioPreset(
    id: 'social_warm',
    nameMy: 'နွေးထွေး ဆိုရှယ်',
    nameEn: 'Warm Social',
    size: StudioPresetSize.social,
    mood: StudioPresetMood.warm,
    widthMm: 108,
    heightMm: 108,
    primaryColor: 0xFFE65100,
    accentColor: 0xFFFFB74D,
    backgroundColor: 0xFFFFF3E0,
    layout: 'poster',
    art: PresetArtKind.sunburst,
  ),
  StudioPreset(
    id: 'social_night',
    nameMy: 'ည ဆိုရှယ်',
    nameEn: 'Night Social',
    size: StudioPresetSize.social,
    mood: StudioPresetMood.night,
    widthMm: 108,
    heightMm: 108,
    primaryColor: 0xFF311B92,
    accentColor: 0xFFB39DDB,
    backgroundColor: 0xFF120A2E,
    layout: 'poster',
    art: PresetArtKind.stars,
  ),
  StudioPreset(
    id: 'social_bold',
    nameMy: 'ရဲရင့် ဆိုရှယ်',
    nameEn: 'Bold Social',
    size: StudioPresetSize.social,
    mood: StudioPresetMood.bold,
    widthMm: 108,
    heightMm: 108,
    primaryColor: 0xFFC2185B,
    accentColor: 0xFFF48FB1,
    backgroundColor: 0xFFFCE4EC,
    layout: 'poster',
    art: PresetArtKind.leaf,
  ),
  StudioPreset(
    id: 'social_heritage',
    nameMy: 'အမွေ ဆိုရှယ်',
    nameEn: 'Heritage Social',
    size: StudioPresetSize.social,
    mood: StudioPresetMood.heritage,
    widthMm: 108,
    heightMm: 108,
    primaryColor: 0xFF795548,
    accentColor: 0xFFD7CCC8,
    backgroundColor: 0xFFEFEBE9,
    layout: 'poster',
    art: PresetArtKind.pagoda,
  ),
  // ---------------------------------------------------------- Story
  StudioPreset(
    id: 'story_calm',
    nameMy: 'အေးဆေး စတိုရီ',
    nameEn: 'Calm Story',
    size: StudioPresetSize.story,
    mood: StudioPresetMood.calm,
    widthMm: 108,
    heightMm: 192,
    primaryColor: 0xFF00695C,
    accentColor: 0xFF80CBC4,
    backgroundColor: 0xFFE0F2F1,
    layout: 'hero',
    art: PresetArtKind.jadeHills,
  ),
  StudioPreset(
    id: 'story_warm',
    nameMy: 'နွေးထွေး စတိုရီ',
    nameEn: 'Warm Story',
    size: StudioPresetSize.story,
    mood: StudioPresetMood.warm,
    widthMm: 108,
    heightMm: 192,
    primaryColor: 0xFFBF360C,
    accentColor: 0xFFFFAB91,
    backgroundColor: 0xFFFBE9E7,
    layout: 'hero',
    art: PresetArtKind.lantern,
  ),
  StudioPreset(
    id: 'story_night',
    nameMy: 'ည စတိုရီ',
    nameEn: 'Night Story',
    size: StudioPresetSize.story,
    mood: StudioPresetMood.night,
    widthMm: 108,
    heightMm: 192,
    primaryColor: 0xFF0D47A1,
    accentColor: 0xFF90CAF9,
    backgroundColor: 0xFF0A1F33,
    layout: 'hero',
    art: PresetArtKind.moonPhases,
  ),
  StudioPreset(
    id: 'story_bold',
    nameMy: 'ရဲရင့် စတိုရီ',
    nameEn: 'Bold Story',
    size: StudioPresetSize.story,
    mood: StudioPresetMood.bold,
    widthMm: 108,
    heightMm: 192,
    primaryColor: 0xFF880E4F,
    accentColor: 0xFFFF80AB,
    backgroundColor: 0xFFFCE4EC,
    layout: 'hero',
    art: PresetArtKind.lotus,
  ),
  // ---------------------------------------------------------- Annual
  StudioPreset(
    id: 'annual_calm',
    nameMy: 'အေးဆေး နှစ်ချုပ်',
    nameEn: 'Calm Annual',
    size: StudioPresetSize.annual,
    mood: StudioPresetMood.calm,
    widthMm: 297,
    heightMm: 210,
    primaryColor: 0xFF37474F,
    accentColor: 0xFF90A4AE,
    backgroundColor: 0xFFECEFF1,
    layout: 'annual',
    art: PresetArtKind.clouds,
  ),
  StudioPreset(
    id: 'annual_warm',
    nameMy: 'နွေးထွေး နှစ်ချုပ်',
    nameEn: 'Warm Annual',
    size: StudioPresetSize.annual,
    mood: StudioPresetMood.warm,
    widthMm: 297,
    heightMm: 210,
    primaryColor: 0xFF6D4C41,
    accentColor: 0xFFD4AF37,
    backgroundColor: 0xFFFFF8E1,
    layout: 'annual',
    art: PresetArtKind.templeRoof,
  ),
  StudioPreset(
    id: 'annual_night',
    nameMy: 'ည နှစ်ချုပ်',
    nameEn: 'Night Annual',
    size: StudioPresetSize.annual,
    mood: StudioPresetMood.night,
    widthMm: 297,
    heightMm: 210,
    primaryColor: 0xFF1A237E,
    accentColor: 0xFF9FA8DA,
    backgroundColor: 0xFF0D1130,
    layout: 'annual',
    art: PresetArtKind.stars,
  ),
  StudioPreset(
    id: 'annual_heritage',
    nameMy: 'အမွေ နှစ်ချုပ်',
    nameEn: 'Heritage Annual',
    size: StudioPresetSize.annual,
    mood: StudioPresetMood.heritage,
    widthMm: 297,
    heightMm: 210,
    primaryColor: 0xFF4E342E,
    accentColor: 0xFFFFD700,
    backgroundColor: 0xFFEFEBE9,
    layout: 'annual',
    art: PresetArtKind.pagoda,
  ),
];

/// Presets filtered by [size] and [mood] (null = all).
List<StudioPreset> studioPresetsFiltered({
  StudioPresetSize? size,
  StudioPresetMood? mood,
}) {
  return allStudioPresets
      .where(
        (p) =>
            (size == null || p.size == size) &&
            (mood == null || p.mood == mood),
      )
      .toList();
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
