/// The twelve calendar grid presentations available in AIO Myanmar Calendar.
///
/// Layouts are presentation choices only: they change how the same month,
/// moon, Sabbath and event data is arranged on screen. They are original
/// designs for this app and do not copy any other calendar app.
enum GridLayoutStyle {
  almanac,
  myanmarMonths,
  focusWeek,
  auspice,
  moonBand,
  heroToday,
  weekRibbons,
  minimal,
  compact,
  detailed,
  lunar,
  classic,
}

/// Display metadata and feature flags for one [GridLayoutStyle].
class GridLayoutInfo {
  final GridLayoutStyle style;
  final String nameMy;
  final String nameEn;
  final String descriptionMy;
  final String descriptionEn;
  final bool showMoon;
  final bool showEvents;
  final bool showSabbathStrip;
  final bool tintByAstrology;
  final bool showLunarDay;

  const GridLayoutInfo({
    required this.style,
    required this.nameMy,
    required this.nameEn,
    required this.descriptionMy,
    required this.descriptionEn,
    required this.showMoon,
    required this.showEvents,
    required this.showSabbathStrip,
    required this.tintByAstrology,
    required this.showLunarDay,
  });

  /// Stable id derived from the enum name, e.g. `almanac`, `focusWeek`.
  String get id => style.name;
}

