/// A saved Calendar Studio project: one preset plus everything the
/// "Set up" wizard chose for it (calendar span, language, days shown,
/// theme, fonts, page size, bleed, safe margin, output format).
///
/// A project is the unit the Studio home screen lists; opening it
/// loads the editor prefilled from these choices. Projects are plain
/// JSON so they can be saved locally and imported from a file.
library;

import 'studio_templates.dart';

/// Canonical week-start encoding is [DateTime.weekday] (1 = Monday,
/// 7 = Sunday). A stored 0 (the old Sunday encoding) normalises to
/// Sunday; any other out-of-range value falls back to Monday.
int _normalizeWeekStart(int v) {
  if (v == 0 || v == DateTime.sunday) return DateTime.sunday;
  if (v >= DateTime.monday && v <= DateTime.saturday) return v;
  return DateTime.monday;
}

/// One month or the whole year (twelve months from the start month).
enum StudioProjectSpan { oneMonth, twelveMonths }

/// Language printed on the calendar pages (single-select in the wizard).
enum StudioCalendarLanguage {
  myanmar,
  english,
  myanmarEnglish,
  zawgyi,
  mon,
  shan,
  karen,
}

/// Page shapes the wizard offers (step 3, Format).
enum StudioWizardPageSize {
  a4Portrait,
  a4Landscape,
  a3Portrait,
  square,
  story,
}

/// Output formats the wizard offers (step 3, Format).
enum StudioOutputFormat {
  pageSizePrint,
  pageSizeImage,
  a4Print,
  a3Print,
  highQuality,
}

/// Burmese label for a wizard page size, e.g. "A4 ဒေါင်လိုက်".
String wizardPageSizeLabelMy(StudioWizardPageSize size) {
  switch (size) {
    case StudioWizardPageSize.a4Portrait:
      return 'A4 ဒေါင်လိုက်';
    case StudioWizardPageSize.a4Landscape:
      return 'A4 အလျားလိုက်';
    case StudioWizardPageSize.a3Portrait:
      return 'A3 ဒေါင်လိုက်';
    case StudioWizardPageSize.square:
      return 'စတုရန်း';
    case StudioWizardPageSize.story:
      return 'စတိုရီ 9:16';
  }
}

/// English label for a wizard page size.
String wizardPageSizeLabelEn(StudioWizardPageSize size) {
  switch (size) {
    case StudioWizardPageSize.a4Portrait:
      return 'A4 portrait';
    case StudioWizardPageSize.a4Landscape:
      return 'A4 landscape';
    case StudioWizardPageSize.a3Portrait:
      return 'A3 portrait';
    case StudioWizardPageSize.square:
      return 'Square';
    case StudioWizardPageSize.story:
      return 'Story 9:16';
  }
}

/// Page-size description in Burmese, e.g. "နံရံ / စားပွဲတင် | 21 × 29.7 cm".
String wizardPageSizeDescMy(StudioWizardPageSize size) {
  switch (size) {
    case StudioWizardPageSize.a4Portrait:
      return 'နံရံ / စားပွဲတင် | 21 × 29.7 cm';
    case StudioWizardPageSize.a4Landscape:
      return 'နံရံ အကျယ် | 29.7 × 21 cm';
    case StudioWizardPageSize.a3Portrait:
      return 'နံရံ အကြီး | 29.7 × 42 cm';
    case StudioWizardPageSize.square:
      return 'ဆိုရှယ် ပို့စ်';
    case StudioWizardPageSize.story:
      return 'ဖုန်း မျက်နှာပြင်';
  }
}

/// Page size in millimetres (width, height).
({double widthMm, double heightMm}) wizardPageSizeMm(
  StudioWizardPageSize size,
) {
  switch (size) {
    case StudioWizardPageSize.a4Portrait:
      return (widthMm: 210, heightMm: 297);
    case StudioWizardPageSize.a4Landscape:
      return (widthMm: 297, heightMm: 210);
    case StudioWizardPageSize.a3Portrait:
      return (widthMm: 297, heightMm: 420);
    case StudioWizardPageSize.square:
      return (widthMm: 108, heightMm: 108);
    case StudioWizardPageSize.story:
      return (widthMm: 108, heightMm: 192);
  }
}

