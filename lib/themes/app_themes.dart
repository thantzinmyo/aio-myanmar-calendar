import 'package:flutter/material.dart';

/// A single calendar colour palette for AIO Myanmar Calendar.
///
/// All palettes are original designs for AIO HUB PSM (gold + black premium
/// identity). [primary] drives app bars, buttons and the month header,
/// [accent] drives highlights and the today marker, [sabbathColor] marks
/// Sabbath / Uposatha days, [holidayColor] marks public holidays,
/// [yatyazaColor] marks ရက်ရာဇာ (auspicious) days, [pyathadaColor] marks
/// ပြဿဒါး (inauspicious) days and [todayColor] marks the current day.
/// The two astro colours are per-palette like sabbath/holiday: a deep
/// green / deep amber on light palettes, a light green / light amber on
/// dark ones, so the day-type pills and grid markers read on every
/// surface (pill text is textOn(fill), locked to >= 4.5 in tests).
class CalendarTheme {
  final String id;
  final String nameMy;
  final String nameEn;
  final Color primary;
  final Color accent;
  final Color background;
  final Color surface;
  final Color onSurface;
  final Color sabbathColor;
  final Color holidayColor;
  final Color yatyazaColor;
  final Color pyathadaColor;
  final Color todayColor;
  final bool isDark;
  final String motif;
  /// Optional explicit text colours for the four role fills (Custom
  /// colours Advanced roles). Null means "derive with textOn(fill)".
  final Color? onPrimary;
  final Color? onSecondary;
  final Color? onTertiary;
  final Color? onError;
  /// Optional explicit accent-as-text colour (Custom colours). Null
  /// means the palette's built-in [accentText] switch below.
  final Color? customAccentText;
  /// Text on the primary fill (hero, FAB, solid buttons).
  Color get textOnPrimary => onPrimary ?? textOn(primary);
  /// Text on the accent/secondary fill (chips, promo badge).
  Color get textOnSecondary => onSecondary ?? textOn(accent);
  /// Text on the tertiary/today fill (TODAY badge, today cells).
  Color get textOnTertiary => onTertiary ?? textOn(todayColor);
  /// Text on the error/holiday fill.
  Color get textOnError => onError ?? textOn(holidayColor);
  /// [accentText] is the version of [accent] safe to use AS TEXT on this
  /// palette's surface/background (contrast >= ~4.5). The raw [accent]
  /// is a pale gold / pale cyan on the light palettes (contrast ~2.0 on
  /// white) and was unreadable as weekday headers, category labels and
  /// the Home "Layout | Theme" line. Use [accentText] for every text
  /// use; keep [accent] for fills, dots, borders and icons on dark.
  Color get accentText {
    if (customAccentText != null) return customAccentText!;
    switch (id) {
      case 'aio_gold_light':
        return const Color(0xFF7A5F16);
      case 'jade':
        return const Color(0xFF145A32);
      case 'jade_dark':
        return const Color(0xFF6EE7B7);
      case 'thingyan':
        return const Color(0xFF006064);
      case 'thingyan_dark':
        return const Color(0xFF80DEEA);
      case 'red':
        return const Color(0xFFC2185B);
      case 'red_dark':
        return const Color(0xFFF48FB1);
      case 'aio_gold':
        return const Color(0xFFE8C766);
      case 'blue':
        return const Color(0xFF90CAF9);
      case 'blue_light':
        return const Color(0xFF1565C0);
      default:
        return accent;
    }
  }

  /// Frosted-glass theme: translucent cards + blur (see GlassCard).
  final bool isGlass;

  const CalendarTheme({
    required this.id,
    required this.nameMy,
    required this.nameEn,
    required this.primary,
    required this.accent,
    required this.background,
    required this.surface,
    required this.onSurface,
    required this.sabbathColor,
    required this.holidayColor,
    required this.yatyazaColor,
    required this.pyathadaColor,
    required this.todayColor,
    required this.isDark,
    required this.motif,
    this.isGlass = false,
    this.onPrimary,
    this.onSecondary,
    this.onTertiary,
    this.onError,
    this.customAccentText,
  });
}

