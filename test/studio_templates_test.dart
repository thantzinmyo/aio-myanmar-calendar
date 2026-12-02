import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aio_myanmar_calendar/studio/studio_templates.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';

/// Studio template audit (2026-12-02): several templates had text that did
/// not show up — light-cyan accent on near-white, pink on near-white, gold
/// on cream, grey on white, and white70 subtitles on every light template.
/// These tests pin the luminance/contrast rule that fixes them, so a future
/// template or colour change cannot silently make text invisible again.
void main() {
  group('studio templates', () {
    test('still 8 templates with the same ids', () {
      expect(allStudioTemplates.map((t) => t.id).toList(), <String>[
        'gold_wall',
        'pagoda_wall',
        'desk_classic',
        'thingyan_social',
        'thadingyut_story',
        'minimal_month',
        'lunar_poster',
        'festival_landscape',
      ]);
    });

    test(
      'preview title and footer accent text contrasts on every template',
      () {
        for (final t in allStudioTemplates) {
          final bg = Color(t.backgroundColor);
          expect(
            studioContrastRatio(studioAccentTextColorFor(t), bg),
            greaterThanOrEqualTo(3.0),
            reason: '${t.id}: title/footer colour must read on its background',
          );
        }
      },
    );

    test('preview subtitle contrasts on every template background', () {
      for (final t in allStudioTemplates) {
        final bg = Color(t.backgroundColor);
        expect(
          studioContrastRatio(studioSecondaryTextColorOn(bg), bg),
          greaterThanOrEqualTo(3.0),
          reason: '${t.id}: white70 subtitle was ~1:1 on light templates',
        );
      }
    });

    test('template tile name and size text contrast on every tile', () {
      for (final t in allStudioTemplates) {
        final bg = Color(t.backgroundColor);
        expect(
          studioContrastRatio(studioAccentTextColorFor(t), bg),
          greaterThanOrEqualTo(3.0),
          reason: '${t.id}: tile name',
        );
        expect(
          studioContrastRatio(studioSecondaryTextColorOn(bg), bg),
          greaterThanOrEqualTo(3.0),
          reason: '${t.id}: tile size line',
        );
      }
    });

    test('light templates fall back from the accent to dark text', () {
      // The raw accents here were nearly invisible on their backgrounds
      // (thingyan 1.65:1, festival 2.01:1, desk 1.90:1, minimal 2.59:1).
      for (final id in <String>[
        'desk_classic',
        'thingyan_social',
        'minimal_month',
        'festival_landscape',
      ]) {
        final t = studioTemplateById(id);
        expect(
          studioAccentTextColorFor(t),
          studioTextColorOn(Color(t.backgroundColor)),
          reason: id,
        );
      }
    });

    test('dark templates keep their accent colour', () {
      for (final id in <String>[
        'gold_wall',
        'pagoda_wall',
        'thadingyut_story',
        'lunar_poster',
      ]) {
        final t = studioTemplateById(id);
        expect(studioAccentTextColorFor(t), Color(t.accentColor), reason: id);
      }
    });

    test('preview grid theme reads on every template for every app theme', () {
      // The grid used to take the app theme's colours, so a dark app
      // theme on a light template (or vice versa) made the day numbers,
      // weekday header, lunar days and markers clash with the template
      // background. Every role colour must contrast with the template bg.
      for (final t in allStudioTemplates) {
        final bg = Color(t.backgroundColor);
        for (final base in allCalendarThemes) {
          final preview = studioPreviewTheme(t, base);
          expect(
            studioContrastRatio(preview.onSurface, bg),
            greaterThanOrEqualTo(3.0),
            reason: '${t.id} x ${base.id}: day numbers',
          );
          expect(
            studioContrastRatio(preview.accent, bg),
            greaterThanOrEqualTo(3.0),
            reason: '${t.id} x ${base.id}: weekday header',
          );
          expect(
            studioContrastRatio(preview.todayColor, bg),
            greaterThanOrEqualTo(3.0),
            reason: '${t.id} x ${base.id}: today marker',
          );
          expect(
            studioContrastRatio(preview.sabbathColor, bg),
            greaterThanOrEqualTo(3.0),
            reason: '${t.id} x ${base.id}: sabbath marker',
          );
          expect(
            studioContrastRatio(preview.holidayColor, bg),
            greaterThanOrEqualTo(3.0),
            reason: '${t.id} x ${base.id}: holiday lunar day',
          );
          // Glass borders/surfaces assume the app background, not the
          // template's, so the preview grid is never glass.
          expect(
            preview.isGlass,
            isFalse,
            reason: '${t.id} x ${base.id}: preview must not be glass',
          );
          expect(
            preview.background,
            bg,
            reason: '${t.id} x ${base.id}: preview bg is the template bg',
          );
        }
      }
    });

    test('studioTemplateById falls back to gold_wall', () {
      expect(studioTemplateById('does-not-exist').id, 'gold_wall');
    });
  });
}