/// Burmese label for an output format.
String wizardOutputLabelMy(StudioOutputFormat output) {
  switch (output) {
    case StudioOutputFormat.pageSizePrint:
      return 'စာမျက်နှာ အရွယ်အစား ပုံနှိပ်';
    case StudioOutputFormat.pageSizeImage:
      return 'စာမျက်နှာ အရွယ်အစား ရုပ်ပုံ';
    case StudioOutputFormat.a4Print:
      return 'A4 ပုံနှိပ်';
    case StudioOutputFormat.a3Print:
      return 'A3 ပုံနှိပ်';
    case StudioOutputFormat.highQuality:
      return 'အရည်အသွေးမြင့်';
  }
}

/// Output description in Burmese.
String wizardOutputDescMy(StudioOutputFormat output) {
  switch (output) {
    case StudioOutputFormat.pageSizePrint:
      return 'PDF | 300 dpi | စာမျက်နှာ တစ်ခုချင်းစီ သူ့အရွယ်အစား';
    case StudioOutputFormat.pageSizeImage:
      return 'PNG | 300 dpi | စာမျက်နှာ တစ်ခုချင်းစီ သူ့အရွယ်အစား';
    case StudioOutputFormat.a4Print:
      return 'PDF | 300 dpi | 2480 × 3508 px';
    case StudioOutputFormat.a3Print:
      return 'PDF | 300 dpi | 3508 × 4961 px';
    case StudioOutputFormat.highQuality:
      return 'PNG | 300 dpi | 2480 × 3508 px';
  }
}

/// Burmese label for a calendar language chip.
String calendarLanguageLabelMy(StudioCalendarLanguage language) {
  switch (language) {
    case StudioCalendarLanguage.myanmar:
      return 'မြန်မာ';
    case StudioCalendarLanguage.english:
      return 'English';
    case StudioCalendarLanguage.myanmarEnglish:
      return 'မြန်မာ + English';
    case StudioCalendarLanguage.zawgyi:
      return 'Zawgyi';
    case StudioCalendarLanguage.mon:
      return 'Mon';
    case StudioCalendarLanguage.shan:
      return 'Shan';
    case StudioCalendarLanguage.karen:
      return 'Karen';
  }
}

/// The wizard page size a preset starts with (the preset's own size).
StudioWizardPageSize wizardPageSizeForPreset(StudioPresetSize size) {
  switch (size) {
    case StudioPresetSize.wall:
      return StudioWizardPageSize.a3Portrait;
    case StudioPresetSize.desk:
      return StudioWizardPageSize.a4Landscape;
    case StudioPresetSize.social:
      return StudioWizardPageSize.square;
    case StudioPresetSize.story:
      return StudioWizardPageSize.story;
    case StudioPresetSize.annual:
      return StudioWizardPageSize.a4Landscape;
  }
}

/// Fonts the wizard offers for headings and body text — the app's
/// bundled Myanmar fonts only.
const List<String> studioWizardFonts = <String>[
  'Padauk',
  'Pyidaungsu',
  'NotoSansMyanmar',
  'Zawgyi',
  'MyanmarFlower',
  'MyanmarJasmine',
  'MyanmarSagar',
];

class StudioProject {
  final String id;
  final String presetId;
  final StudioProjectSpan span;
  final int year;
  final int startMonth;
  final int weekStart; // DateTime.weekday: 1 = Monday, 7 = Sunday
  final StudioCalendarLanguage language;
  final bool showMyanmarDates;
  final bool showMoonPhases;
  final bool showHolidays;
  final bool showAstrology;
  final String themeId;
  final int? customAccent;
  final Map<String, int> customRoles;
  final String headingFont;
  final String bodyFont;
  final StudioWizardPageSize pageSize;
  final bool bleed;
  final int safeMargin;
  final StudioOutputFormat output;
  final DateTime createdAt;
  final DateTime updatedAt;