/// Five palettes (Alexander, 2026-12-07 — the other nine are gone),
/// each in a light and a dark variant: 10 entries.
/// [allCalendarThemes.first] is the default theme: AIO Gold.
/// The Light / Dark / System mode resolves which variant of the chosen
/// palette is active (see [paletteOf] / [resolveThemeId]); the stored
/// [AppSettings.themeId] always holds the resolved variant id.
/// Glass is the design language, not a palette: every variant renders
/// glass ([isGlass] true on all of them).
const List<CalendarTheme> allCalendarThemes = <CalendarTheme>[
  CalendarTheme(
    id: 'aio_gold',
    nameMy: 'ရွှေရောင်',
    nameEn: 'AIO Gold',
    primary: Color(0xFFD4AF37),
    accent: Color(0xFFC9A227),
    background: Color(0xFF0D0D0D),
    surface: Color(0xFF121212),
    onSurface: Color(0xFFF5EFE0),
    sabbathColor: Color(0xFFE8C766),
    holidayColor: Color(0xFFE57373),
    yatyazaColor: Color(0xFF4ADE80),
    pyathadaColor: Color(0xFFFFD54F),
    todayColor: Color(0xFFD4AF37),
    isDark: true,
    motif: 'gold',
    isGlass: true,
  ),
  CalendarTheme(
    id: 'aio_gold_light',
    nameMy: 'ရွှေရောင်',
    nameEn: 'AIO Gold',
    primary: Color(0xFFC9A227),
    accent: Color(0xFFD4AF37),
    background: Color(0xFFFFF9E6),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF2A2111),
    sabbathColor: Color(0xFF8A6D1B),
    holidayColor: Color(0xFFD32F2F),
    yatyazaColor: Color(0xFF196F3D),
    pyathadaColor: Color(0xFFB7791F),
    todayColor: Color(0xFFC9A227),
    isDark: false,
    motif: 'gold',
    isGlass: true,
  ),
  CalendarTheme(
    id: 'red',
    nameMy: 'အနီ',
    nameEn: 'Red',
    primary: Color(0xFF9B111E),
    accent: Color(0xFFE0115F),
    background: Color(0xFFFDF2F2),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF2B0A0E),
    sabbathColor: Color(0xFFC2185B),
    holidayColor: Color(0xFFD32F2F),
    yatyazaColor: Color(0xFF196F3D),
    pyathadaColor: Color(0xFFB7791F),
    todayColor: Color(0xFF9B111E),
    isDark: false,
    motif: 'red',
    isGlass: true,
  ),
  CalendarTheme(
    id: 'red_dark',
    nameMy: 'အနီ',
    nameEn: 'Red',
    primary: Color(0xFF9B111E),
    accent: Color(0xFFE0115F),
    background: Color(0xFF1A0A0E),
    surface: Color(0xFF261016),
    onSurface: Color(0xFFFDECEF),
    sabbathColor: Color(0xFFF48FB1),
    holidayColor: Color(0xFFEF9A9A),
    yatyazaColor: Color(0xFF4ADE80),
    pyathadaColor: Color(0xFFFFD54F),
    todayColor: Color(0xFFE0115F),
    isDark: true,
    motif: 'red',
    isGlass: true,
  ),
  CalendarTheme(
    id: 'blue',
    nameMy: 'အပြာ',
    nameEn: 'Blue',
    primary: Color(0xFF0F52BA),
    accent: Color(0xFF42A5F5),
    background: Color(0xFF081226),
    surface: Color(0xFF0F1F3D),
    onSurface: Color(0xFFE3F0FF),
    sabbathColor: Color(0xFF90CAF9),
    holidayColor: Color(0xFFFF8A80),
    yatyazaColor: Color(0xFF4ADE80),
    pyathadaColor: Color(0xFFFFD54F),
    todayColor: Color(0xFF42A5F5),
    isDark: true,
    motif: 'blue',
    isGlass: true,
  ),
  CalendarTheme(
    id: 'blue_light',
    nameMy: 'အပြာ',
    nameEn: 'Blue',
    primary: Color(0xFF0F52BA),
    accent: Color(0xFF42A5F5),
    background: Color(0xFFEEF4FE),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0B1E3A),
    sabbathColor: Color(0xFF1565C0),
    holidayColor: Color(0xFFD32F2F),
    yatyazaColor: Color(0xFF196F3D),
    pyathadaColor: Color(0xFFB7791F),
    todayColor: Color(0xFF0F52BA),
    isDark: false,
    motif: 'blue',
    isGlass: true,
  ),
  CalendarTheme(
    id: 'jade',
    nameMy: 'ကျောက်စိမ်း',
    nameEn: 'Jade',
    primary: Color(0xFF00A86B),
    accent: Color(0xFF2ECC71),
    background: Color(0xFFF4FBF7),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF10281E),
    sabbathColor: Color(0xFF1E8449),
    holidayColor: Color(0xFFC0392B),
    yatyazaColor: Color(0xFF196F3D),
    pyathadaColor: Color(0xFFB7791F),
    todayColor: Color(0xFF00A86B),
    isDark: false,
    motif: 'jade',
    isGlass: true,
  ),
  CalendarTheme(
    id: 'jade_dark',
    nameMy: 'ကျောက်စိမ်း',
    nameEn: 'Jade',
    primary: Color(0xFF00A86B),
    accent: Color(0xFF2ECC71),
    background: Color(0xFF071712),
    surface: Color(0xFF0E241B),
    onSurface: Color(0xFFE6F7EE),
    sabbathColor: Color(0xFF6EE7B7),
    holidayColor: Color(0xFFF87171),
    yatyazaColor: Color(0xFF4ADE80),
    pyathadaColor: Color(0xFFFFD54F),
    todayColor: Color(0xFF10B981),
    isDark: true,
    motif: 'jade',
    isGlass: true,
  ),
  CalendarTheme(
    id: 'thingyan',
    nameMy: 'သင်္ကြန်',
    nameEn: 'Thingyan',
    primary: Color(0xFF00ACC1),
    accent: Color(0xFF4DD0E1),
    background: Color(0xFFE0F7FA),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0A2E33),
    sabbathColor: Color(0xFF00838F),
    holidayColor: Color(0xFFC62828),
    yatyazaColor: Color(0xFF196F3D),
    pyathadaColor: Color(0xFFB7791F),
    todayColor: Color(0xFF00ACC1),
    isDark: false,
    motif: 'water',
    isGlass: true,
  ),
  CalendarTheme(
    id: 'thingyan_dark',
    nameMy: 'သင်္ကြန်',
    nameEn: 'Thingyan',
    primary: Color(0xFF00ACC1),
    accent: Color(0xFF4DD0E1),
    background: Color(0xFF082A2E),
    surface: Color(0xFF0E3A3F),
    onSurface: Color(0xFFE0F7FA),
    sabbathColor: Color(0xFF80DEEA),
    holidayColor: Color(0xFFEF9A9A),
    yatyazaColor: Color(0xFF4ADE80),
    pyathadaColor: Color(0xFFFFD54F),
    todayColor: Color(0xFF4DD0E1),
    isDark: true,
    motif: 'water',
    isGlass: true,
  ),
];