/// All layouts, Almanac first as the default.
const List<GridLayoutInfo> allGridLayouts = <GridLayoutInfo>[
  GridLayoutInfo(
    style: GridLayoutStyle.almanac,
    nameMy: 'ပြက္ခဒိန်',
    nameEn: 'Almanac',
    descriptionMy: 'မြန်မာလနှင့် အင်္ဂလိပ်လ နှစ်ခုလုံးကို တစ်ပြိုင်နက် ပြသသော အပြည့်အစုံ ပုံစံ။',
    descriptionEn:
        'The full classic view: Myanmar and Gregorian dates together in one grid.',
    showMoon: true,
    showEvents: true,
    showSabbathStrip: true,
    tintByAstrology: true,
    showLunarDay: true,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.myanmarMonths,
    nameMy: 'မြန်မာလ',
    nameEn: 'Myanmar Months',
    descriptionMy: 'မြန်မာလများကို အဓိကထားပြီး လဆန်း လပြည့် လဆုတ် တို့ကို ထင်ရှားစွာ ပြသည်။',
    descriptionEn:
        'Myanmar months take centre stage, with waxing, full and waning days highlighted.',
    showMoon: true,
    showEvents: true,
    showSabbathStrip: true,
    tintByAstrology: false,
    showLunarDay: true,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.focusWeek,
    nameMy: 'ရက်သတ္တပတ်',
    nameEn: 'Focus Week',
    descriptionMy: 'တစ်ပတ်ချင်းစီကို အကျယ်ချဲ့ပြပြီး ယနေ့ကို အထူးပြုထားသော ပုံစံ။',
    descriptionEn:
        'One week at a time, enlarged, with today given pride of place.',
    showMoon: false,
    showEvents: true,
    showSabbathStrip: false,
    tintByAstrology: false,
    showLunarDay: true,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.auspice,
    nameMy: 'နက္ခတ်',
    nameEn: 'Auspice',
    descriptionMy: 'နေ့နံများ၊ နက္ခတ်နှင့် ကောင်းသောရက်များကို အရောင်ဖြင့် ခွဲခြားပြသည်။',
    descriptionEn:
        'Day signs and auspicious days tinted by astrology, for picking good days.',
    showMoon: true,
    showEvents: true,
    showSabbathStrip: false,
    tintByAstrology: true,
    showLunarDay: true,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.moonBand,
    nameMy: 'လတန်း',
    nameEn: 'Moon Band',
    descriptionMy: 'လအဆင့်ဆင့်ကို အပေါ်တွင် တန်းစီပြပြီး အောက်တွင် ရက်များကို ပြသည်။',
    descriptionEn:
        'A band of moon phases runs across the top, with the day grid below.',
    showMoon: true,
    showEvents: false,
    showSabbathStrip: false,
    tintByAstrology: false,
    showLunarDay: true,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.heroToday,
    nameMy: 'ယနေ့',
    nameEn: 'Hero Today',
    descriptionMy: 'ယနေ့ကို ကြီးမားသော ကတ်ဖြင့် အပေါ်တွင် ပြပြီး ကျန်ရက်များကို အောက်တွင် ပြသည်။',
    descriptionEn:
        'Today gets a large hero card at the top, with the rest of the month below.',
    showMoon: true,
    showEvents: true,
    showSabbathStrip: true,
    tintByAstrology: false,
    showLunarDay: true,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.weekRibbons,
    nameMy: 'ရက်သတ္တပတ် ဖဲကြိုး',
    nameEn: 'Week Ribbons',
    descriptionMy: 'တစ်ပတ်ချင်းစီကို ဖဲကြိုးကဲ့သို့ အတန်းလိုက် ပြသသော ပုံစံ။',
    descriptionEn:
        'Each week as a ribbon row, easy to scan across the whole month.',
    showMoon: false,
    showEvents: true,
    showSabbathStrip: true,
    tintByAstrology: false,
    showLunarDay: false,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.minimal,
    nameMy: 'ရိုးရှင်း',
    nameEn: 'Minimal',
    descriptionMy: 'အပိုအလှ မပါဘဲ ရက်စွဲများကိုသာ သန့်သန့်ရှင်းရှင်း ပြသည်။',
    descriptionEn: 'Dates only, clean and quiet — no extra decoration.',
    showMoon: false,
    showEvents: false,
    showSabbathStrip: false,
    tintByAstrology: false,
    showLunarDay: false,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.compact,
    nameMy: 'ကျစ်လစ်',
    nameEn: 'Compact',
    descriptionMy: 'မျက်နှာပြင်တစ်ခုတည်းတွင် တစ်လလုံးကို သေးသေးလေး ပြသည်။',
    descriptionEn: 'The whole month squeezed onto one screen in small cells.',
    showMoon: false,
    showEvents: false,
    showSabbathStrip: false,
    tintByAstrology: false,
    showLunarDay: true,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.detailed,
    nameMy: 'အသေးစိတ်',
    nameEn: 'Detailed',
    descriptionMy: 'ရက်တိုင်းတွင် ပွဲများ၊ လအဆင့်နှင့် မှတ်စုများကို အသေးစိတ် ပြသည်။',
    descriptionEn:
        'Every cell carries events, moon phase and notes in full detail.',
    showMoon: true,
    showEvents: true,
    showSabbathStrip: true,
    tintByAstrology: true,
    showLunarDay: true,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.lunar,
    nameMy: 'လစန်း',
    nameEn: 'Lunar',
    descriptionMy: 'လဆန်း လပြည့် လဆုတ်ကို အဓိကထားသော လစန္ဒာပုံစံ။',
    descriptionEn: 'Built around the lunar cycle: waxing, full and waning.',
    showMoon: true,
    showEvents: false,
    showSabbathStrip: true,
    tintByAstrology: false,
    showLunarDay: true,
  ),
  GridLayoutInfo(
    style: GridLayoutStyle.classic,
    nameMy: 'ဂန္ထဝင်',
    nameEn: 'Classic',
    descriptionMy: 'ရိုးရာ ပြက္ခဒိန်ပုံစံ — ရက်စွဲကြီးကြီးနှင့် ရိုးရှင်းသော ဇယား။',
    descriptionEn: 'The traditional wall-calendar look: big dates, plain grid.',
    showMoon: false,
    showEvents: true,
    showSabbathStrip: false,
    tintByAstrology: false,
    showLunarDay: true,
  ),
];

/// Look up a layout by its [id] (the enum name); falls back to Almanac.
GridLayoutInfo layoutById(String id) {
  for (final GridLayoutInfo layout in allGridLayouts) {
    if (layout.id == id) return layout;
  }
  return allGridLayouts.first;
}