  const StudioProject({
    required this.id,
    required this.presetId,
    required this.span,
    required this.year,
    required this.startMonth,
    required this.weekStart,
    required this.language,
    required this.showMyanmarDates,
    required this.showMoonPhases,
    required this.showHolidays,
    required this.showAstrology,
    required this.themeId,
    this.customAccent,
    this.customRoles = const <String, int>{},
    required this.headingFont,
    required this.bodyFont,
    required this.pageSize,
    required this.bleed,
    required this.safeMargin,
    required this.output,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The preset this project was built from (first preset as fallback).
  StudioPreset get preset {
    for (final p in allStudioPresets) {
      if (p.id == presetId) return p;
    }
    return allStudioPresets.first;
  }

  /// The full template the editor renders (preset converted).
  StudioTemplate get template => StudioTemplate.fromPreset(preset);

  /// Ordered (year, month) pairs this project covers: one entry for a
  /// one-month project, 12 consecutive months for a twelve-month
  /// project, wrapping the year boundary when [startMonth] > 1
  /// (e.g. Oct 2026 → Oct–Dec 2026, Jan–Sep 2027).
  List<({int year, int month})> get months {
    if (span == StudioProjectSpan.oneMonth) {
      return [(year: year, month: startMonth)];
    }
    final firstTotal = year * 12 + (startMonth - 1);
    return List<({int year, int month})>.generate(12, (i) {
      final total = firstTotal + i;
      return (year: total ~/ 12, month: total % 12 + 1);
    });
  }

  /// Display name, e.g. "Jade wall | 2027".
  String get displayNameMy => '${preset.nameMy} | $year';

  String get displayNameEn => '${preset.nameEn} | $year';

  /// "One month" / "Twelve months" in Burmese.
  String get spanLabelMy =>
      span == StudioProjectSpan.twelveMonths ? '၁၂ လ' : '၁ လ';

  StudioProject copyWith({DateTime? updatedAt}) {
    return StudioProject(
      id: id,
      presetId: presetId,
      span: span,
      year: year,
      startMonth: startMonth,
      weekStart: weekStart,
      language: language,
      showMyanmarDates: showMyanmarDates,
      showMoonPhases: showMoonPhases,
      showHolidays: showHolidays,
      showAstrology: showAstrology,
      themeId: themeId,
      customAccent: customAccent,
      customRoles: customRoles,
      headingFont: headingFont,
      bodyFont: bodyFont,
      pageSize: pageSize,
      bleed: bleed,
      safeMargin: safeMargin,
      output: output,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'presetId': presetId,
      'span': span.name,
      'year': year,
      'startMonth': startMonth,
      'weekStart': weekStart,
      'language': language.name,
      'showMyanmarDates': showMyanmarDates,
      'showMoonPhases': showMoonPhases,
      'showHolidays': showHolidays,
      'showAstrology': showAstrology,
      'themeId': themeId,
      'customAccent': customAccent,
      'customRoles': customRoles,
      'headingFont': headingFont,
      'bodyFont': bodyFont,
      'pageSize': pageSize.name,
      'bleed': bleed,
      'safeMargin': safeMargin,
      'output': output.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory StudioProject.fromJson(Map<String, dynamic> json) {
    T enumOr<T extends Enum>(List<T> values, Object? name, T fallback) {
      if (name is String) {
        for (final v in values) {
          if (v.name == name) return v;
        }
      }
      return fallback;
    }

    int intOr(Object? v, int fallback) =>
        v is num ? v.toInt() : fallback;
    return StudioProject(
      id: json['id'] as String? ?? '',
      presetId: json['presetId'] as String? ?? allStudioPresets.first.id,
      span: enumOr(
        StudioProjectSpan.values,
        json['span'],
        StudioProjectSpan.oneMonth,
      ),
      year: intOr(json['year'], DateTime.now().year),
      startMonth: intOr(json['startMonth'], 1).clamp(1, 12),
      weekStart: _normalizeWeekStart(intOr(json['weekStart'], 1)),
      language: enumOr(
        StudioCalendarLanguage.values,
        json['language'],
        StudioCalendarLanguage.myanmarEnglish,
      ),
      showMyanmarDates: json['showMyanmarDates'] as bool? ?? true,
      showMoonPhases: json['showMoonPhases'] as bool? ?? true,
      showHolidays: json['showHolidays'] as bool? ?? true,
      showAstrology: json['showAstrology'] as bool? ?? true,
      themeId: json['themeId'] as String? ?? 'aio_gold',
      customAccent: (json['customAccent'] as num?)?.toInt(),
      customRoles:
          (json['customRoles'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, (v as num).toInt()),
          ) ??
          const <String, int>{},
      headingFont: json['headingFont'] as String? ?? 'Padauk',
      bodyFont: json['bodyFont'] as String? ?? 'Pyidaungsu',
      pageSize: enumOr(
        StudioWizardPageSize.values,
        json['pageSize'],
        StudioWizardPageSize.a4Portrait,
      ),
      bleed: json['bleed'] as bool? ?? false,
      safeMargin: intOr(json['safeMargin'], 4).clamp(0, 10),
      output: enumOr(
        StudioOutputFormat.values,
        json['output'],
        StudioOutputFormat.pageSizePrint,
      ),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