/// The five palette ids, in picker order (default first).
const List<String> paletteIds = <String>[
  'aio_gold',
  'red',
  'blue',
  'jade',
  'thingyan',
];

/// The custom-colours palette id (a picked accent, not a built-in).
const String customPaletteId = 'custom';

/// The palette a theme id belongs to. Legacy ids map to their palette
/// ('ruby' -> 'red', 'sapphire' -> 'blue'); any removed palette or
/// unknown id maps to the default, AIO Gold.
String paletteOf(String themeId) {
  switch (themeId) {
    case 'custom':
    case 'custom_dark':
      return 'custom';
    case 'aio_gold':
    case 'aio_gold_light':
      return 'aio_gold';
    case 'red':
    case 'red_dark':
    case 'ruby':
      return 'red';
    case 'blue':
    case 'blue_light':
    case 'sapphire':
      return 'blue';
    case 'jade':
    case 'jade_dark':
      return 'jade';
    case 'thingyan':
    case 'thingyan_dark':
      return 'thingyan';
    default:
      return 'aio_gold';
  }
}

/// The variant id of [palette] for [dark] (true = dark variant).
String variantIdFor(String palette, bool dark) {
  switch (palette) {
    case 'custom':
      return dark ? 'custom_dark' : 'custom';
    case 'red':
      return dark ? 'red_dark' : 'red';
    case 'blue':
      return dark ? 'blue' : 'blue_light';
    case 'jade':
      return dark ? 'jade_dark' : 'jade';
    case 'thingyan':
      return dark ? 'thingyan_dark' : 'thingyan';
    case 'aio_gold':
    default:
      return dark ? 'aio_gold' : 'aio_gold_light';
  }
}

