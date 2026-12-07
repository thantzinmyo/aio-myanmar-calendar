import 'package:myanmar_calendar_dart/ai.dart';
import 'package:myanmar_calendar_dart/myanmar_calendar_dart.dart';

import 'calendar_service.dart';

/// App-side AI horoscope prompt.
///
/// The engine's [AIPromptService.generatePrompt] includes an
/// "Astrological Days" section only when `date.astro.astrologicalDays`
/// is non-empty — and that list (Thamanyo, Amyeittasote, Warameittugyi,
/// ...) never contains Yatyaza / Pyathada / Sabbath. So for a day like
/// 2026-12-02 (Yatyaza + Afternoon Pyathada + Sabbath) the copied
/// prompt had no Astrological Days section at all, even though the
/// Home hero and the Day Detail astro card show those day-types.
///
/// [buildAiPromptForDay] generates the engine prompt, then injects the
/// app's OWN computed day-types (from [MyanmarDay] via day_types.dart,
/// Burmese names from the engine's translation table) when they are
/// missing: a new "Astrological Days" section is added before the Naga
/// Head line, or the missing lines are appended to the existing
/// section. Names are never duplicated and the engine's own lines are
/// never reworded.
String buildAiPromptForDay(
  DateTime date, {
  required Language language,
}) {
  final complete = MyanmarCalendar.getCompleteDateFor(
    date.year,
    date.month,
    date.day,
  );
  final prompt = AIPromptService.generatePrompt(
    complete,
    language: language,
  );
  final day = CalendarService.dayFor(date);

  final missing = <String>[];
  if (day.yatyaza.isNotEmpty) {
    final name = TranslationService.translateTo(day.yatyaza, language);
    if (!prompt.contains(name)) missing.add(name);
  }
  if (day.pyathada.isNotEmpty) {
    final name = TranslationService.translateTo(day.pyathada, language);
    if (!prompt.contains(name)) missing.add(name);
  }
  if (day.isSabbath) {
    final name = TranslationService.translateTo('Sabbath', language);
    if (!prompt.contains(name)) missing.add(name);
  }
  if (missing.isEmpty) return prompt;

  final lines = prompt.split('\n');
  final sectionLabel =
      '${TranslationService.translateTo('Astrological Days', language)}:';
  final nagaLabel = TranslationService.translateTo('Naga Head', language);

  final sectionIndex = lines.indexWhere((l) => l.trim() == sectionLabel);
  if (sectionIndex >= 0) {
    // Append to the existing section, after its last "- ..." line.
    var insertAt = sectionIndex + 1;
    while (insertAt < lines.length &&
        lines[insertAt].trimLeft().startsWith('- ')) {
      insertAt++;
    }
    lines.insertAll(insertAt, missing.map((m) => '- $m'));
    return lines.join('\n');
  }

  // No section yet: create one right before the Naga Head line.
  final nagaIndex = lines.indexWhere(
    (l) => l.trimLeft().startsWith(nagaLabel),
  );
  final section = <String>[sectionLabel, ...missing.map((m) => '- $m'), ''];
  if (nagaIndex >= 0) {
    lines.insertAll(nagaIndex, section);
  } else {
    lines.addAll(section);
  }
  return lines.join('\n');
}
