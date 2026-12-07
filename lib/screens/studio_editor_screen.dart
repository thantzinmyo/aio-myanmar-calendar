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
import '../studio/preset_art.dart';
import '../studio/studio_project.dart';
import '../studio/studio_templates.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import '../widgets/month_grid.dart';
import 'studio_gallery_screen.dart';

/// Calendar Studio editor: the design canvas. Prefilled from a wizard
/// [project] when one is given (template from its preset, year, start
/// month, title, heading/body fonts, project theme) or from an
/// [initialTemplate] when the user just picks a preset to try; otherwise
/// the classic defaults. The 8 built-in templates stay as the
/// custom-design row; PDF / PNG / share export is unchanged.
class StudioEditorScreen extends StatefulWidget {
  final StudioProject? project;
  final StudioTemplate? initialTemplate;

  const StudioEditorScreen({super.key, this.project, this.initialTemplate});

  @override
  State<StudioEditorScreen> createState() => _StudioEditorScreenState();
}

class _StudioEditorScreenState extends State<StudioEditorScreen> {
  late StudioTemplate _template;
  late int _month;
  late int _year;
  late String _title;
  final _previewKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final project = widget.project;
    _template =
        project?.template ??
        widget.initialTemplate ??
        allStudioTemplates.first;
    _month = project?.startMonth ?? LiveClock.now().month;
    _year = project?.year ?? LiveClock.now().year;
    _title = project != null
        ? (context.read<AppSettings>().isMyanmar
              ? project.displayNameMy
              : project.displayNameEn)
        : 'AIO Myanmar Calendar';
  }

  /// The theme the preview renders in: the project's theme when the
  /// editor was opened from a project, else the app theme.
  CalendarTheme _baseTheme(BuildContext context, CalendarTheme appTheme) {
    final project = widget.project;
    if (project == null) return appTheme;
    if (project.themeId == 'custom') {
      return customThemeFrom(
        accent: project.customAccent != null
            ? Color(project.customAccent!)
            : const Color(0xFFC9A227),
        dark: Theme.of(context).brightness == Brightness.dark,
        roles: project.customRoles.map(
          (key, value) => MapEntry(key, Color(value)),
        ),
      );
    }
    return themeById(project.themeId);
  }

  /// PDF page size from the project (wizard step 3); A4 when there is
  /// no project.
  PdfPageFormat _pdfPageFormat() {
    final project = widget.project;
    if (project == null) return PdfPageFormat.a4;
    final mm = wizardPageSizeMm(project.pageSize);
    return PdfPageFormat(mm.widthMm, mm.heightMm);
  }

  Future<void> _browsePresets() async {
    final project = await Navigator.of(context).push<StudioProject>(
      MaterialPageRoute<StudioProject>(
        builder: (_) => const StudioGalleryScreen(),
      ),
    );
    if (project == null || !mounted) return;
    setState(() => _template = project.template);
  }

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
    final previewTheme = studioPreviewTheme(
      _template,
      _baseTheme(context, theme),
    );
    final project = widget.project;
    final fromPreset = _template.id.startsWith('preset_');
    return Scaffold(
      appBar: AppBar(
        title: Text(
          project != null
              ? (my ? project.displayNameMy : project.displayNameEn)
              : (my ? 'Calendar Studio' : 'Calendar Studio'),
        ),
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
          if (fromPreset || project != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      my
                          ? 'Preset: ${_template.nameMy}'
                          : 'Preset: ${_template.nameEn}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _browsePresets,
                    icon: const Icon(Icons.grid_view, size: 18),
                    label: Text(my ? 'Preset များ ကြည့်ရန်' : 'Browse presets'),
                  ),
                ],
              ),
            ),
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
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                    child: SizedBox(
                      height: 72,
                      width: double.infinity,
                      child: PresetCover(
                        art: _template.art,
                        primary: Color(_template.primaryColor),
                        accent: Color(_template.accentColor),
                        background: bg,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          _title,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            fontFamily: project?.headingFont,
                            color: studioAccentTextColorFor(_template),
                          ),
                        ),
                        Text(
                          '$_year  |  ${my ? 'မြန်မာ ပြက္ခဒိန်' : 'Myanmar Calendar'}',
                          style: TextStyle(
                            color: studioSecondaryTextColorOn(bg),
                          ),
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
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  my
                      ? 'Template: ${_template.nameMy} | ${_template.layout} | ${_template.widthMm.toInt()}×${_template.heightMm.toInt()} mm'
                      : 'Template: ${_template.nameEn} | ${_template.layout} | ${_template.widthMm.toInt()}×${_template.heightMm.toInt()} mm',
                  style: const TextStyle(fontSize: 12),
                ),
                if (project != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    my
                        ? 'ထုတ်မယ့် ပုံစံ: ${wizardOutputLabelMy(project.output)} | ${wizardPageSizeLabelMy(project.pageSize)}'
                        : 'Output: ${_outputLabelEn(project.output)} | ${wizardPageSizeLabelEn(project.pageSize)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _outputLabelEn(StudioOutputFormat format) {
    switch (format) {
      case StudioOutputFormat.pageSizePrint:
        return 'Page size print';
      case StudioOutputFormat.pageSizeImage:
        return 'Page size image';
      case StudioOutputFormat.a4Print:
        return 'A4 print';
      case StudioOutputFormat.a3Print:
        return 'A3 print';
      case StudioOutputFormat.highQuality:
        return 'High quality';
    }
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
        pageFormat: _pdfPageFormat(),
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