/// Resolve a palette + mode to a concrete variant id. 'light' forces the
/// light variant, 'dark' the dark one, 'system' follows [platformDark].
String resolveThemeId(
  String palette, {
  required String mode,
  required bool platformDark,
}) {
  final dark =
      mode == 'dark' || (mode != 'light' && platformDark);
  return variantIdFor(palette, dark);
}

/// Look up a theme by [id]; falls back to the default AIO Gold theme.
CalendarTheme themeById(String id) {
  for (final CalendarTheme theme in allCalendarThemes) {
    if (theme.id == id) return theme;
  }
  return allCalendarThemes.first;
}

/// Text colour with strong contrast ON [bg]: near-black on light fills,
/// white on dark fills. Used for text sitting on an accent/primary fill
/// (CircleAvatar day numbers, the Week "today" row, the Merit summary
/// card) where the theme's onSurface would be unreadable — e.g. dark
/// text on the Ruby primary, or light text on a gold accent.
/// The 0.183 cut is where black (#1A1A1A, luminance 0.0103) and white
/// tie; above it black wins, below it white wins. (The old 0.179 cut
/// assumed pure-black text — it picked black for Thingyan's Sabbath
/// teal 0xFF00838F, luminance 0.1822, where black is 3.85 but white
/// is 4.52.) Fills with luminance 0.183–0.211 reach 4.5 with neither
/// colour; no palette fill sits in that band.
Color textOn(Color bg) => bg.computeLuminance() > 0.183
    ? const Color(0xFF1A1A1A)
    : Colors.white;

/// WCAG contrast ratio between two colours (1.0–21.0).
double themeContrastRatio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// The readable text colour for [fill] when it sits on [surface]:
/// the accent itself when it already contrasts (>= 4.5), otherwise the
/// accent darkened (light surface) or lightened (dark surface) in
/// lightness steps until it does. Used by the custom-colour theme so a
/// picked accent always yields readable accent text.
Color readableAccentText(Color accent, Color surface) {
  if (themeContrastRatio(accent, surface) >= 4.5) return accent;
  final hsl = HSLColor.fromColor(accent);
  final bool lighten = surface.computeLuminance() < 0.5;
  for (var step = 1; step <= 10; step++) {
    final double l = (hsl.lightness + (lighten ? 0.06 : -0.06) * step)
        .clamp(0.0, 1.0);
    final Color candidate = hsl.withLightness(l).toColor();
    if (themeContrastRatio(candidate, surface) >= 4.5) return candidate;
  }
  return surface.computeLuminance() < 0.5 ? Colors.white : Colors.black;
}

/// Shift [color]'s lightness by [delta] (-1..1), clamped.
Color shiftLightness(Color color, double delta) {
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness((hsl.lightness + delta).clamp(0.0, 1.0))
      .toColor();
}

