import 'package:flutter/material.dart';

/// A single calendar colour palette for AIO Myanmar Calendar.
///
/// All palettes are original designs for AIO HUB PSM (gold + black premium
/// identity). [primary] drives app bars, buttons and the month header,
/// [accent] drives highlights and the today marker, [sabbathColor] marks
/// Sabbath / Uposatha days, [holidayColor] marks public holidays and
/// [todayColor] marks the current day.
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
  final Color todayColor;
  final bool isDark;
  final String motif;
  /// [accentText] is the version of [accent] safe to use AS TEXT on this
  /// palette's surface/background (contrast >= ~4.5). The raw [accent]
  /// is a pale gold / pale cyan on the light palettes (contrast ~2.0 on
  /// white) and was unreadable as weekday headers, category labels and
  /// the Home "Layout | Theme" line. Use [accentText] for every text
  /// use; keep [accent] for fills, dots, borders and icons on dark.
  Color get accentText {
    switch (id) {
      case 'soft_glass':
      case 'sand':
        return const Color(0xFF7A5F16);
      case 'jade':
        return const Color(0xFF145A32);
      case 'thingyan':
        return const Color(0xFF006064);
      case 'ruby':
        return const Color(0xFFC2185B);
      case 'lotus':
        return const Color(0xFFAD1457);
      case 'aio_gold':
      case 'lacquer':
      case 'royal':
        return const Color(0xFFE8C766);
      case 'emerald':
        return const Color(0xFF6EE7B7);
      case 'sapphire':
        return const Color(0xFF90CAF9);
      case 'monsoon':
        return const Color(0xFF80CBC4);
      case 'pagoda':
        return const Color(0xFFFFD700);
      case 'thadingyut':
        return const Color(0xFFFFC107);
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
    required this.todayColor,
    required this.isDark,
    required this.motif,
    this.isGlass = false,
  });
}

