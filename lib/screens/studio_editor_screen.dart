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
import '../studio/studio_export.dart';
import '../studio/studio_month_page.dart';
import '../studio/studio_project.dart';
import '../studio/studio_templates.dart';
import '../themes/app_themes.dart';
import '../utils/date_utils.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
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
  // Index into [_months]: the month the preview currently shows.
  late int _monthIndex;
  late String _title;
  final _previewKey = GlobalKey();
  // Non-null while the offscreen PNG pages are in the tree for capture.
  List<GlobalKey>? _offscreenKeys;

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
    _monthIndex = 0;
    _title = project != null
        ? (context.read<AppSettings>().isMyanmar
              ? project.displayNameMy
              : project.displayNameEn)
        : 'AIO Myanmar Calendar';
  }

  /// All months this editor covers: the project's months when a project
  /// is open (1 or 12), otherwise just the single month being tried out.
  List<({int year, int month})> get _months {
    final project = widget.project;
    if (project == null) return [(year: _year, month: _month)];
    return project.months;
  }

  /// The month the preview currently shows.
  ({int year, int month}) get _currentMonth => _months[_monthIndex];

  void _goToMonthIndex(int index) {
    if (index < 0 || index >= _months.length) return;
    setState(() {
      _monthIndex = index;
      _year = _months[index].year;
      _month = _months[index].month;
    });
  }

  String _monthLabel(({int year, int month}) m, bool myanmar) {
    return myanmar
        ? '${westernMonthNamesMy[m.month - 1]} ${m.year}'
        : '${westernMonthNamesEn[m.month - 1]} ${m.year}';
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
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          ListView(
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
                    // With a project open the date can only move inside
                    // the project's months; without one it is free.
                    final months = _months;
                    final first = months.first;
                    final last = months.last;
                    final p = await showDatePicker(
                      context: context,
                      initialDate: DateTime(_year, _month),
                      firstDate: project != null
                          ? DateTime(first.year, first.month)
                          : DateTime(2000),
                      lastDate: project != null
                          ? DateTime(
                              last.year,
                              last.month,
                              daysInMonth(last.year, last.month),
                            )
                          : DateTime(2100),
                    );
                    if (p != null) {
                      if (project != null) {
                        final index = months.indexWhere(
                          (m) => m.year == p.year && m.month == p.month,
                        );
                        if (index >= 0) _goToMonthIndex(index);
                      } else {
                        setState(() {
                          _year = p.year;
                          _month = p.month;
                        });
                      }
                    }
                  },
                  child: Text('$_year — $_month'),
                ),
              ),
            ],
          ),
          // Month navigation over ALL project months (1 or 12): prev /
          // next, a picker jumping to any project month, and the
          // "Month X of N" indicator. No project → single month, so the
          // row is hidden and the date button above stays the only way
          // to move.
          if (project != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  tooltip: my ? 'ရှေ့လ' : 'Previous month',
                  onPressed: _monthIndex > 0
                      ? () => _goToMonthIndex(_monthIndex - 1)
                      : null,
                ),
                Expanded(
                  child: DropdownButton<({int year, int month})>(
                    value: _currentMonth,
                    isExpanded: true,
                    items: _months
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(_monthLabel(m, my)),
                          ),
                        )
                        .toList(),
                    onChanged: (m) {
                      if (m == null) return;
                      _goToMonthIndex(_months.indexOf(m));
                    },
                  ),
                ),
                Text(
                  my
                      ? 'လ ${_monthIndex + 1} / ${_months.length}'
                      : 'Month ${_monthIndex + 1} of ${_months.length}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  tooltip: my ? 'နောက်လ' : 'Next month',
                  onPressed: _monthIndex < _months.length - 1
                      ? () => _goToMonthIndex(_monthIndex + 1)
                      : null,
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          RepaintBoundary(
            key: _previewKey,
            child: StudioMonthPage(
              template: _template,
              title: _title,
              year: _year,
              month: _month,
              previewTheme: previewTheme,
              layout: layout,
              myanmar: my,
              headingFont: project?.headingFont,
              weekStart: project?.weekStart,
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
          // Offscreen month pages for the multi-month PNG export: they
          // paint (Clip.none stack) but sit far above the viewport, so
          // they never show. In the tree only while capturing.
          if (_offscreenKeys != null)
            OffscreenStudioMonthPages(
              months: _months,
              boundaryKeys: _offscreenKeys!,
              template: _template,
              title: _title,
              previewTheme: previewTheme,
              layout: layout,
              myanmar: my,
              headingFont: project?.headingFont,
              weekStart: project?.weekStart,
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

  /// Renders every project month offscreen to PNG (one image per month)
  /// and returns the bytes, in project-month order. The pages live in
  /// the tree for a single frame while they paint.
  Future<List<Uint8List>> _renderAllMonthPngs() async {
    final keys = List<GlobalKey>.generate(
      _months.length,
      (_) => GlobalKey(),
    );
    setState(() => _offscreenKeys = keys);
    try {
      // Let the offscreen pages paint before capturing them.
      await WidgetsBinding.instance.endOfFrame;
      return await captureBoundariesToPng(keys);
    } finally {
      if (mounted) setState(() => _offscreenKeys = null);
    }
  }

  Future<void> _exportImage(
    BuildContext context,
    String fmt, {
    bool share = false,
  }) async {
    final months = _months;
    final List<Uint8List> images;
    if (widget.project == null) {
      // No project: single-month try-out, keep the on-screen capture.
      final single = await _capturePng();
      if (single == null) return;
      images = [single];
    } else {
      images = await _renderAllMonthPngs();
    }
    if (images.isEmpty || !context.mounted) return;
    // On Android the PNGs are written to temp files and shared/saved
    // from there; on web each is downloaded in the browser instead
    // (see services/platform_file.dart) — no `dart:io` either way.
    final paths = <String>[];
    for (var i = 0; i < images.length; i++) {
      final m = months[i];
      paths.add(
        await saveBytesToTempFile(
          images[i],
          'aio-calendar-${m.year}-${m.month}.$fmt',
          mimeType: 'image/png',
        ),
      );
    }
    if (share) {
      await shareFiles(paths, text: 'AIO Myanmar Calendar');
    } else {
      if (!context.mounted) return;
      final my = context.read<AppSettings>().isMyanmar;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            images.length == 1
                ? (kIsWeb
                      ? 'Downloaded: aio-calendar-${months.first.year}-${months.first.month}.$fmt'
                      : 'Saved: ${paths.first}')
                : (my
                      ? 'ပုံ ${images.length} ပုံ သိမ်းဆည်းပြီးပါပြီ'
                      : 'Saved ${images.length} images'),
          ),
        ),
      );
    }
  }

  Future<void> _exportPdf(BuildContext context) async {
    final settings = context.read<AppSettings>();
    final project = widget.project;
    // Resolve the preview theme before any await (BuildContext must not
    // be used across the font loads below).
    final previewTheme = studioPreviewTheme(
      _template,
      _baseTheme(context, settings.currentTheme),
    );
    // The default PDF font (Helvetica) has no Myanmar glyphs, so a
    // Myanmar title exported as tofu/blank. Padauk is bundled with the
    // app — load it so the exported PDF renders Myanmar text.
    final myanmarFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Padauk-Regular.ttf'),
    );
    final myanmarFontBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Padauk-Bold.ttf'),
    );
    final months = _months;
    // One real month-grid page per project month (12 for a 12-month
    // project), built by buildStudioPdf from the same CalendarService
    // the app grid uses.
    final bytes = await buildStudioPdf(
      months: months,
      template: _template,
      title: _title,
      theme: previewTheme,
      pageFormat: _pdfPageFormat(),
      font: myanmarFont,
      fontBold: myanmarFontBold,
      language:
          project?.language ??
          (settings.isMyanmar
              ? StudioCalendarLanguage.myanmar
              : StudioCalendarLanguage.english),
      showMyanmarDates: project?.showMyanmarDates ?? true,
      showHolidays: project?.showHolidays ?? true,
      showAstrology: project?.showAstrology ?? true,
      weekStart: project?.weekStart ?? 1,
    );
    final filename = months.length == 1
        ? 'aio-calendar-${months.first.year}-${months.first.month}.pdf'
        : 'aio-calendar-${months.first.year}-${months.first.month}'
              '-to-${months.last.year}-${months.last.month}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }
}