/// A theme built from ONE picked accent colour (Custom colours):
/// the whole light/dark scheme derives from the accent — primary,
/// surface, background, today and sabbath tints — so the app looks
/// designed, not recoloured. Semantic colours keep their meaning
/// (holiday red, yatyaza green, pyathada amber). [roles] overrides
/// individual roles by key: primary, accent, today, sabbath, holiday,
/// yatyaza, pyathada, surface, onSurface, background, onPrimary,
/// onSecondary, onTertiary, onError.
CalendarTheme customThemeFrom({
  required Color accent,
  required bool dark,
  Map<String, Color>? roles,
}) {
  Color role(String key, Color fallback) => roles?[key] ?? fallback;
  final Color primary = role('primary', accent);
  final Color background = role(
    'background',
    dark
        ? shiftLightness(accent, -0.42).withValues(alpha: 1.0)
        : shiftLightness(accent, 0.44).withValues(alpha: 1.0),
  );
  final Color surface = role(
    'surface',
    dark
        ? shiftLightness(accent, -0.36)
        : Colors.white,
  );
  final Color onSurface = role(
    'onSurface',
    dark ? const Color(0xFFF5F5F0) : const Color(0xFF1A1A1A),
  );
  final Color today = role('today', accent);
  final Color sabbath = role(
    'sabbath',
    dark ? shiftLightness(accent, 0.25) : shiftLightness(accent, -0.18),
  );
  final Color holiday = role(
    'holiday',
    dark ? const Color(0xFFEF9A9A) : const Color(0xFFD32F2F),
  );
  final Color yatyaza = role(
    'yatyaza',
    dark ? const Color(0xFF4ADE80) : const Color(0xFF196F3D),
  );
  final Color pyathada = role(
    'pyathada',
    dark ? const Color(0xFFFFD54F) : const Color(0xFFB7791F),
  );
  final Color accentText = readableAccentText(
    role('accent', accent),
    surface,
  );
  return CalendarTheme(
    id: dark ? 'custom_dark' : 'custom',
    nameMy: 'ကိုယ်ပိုင်အရောင်',
    nameEn: 'Custom',
    primary: primary,
    accent: role('accent', accent),
    background: background,
    surface: surface,
    onSurface: onSurface,
    sabbathColor: sabbath,
    holidayColor: holiday,
    yatyazaColor: yatyaza,
    pyathadaColor: pyathada,
    todayColor: today,
    isDark: dark,
    motif: 'custom',
    isGlass: true,
    onPrimary: roles?['onPrimary'],
    onSecondary: roles?['onSecondary'],
    onTertiary: roles?['onTertiary'],
    onError: roles?['onError'],
    customAccentText: accentText,
  );
}

