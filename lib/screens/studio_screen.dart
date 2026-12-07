import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../layouts/grid_layouts.dart';
import '../services/platform_file.dart';
import '../services/settings_service.dart';
import '../studio/studio_templates.dart';
import '../themes/app_themes.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import '../widgets/month_grid.dart';

/// Calendar Studio: design wall/desk/social/story calendars from original
/// preset templates, preview them, export PDF / PNG / JPEG, save projects.
class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  StudioTemplate _template = allStudioTemplates.first;
  int _month = LiveClock.now().month;
  int _year = LiveClock.now().year;
  String _title = 'AIO Myanmar Calendar';
  final _previewKey = GlobalKey();

  /// Preset-gallery filters (null = all).
  StudioPresetSize? _presetSize;
  StudioPresetMood? _presetMood;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final layout = layoutById(settings.layoutId);
    final my = settings.isMyanmar;
    final bg = Color(_template.backgroundColor);
    // Text on the template canvas must read against the TEMPLATE
    // background, not the app theme: the template accent is nearly
    // invisible on the light templates (thingyan 1.65:1, festival
    // 2.01:1, desk 1.90:1, minimal 2.59:1) and white70 is ~1:1 there.
    // The grid gets the same treatment via a derived preview theme
    // (see studioPreviewTheme) so no app-theme combination clashes.
    final previewTheme = studioPreviewTheme(_template, theme);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'Calendar Studio' : 'Calendar Studio'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'PDF',
            onPressed: () => _exportPdf(context),
          ),
          IconButton(
            icon: const Icon(Icons.image),
            tooltip: 'PNG',
            onPressed: () => _exportImage(context, 'png'),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: my ? 'မျှဝေမည်' : 'Share',
            onPressed: () => _exportImage(context, 'png', share: true),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(
            my ? 'Template ရွေးပါ' : 'Choose a template',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: allStudioTemplates.length,
              itemBuilder: (_, i) {
                final t = allStudioTemplates[i];
                final selected = t.id == _template.id;
                return GestureDetector(
                  onTap: () => setState(() => _template = t),
                  child: Container(
                    width: 110,
                    margin: const EdgeInsets.only(right: 10),
                    // Template tiles keep their own colours (they are
                    // the design canvas) with a glass border + soft shadow.
                    decoration: BoxDecoration(
                      color: Color(t.backgroundColor),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? theme.accent
                            : Colors.white.withValues(alpha: 0.5),
                        width: selected ? 3 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: Color(t.primaryColor),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          my ? t.nameMy : t.nameEn,
                          style: TextStyle(
                            // Accent only when it reads on the tile;
                            // light tiles fall back to dark text.
                            color: studioAccentTextColorFor(t),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${t.widthMm.toInt()}×${t.heightMm.toInt()} mm',
                          style: TextStyle(
                            // Light template tiles need dark text;
                            // white70 is unreadable on a cream tile.
                            color: studioSecondaryTextColorOn(
                              Color(t.backgroundColor),
                            ),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _PresetGallery(
            template: _template,
            sizeFilter: _presetSize,
            moodFilter: _presetMood,
            onSizeFilter: (s) => setState(() => _presetSize = s),
            onMoodFilter: (m) => setState(() => _presetMood = m),
            onPresetTap: (preset) => setState(
              () => _template = StudioTemplate.fromPreset(preset),
            ),
            my: my,
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            borderRadius: 16,
            child: TextField(
              decoration: InputDecoration(
                labelText: my ? 'ခေါင်းစဉ်' : 'Title',
                border: InputBorder.none,
              ),
              controller: TextEditingController(text: _title),
              onChanged: (v) => _title = v,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () async {
                    final p = await showDatePicker(
                      context: context,
                      initialDate: DateTime(_year, _month),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (p != null) {
                      setState(() {
                        _year = p.year;
                        _month = p.month;
                      });
                    }
                  },
                  child: Text('$_year — $_month'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RepaintBoundary(
            key: _previewKey,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    _title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: studioAccentTextColorFor(_template),
                    ),
                  ),
                  Text(
                    '$_year  |  ${my ? 'မြန်မာ ပြက္ခဒိန်' : 'Myanmar Calendar'}',
                    style: TextStyle(color: studioSecondaryTextColorOn(bg)),
                  ),
                  const SizedBox(height: 12),
                  MonthGrid(
                    year: _year,
                    month: _month,
                    theme: previewTheme,
                    layout: layout,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Made by AIO HUB PSM',
                    style: TextStyle(
                      color: studioAccentTextColorFor(_template),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Text(
              my
                  ? 'Template: ${_template.nameMy} | ${_template.layout} | ${_template.widthMm.toInt()}×${_template.heightMm.toInt()} mm'
                  : 'Template: ${_template.nameEn} | ${_template.layout} | ${_template.widthMm.toInt()}×${_template.heightMm.toInt()} mm',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Future<Uint8List?> _capturePng() async {
    try {
      final boundary =
          _previewKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return bytes?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _exportImage(
    BuildContext context,
    String fmt, {
    bool share = false,
  }) async {
    final bytes = await _capturePng();
    if (bytes == null || !context.mounted) return;
    // On Android the PNG is written to a temp file and shared/saved
    // from there; on web it is downloaded in the browser instead
    // (see services/platform_file.dart) — no `dart:io` either way.
    final filename = 'aio-calendar-$_year-$_month.$fmt';
    final path = await saveBytesToTempFile(
      bytes,
      filename,
      mimeType: 'image/png',
    );
    if (share) {
      await shareFile(path, text: 'AIO Myanmar Calendar');
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(kIsWeb ? 'Downloaded: $filename' : 'Saved: $path'),
        ),
      );
    }
  }

  Future<void> _exportPdf(BuildContext context) async {
    final doc = pw.Document();
    final theme = context.read<AppSettings>().currentTheme;
    // The default PDF font (Helvetica) has no Myanmar glyphs, so a
    // Myanmar title exported as tofu/blank. Padauk is bundled with the
    // app — load it so the exported PDF renders Myanmar text.
    final myanmarFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Padauk-Regular.ttf'),
    );
    final myanmarFontBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Padauk-Bold.ttf'),
    );
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              _title,
              style: pw.TextStyle(
                font: myanmarFontBold,
                fontSize: 26,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              '$_year — Month $_month',
              style: pw.TextStyle(font: myanmarFont, fontSize: 16),
            ),
            pw.SizedBox(height: 12),
            pw.Text(
              'AIO Myanmar Calendar — Myanmar and Western dates side by side. '
              'Made by AIO HUB PSM.',
              style: pw.TextStyle(font: myanmarFont, fontSize: 12),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              'Theme: ${theme.nameEn} | Template: ${_template.nameEn}',
              style: pw.TextStyle(font: myanmarFont, fontSize: 12),
            ),
          ],
        ),
      ),
    );
    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'aio-calendar-$_year-$_month.pdf',
    );
  }
}

/// Preset gallery (23 original presets): size chips + mood chips filter
/// the grid; tapping a preset turns it into the active template so the
/// existing preview / PDF / PNG export works unchanged. The built-in
/// 8 templates above stay — presets are quick starting points, the
/// custom design (title, month, template tweaks) stays fully editable.
class _PresetGallery extends StatelessWidget {
  final StudioTemplate template;
  final StudioPresetSize? sizeFilter;
  final StudioPresetMood? moodFilter;
  final ValueChanged<StudioPresetSize?> onSizeFilter;
  final ValueChanged<StudioPresetMood?> onMoodFilter;
  final ValueChanged<StudioPreset> onPresetTap;
  final bool my;

  const _PresetGallery({
    required this.template,
    required this.sizeFilter,
    required this.moodFilter,
    required this.onSizeFilter,
    required this.onMoodFilter,
    required this.onPresetTap,
    required this.my,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final presets = studioPresetsFiltered(size: sizeFilter, mood: moodFilter);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              my ? 'Preset gallery' : 'Preset gallery',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${presets.length}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: textOn(theme.accent),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: my ? 'အားလုံး' : 'All',
                selected: sizeFilter == null,
                onTap: () => onSizeFilter(null),
              ),
              ...StudioPresetSize.values.map(
                (s) => _FilterChip(
                  label: _sizeLabel(s),
                  selected: sizeFilter == s,
                  onTap: () => onSizeFilter(s),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: my ? 'အားလုံး' : 'All',
                selected: moodFilter == null,
                onTap: () => onMoodFilter(null),
              ),
              ...StudioPresetMood.values.map(
                (m) => _FilterChip(
                  label: _moodLabel(m),
                  selected: moodFilter == m,
                  onTap: () => onMoodFilter(m),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (presets.isEmpty)
          Text(
            my ? 'ဒီအမျိုးအစားမှာ preset မရှိပါ' : 'No presets in this filter',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: theme.onSurface.withValues(alpha: 0.7),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.6,
            ),
            itemCount: presets.length,
            itemBuilder: (_, i) {
              final p = presets[i];
              final selected = template.id == 'preset_${p.id}';
              final bg = Color(p.backgroundColor);
              final onBg = textOn(bg);
              return GestureDetector(
                onTap: () => onPresetTap(p),
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? theme.accent
                          : theme.onSurface.withValues(alpha: 0.25),
                      width: selected ? 3 : 1,
                    ),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 22,
                              decoration: BoxDecoration(
                                color: Color(p.primaryColor),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: Color(p.accentColor),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          if (selected) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.check_circle, size: 20, color: onBg),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        my ? p.nameMy : p.nameEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: onBg,
                        ),
                      ),
                      Text(
                        '${p.sizeLabelMy} | ${p.moodLabelMy}',
                        style: TextStyle(fontSize: 11, color: onBg),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  String _sizeLabel(StudioPresetSize s) {
    switch (s) {
      case StudioPresetSize.wall:
        return my ? 'နံရံ' : 'Wall';
      case StudioPresetSize.desk:
        return my ? 'စားပွဲတင်' : 'Desk';
      case StudioPresetSize.social:
        return my ? 'ဆိုရှယ်' : 'Social';
      case StudioPresetSize.story:
        return my ? 'စတိုရီ' : 'Story';
      case StudioPresetSize.annual:
        return my ? 'နှစ်ချုပ်' : 'Annual';
    }
  }

  String _moodLabel(StudioPresetMood m) {
    switch (m) {
      case StudioPresetMood.calm:
        return my ? 'အေးဆေး' : 'Calm';
      case StudioPresetMood.warm:
        return my ? 'နွေးထွေး' : 'Warm';
      case StudioPresetMood.night:
        return my ? 'ည' : 'Night';
      case StudioPresetMood.bold:
        return my ? 'ရဲရင့်' : 'Bold';
      case StudioPresetMood.heritage:
        return my ? 'အမွေ' : 'Heritage';
    }
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppSettings>().currentTheme;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: theme.accent,
        labelStyle: TextStyle(
          fontWeight: FontWeight.bold,
          color: selected
              ? textOn(theme.accent)
              : theme.onSurface.withValues(alpha: 0.8),
        ),
      ),
    );
  }
}