/// Every built-in palette. [allCalendarThemes.first] is the default theme.
/// Soft Glass is the default (Alexander's choice, 2026-12-02); AIO Gold
/// stays as the second, selectable option.
const List<CalendarTheme> allCalendarThemes = <CalendarTheme>[
  CalendarTheme(
    id: 'soft_glass',
    nameMy: 'မှန်သား',
    nameEn: 'Soft Glass',
    primary: Color(0xFFC9A227),
    accent: Color(0xFFD4AF37),
    background: Color(0xFFE9EDF3),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1B2430),
    sabbathColor: Color(0xFF8A6D1B),
    holidayColor: Color(0xFFD32F2F),
    todayColor: Color(0xFFC9A227),
    isDark: false,
    motif: 'glass',
    isGlass: true,
  ),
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
    todayColor: Color(0xFFD4AF37),
    isDark: true,
    motif: 'gold',
  ),
  CalendarTheme(
    id: 'pagoda',
    nameMy: 'စေတီတော်',
    nameEn: 'Pagoda',
    primary: Color(0xFFB8860B),
    accent: Color(0xFFFFD700),
    background: Color(0xFF1A120B),
    surface: Color(0xFF241A10),
    onSurface: Color(0xFFFFF3D6),
    sabbathColor: Color(0xFFFFC94D),
    holidayColor: Color(0xFFFF8A65),
    todayColor: Color(0xFFFFD700),
    isDark: true,
    motif: 'pagoda',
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
    todayColor: Color(0xFF00A86B),
    isDark: false,
    motif: 'jade',
  ),
  CalendarTheme(
    id: 'lacquer',
    nameMy: 'ယွန်းထည်',
    nameEn: 'Lacquer',
    primary: Color(0xFF8B0000),
    accent: Color(0xFFD4AF37),
    background: Color(0xFF140808),
    surface: Color(0xFF1F0D0D),
    onSurface: Color(0xFFF9EED7),
    sabbathColor: Color(0xFFE8C766),
    holidayColor: Color(0xFFFF6B6B),
    todayColor: Color(0xFFD4AF37),
    isDark: true,
    motif: 'lacquer',
  ),
  CalendarTheme(
    id: 'thadingyut',
    nameMy: 'သီတင်းကျွတ်',
    nameEn: 'Thadingyut',
    primary: Color(0xFFFF8C00),
    accent: Color(0xFFFFC107),
    background: Color(0xFF120A1A),
    surface: Color(0xFF1D1226),
    onSurface: Color(0xFFFFF1D6),
    sabbathColor: Color(0xFFFFB74D),
    holidayColor: Color(0xFFFF5252),
    todayColor: Color(0xFFFFC107),
    isDark: true,
    motif: 'lantern',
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
    todayColor: Color(0xFF00ACC1),
    isDark: false,
    motif: 'water',
  ),
  CalendarTheme(
    id: 'royal',
    nameMy: 'တော်ဝင်',
    nameEn: 'Royal',
    primary: Color(0xFF4A148C),
    accent: Color(0xFFD4AF37),
    background: Color(0xFF0F0A1A),
    surface: Color(0xFF1A1030),
    onSurface: Color(0xFFF3EAFB),
    sabbathColor: Color(0xFFE8C766),
    holidayColor: Color(0xFFFF8A80),
    todayColor: Color(0xFFD4AF37),
    isDark: true,
    motif: 'crown',
  ),
  CalendarTheme(
    id: 'emerald',
    nameMy: 'မြစိမ်း',
    nameEn: 'Emerald',
    primary: Color(0xFF046A38),
    accent: Color(0xFF10B981),
    background: Color(0xFF071712),
    surface: Color(0xFF0E241B),
    onSurface: Color(0xFFE6F7EE),
    sabbathColor: Color(0xFF6EE7B7),
    holidayColor: Color(0xFFF87171),
    todayColor: Color(0xFF10B981),
    isDark: true,
    motif: 'emerald',
  ),
  CalendarTheme(
    id: 'ruby',
    nameMy: 'ပတ္တမြား',
    nameEn: 'Ruby',
    primary: Color(0xFF9B111E),
    accent: Color(0xFFE0115F),
    background: Color(0xFFFDF2F2),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF2B0A0E),
    sabbathColor: Color(0xFFC2185B),
    holidayColor: Color(0xFFD32F2F),
    todayColor: Color(0xFF9B111E),
    isDark: false,
    motif: 'ruby',
  ),
  CalendarTheme(
    id: 'sapphire',
    nameMy: 'နီလာ',
    nameEn: 'Sapphire',
    primary: Color(0xFF0F52BA),
    accent: Color(0xFF42A5F5),
    background: Color(0xFF081226),
    surface: Color(0xFF0F1F3D),
    onSurface: Color(0xFFE3F0FF),
    sabbathColor: Color(0xFF90CAF9),
    holidayColor: Color(0xFFFF8A80),
    todayColor: Color(0xFF42A5F5),
    isDark: true,
    motif: 'sapphire',
  ),
  CalendarTheme(
    id: 'sand',
    nameMy: 'သဲ',
    nameEn: 'Sand',
    primary: Color(0xFFB08968),
    accent: Color(0xFFD4AF37),
    background: Color(0xFFFAF3E3),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF2E2118),
    sabbathColor: Color(0xFF8D6E63),
    holidayColor: Color(0xFFC62828),
    todayColor: Color(0xFFB08968),
    isDark: false,
    motif: 'sand',
  ),
  CalendarTheme(
    id: 'monsoon',
    nameMy: 'မိုးရာသီ',
    nameEn: 'Monsoon',
    primary: Color(0xFF37474F),
    accent: Color(0xFF26A69A),
    background: Color(0xFF0C1216),
    surface: Color(0xFF16222A),
    onSurface: Color(0xFFE0F2F1),
    sabbathColor: Color(0xFF80CBC4),
    holidayColor: Color(0xFFEF9A9A),
    todayColor: Color(0xFF26A69A),
    isDark: true,
    motif: 'rain',
  ),
  CalendarTheme(
    id: 'lotus',
    nameMy: 'ကြာ',
    nameEn: 'Lotus',
    primary: Color(0xFFAD1457),
    accent: Color(0xFFF48FB1),
    background: Color(0xFFFDF0F5),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF33101F),
    sabbathColor: Color(0xFFAD1457), // was EC407A (3.76 vs surface) — now the deep primary, readable as text too
    holidayColor: Color(0xFFC62828),
    todayColor: Color(0xFFAD1457),
    isDark: false,
    motif: 'lotus',
  ),
];

/// Look up a theme by [id]; falls back to the default Soft Glass theme.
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

/// Build a Flutter [ThemeData] from a [CalendarTheme].
ThemeData toThemeData(CalendarTheme t) {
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
    cardColor: t.isGlass ? t.surface.withValues(alpha: 0.85) : t.surface,
    primaryColor: t.primary,
    // Glass AppBar: translucent frosted bar, dark text on the light
    // glass surface; solid for the other themes (unchanged behaviour).
    appBarTheme: AppBarTheme(
      backgroundColor: t.isGlass
          ? t.surface.withValues(alpha: 0.85)
          : (t.isDark ? t.surface : t.primary),
      foregroundColor: t.isGlass
          ? t.onSurface
          : (t.isDark ? t.onSurface : Colors.white),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: t.isGlass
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
          t.isGlass ? t.surface.withValues(alpha: 0.85) : t.surface,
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
          t.isGlass ? t.surface.withValues(alpha: 0.95) : t.surface,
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