/// Build a Flutter [ThemeData] from a [CalendarTheme].
///
/// [glass] is the effective app style (see AppSettings.useGlass):
/// Clear style (or Automatic on iOS/web) renders the frosted glass
/// look; Material style (or Automatic on Android) renders solid
/// Material surfaces instead. Colours and content are identical in
/// both styles — only bars, lists and controls change.
ThemeData toThemeData(CalendarTheme t, {bool glass = true}) {
  final bool useGlass = glass && t.isGlass;
  final Brightness brightness =
      t.isDark ? Brightness.dark : Brightness.light;
  final ColorScheme colorScheme = ColorScheme.fromSeed(
    seedColor: t.primary,
    brightness: brightness,
    primary: t.primary,
    secondary: t.accent,
    surface: t.surface,
    error: t.holidayColor,
  );
  // Contrast pass (2026-12-02): body text w600 minimum, titles w700 —
  // the stock w400 body was faded. Every text colour is the palette's
  // onSurface at full opacity, never a grey.
  final TextTheme baseText =
      (t.isDark ? ThemeData.dark() : ThemeData.light()).textTheme;
  final TextTheme textTheme = baseText.copyWith(
    displayLarge: baseText.displayLarge
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    displayMedium: baseText.displayMedium
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    displaySmall: baseText.displaySmall
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    headlineLarge: baseText.headlineLarge
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    headlineMedium: baseText.headlineMedium
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    headlineSmall: baseText.headlineSmall
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    titleLarge: baseText.titleLarge
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    titleMedium: baseText.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    titleSmall: baseText.titleSmall
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    bodyLarge: baseText.bodyLarge
        ?.copyWith(fontWeight: FontWeight.w600, color: t.onSurface),
    bodyMedium: baseText.bodyMedium
        ?.copyWith(fontWeight: FontWeight.w600, color: t.onSurface),
    bodySmall: baseText.bodySmall
        ?.copyWith(fontWeight: FontWeight.w600, color: t.onSurface),
    labelLarge: baseText.labelLarge
        ?.copyWith(fontWeight: FontWeight.w700, color: t.onSurface),
    labelMedium: baseText.labelMedium
        ?.copyWith(fontWeight: FontWeight.w600, color: t.onSurface),
    labelSmall: baseText.labelSmall
        ?.copyWith(fontWeight: FontWeight.w600, color: t.onSurface),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: t.background,
    // Glass themes keep cards translucent so the frosted look shows —
    // raised from 0.65: the wash-out came from too little surface.
    cardColor: useGlass ? t.surface.withValues(alpha: 0.85) : t.surface,
    primaryColor: t.primary,
    // Glass AppBar: translucent frosted bar, dark text on the light
    // glass surface; solid for the other themes (unchanged behaviour).
    appBarTheme: AppBarTheme(
      backgroundColor: useGlass
          ? t.surface.withValues(alpha: 0.85)
          : (t.isDark ? t.surface : t.primary),
      foregroundColor: useGlass
          ? t.onSurface
          : (t.isDark ? t.onSurface : Colors.white),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: useGlass
            ? t.onSurface
            : (t.isDark ? t.onSurface : Colors.white),
      ),
    ),
    // Glass bottom nav: translucent bar so the page shows through.
    // Selected label uses accentText (raw accent is pale gold on light
    // glass); unselected labels are onSurface at 0.85, w600 — the old
    // 0.6 grey was nearly invisible.
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor:
          useGlass ? t.surface.withValues(alpha: 0.85) : t.surface,
      elevation: 0,
      selectedItemColor: t.accentText,
      unselectedItemColor: t.onSurface.withValues(alpha: 0.85),
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
      selectedIconTheme: IconThemeData(color: t.accentText),
      unselectedIconTheme:
          IconThemeData(color: t.onSurface.withValues(alpha: 0.85)),
    ),
    // Glass dialogs: translucent surface + large radius; the dialog
    // content itself is wrapped in GlassCard (see GlassAlertDialog).
    dialogTheme: DialogThemeData(
      backgroundColor:
          useGlass ? t.surface.withValues(alpha: 0.95) : t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.onSurface.withValues(alpha: 0.95),
      contentTextStyle: TextStyle(
        color: t.isDark ? Colors.black87 : Colors.white,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: t.primary,
      foregroundColor: t.isDark ? const Color(0xFF0D0D0D) : Colors.white,
    ),
    textTheme: textTheme,
    // ListTile titles/subtitles inherit the grey onSurfaceVariant by
    // default — pin them to full/near-full onSurface with heavy weights
    // so every row reads crisp on every palette.
    listTileTheme: ListTileThemeData(
      titleTextStyle: TextStyle(
        fontWeight: FontWeight.w700,
        color: t.onSurface,
        fontSize: 15,
      ),
      subtitleTextStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: t.onSurface.withValues(alpha: 0.85),
        fontSize: 13,
      ),
      iconColor: t.onSurface.withValues(alpha: 0.85),
    ),
    iconTheme: IconThemeData(color: t.onSurface),
    // Search hint / field labels: near-full onSurface, never grey.
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: TextStyle(
        fontWeight: FontWeight.w500,
        color: t.onSurface.withValues(alpha: 0.85),
      ),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: t.onSurface.withValues(alpha: 0.9),
      ),
      floatingLabelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        color: t.accentText,
      ),
      prefixIconColor: t.onSurface.withValues(alpha: 0.85),
      suffixIconColor: t.onSurface.withValues(alpha: 0.85),
    ),
    chipTheme: ChipThemeData(
      labelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        color: t.onSurface,
      ),
      selectedColor: t.accent.withValues(alpha: 0.35),
      backgroundColor: t.surface,
      side: BorderSide(color: t.accentText.withValues(alpha: 0.6)),
    ),
    dividerColor: t.accent.withValues(alpha: 0.4),
  );
}
