// Day-type names in Burmese.
//
// The engine (myanmar_calendar_dart) returns day-type values as English
// keys — 'Yatyaza', 'Afternoon Pyathada', 'Human', 'Bhadrapaha' — even
// when configured for Myanmar. The engine ships its own translation
// table (the same one the original mmcal used), exposed through the
// public TranslationService API, so Burmese names come from there
// instead of a hand-kept table in this app. Unknown keys pass through
// unchanged, and '' stays ''.
//
// Covered values (all verified live against the engine's table):
//   yatyaza:  'Yatyaza' -> ရက်ရာဇာ
//   pyathada: 'Pyathada' -> ပြဿဒါး, 'Afternoon Pyathada' -> မွန်းလွဲ ပြဿဒါး
//   nakhat:   'Ogre' -> ဘီလူး, 'Elf' -> နတ်, 'Human' -> လူ
//   yearName: 12 names, e.g. 'Bhadrapaha' -> ဘဒြ, 'Krittika' -> ကြတိုက်
//   sabbath:  'Sabbath' -> ဥပုသ်
import 'package:myanmar_calendar_dart/myanmar_calendar_dart.dart';

import 'calendar_service.dart';

/// Burmese display value for one engine day-type string.
///
/// Returns '' for '' (no such type that day). A value with no Burmese
/// translation in the engine's table is returned unchanged so the UI
/// never shows a blank where the engine had a value.
String burmeseDayType(String value) {
  if (value.isEmpty) return '';
  return TranslationService.translateTo(value, Language.myanmar);
}

/// True when [day] carries ရက်ရာဇာ (yatyaza).
bool hasYatyazaDay(MyanmarDay day) => day.yatyaza.isNotEmpty;

/// True when [day] carries ပြဿဒါး (pyathada, morning or afternoon).
bool hasPyathadaDay(MyanmarDay day) => day.pyathada.isNotEmpty;
