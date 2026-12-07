import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../services/studio_project_service.dart';
import '../studio/studio_project.dart';
import '../studio/studio_templates.dart';
import '../themes/app_themes.dart';
import 'custom_colours_screen.dart';

/// Western month names in Burmese (local copy; the detail sheet keeps
/// its own).
const List<String> _westernMonthsMy = <String>[
  'ဇန်နဝါရီ',
  'ဖေဖော်ဝါရီ',
  'မတ်',
  'ဧပြီ',
  'မေ',
  'ဇွန်',
  'ဇူလိုင်',
  'ဩဂုတ်',
  'စက်တင်ဘာ',
  'အောက်တိုဘာ',
  'နိုဝင်ဘာ',
  'ဒီဇင်ဘာ',
];

const List<String> _westernMonthsEn = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// The preset's mood picks its starting theme palette.
String _themeIdForMood(StudioPresetMood mood) {
  switch (mood) {
    case StudioPresetMood.calm:
      return 'jade';
    case StudioPresetMood.warm:
      return 'aio_gold';
    case StudioPresetMood.night:
      return 'blue';
    case StudioPresetMood.bold:
      return 'red';
    case StudioPresetMood.heritage:
      return 'thingyan';
  }
}

/// "Set up" wizard: 1 Calendar / 2 Theme / 3 Format. One StatefulWidget
/// holds all the state, so it survives step navigation. [Create project]
/// is enabled only once a page size and an output are chosen (the page
/// size is prefilled from the preset, the output starts unselected).
class StudioWizardScreen extends StatefulWidget {
  final StudioPreset preset;

  const StudioWizardScreen({super.key, required this.preset});

  @override
  State<StudioWizardScreen> createState() => _StudioWizardScreenState();
}

class _StudioWizardScreenState extends State<StudioWizardScreen> {
  int _step = 0;
  final Set<int> _visited = <int>{0};

  // Step 1 — Calendar.
  late StudioProjectSpan _span;
  late int _year;
  late int _startMonth;
  late int _weekStart; // DateTime.weekday: 1 = Monday, 7 = Sunday.
  late StudioCalendarLanguage _language;
  bool _showMyanmarDates = true;
  bool _showMoonPhases = true;
  bool _showHolidays = true;
  bool _showAstrology = true;

  // Step 2 — Theme.
  late String _themeId; // a palette id, or 'custom'.
  Color? _customAccent;
  final Map<String, Color> _customRoles = <String, Color>{};
  bool _customiseOpen = false;
  String _headingFont = 'Padauk';
  String _bodyFont = 'Pyidaungsu';

  // Step 3 — Format.
  late StudioWizardPageSize _pageSize;
  bool _bleed = false;
  int _safeMargin = 4;
  StudioOutputFormat? _output;

  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _span = StudioProjectSpan.twelveMonths;
    _year = DateTime.now().year;
    _startMonth = 1;
    _weekStart = 1;
    _language = StudioCalendarLanguage.myanmarEnglish;
    _themeId = _themeIdForMood(widget.preset.mood);
    _pageSize = wizardPageSizeForPreset(widget.preset.size);
  }

  bool get _canCreate => _output != null && !_creating;

  void _goTo(int step) {
    if (step < 0 || step > 2) return;
    // Forward one step is always allowed (Next); jumping ahead past
    // the next step is not; going back to any earlier step is allowed.
    if (step > _step + 1) return;
    setState(() {
      _step = step;
      _visited.add(step);
    });
  }

  Future<void> _create() async {
    if (!_canCreate) return;
    setState(() => _creating = true);
    final now = DateTime.now();
    final project = StudioProject(
      id: StudioProjectService.newId(),
      presetId: widget.preset.id,
      span: _span,
      year: _year,
      startMonth: _startMonth,
      weekStart: _weekStart,
      language: _language,
      showMyanmarDates: _showMyanmarDates,
      showMoonPhases: _showMoonPhases,
      showHolidays: _showHolidays,
      showAstrology: _showAstrology,
      themeId: _themeId,
      customAccent: _customAccent?.toARGB32(),
      customRoles: _customRoles.map(
        (key, color) => MapEntry(key, color.toARGB32()),
      ),
      headingFont: _headingFont,
      bodyFont: _bodyFont,
      pageSize: _pageSize,
      bleed: _bleed,
      safeMargin: _safeMargin,
      output: _output!,
      createdAt: now,
      updatedAt: now,
    );
    await const StudioProjectService().save(project);
    if (!mounted) return;
    Navigator.of(context).pop(project);
  }

  @override
  Widget build(BuildContext context) {
    final my =
        context.watch<AppSettings>().isMyanmar;
    final theme = Theme.of(context);
    final titles = my
        ? const <String>['ပြက္ခဒိန်', 'Theme', 'ပုံစံ']
        : const <String>['Calendar', 'Theme', 'Format'];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          my ? widget.preset.nameMy : widget.preset.nameEn,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: List.generate(3, (i) {
                final done = _visited.contains(i) && i < _step;
                final active = i == _step;
                return Expanded(
                  child: InkWell(
                    onTap: () => _goTo(i),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: active
                                ? theme.colorScheme.primary
                                : done
                                ? theme.colorScheme.primary.withValues(
                                    alpha: 0.65,
                                  )
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.15,
                                  ),
                            child: done
                                ? Icon(
                                    Icons.check,
                                    size: 16,
                                    color: theme.colorScheme.onPrimary,
                                  )
                                : Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: active
                                          ? theme.colorScheme.onPrimary
                                          : theme.colorScheme.onSurface,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            titles[i],
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: active
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: active
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurface.withValues(
                                      alpha: 0.7,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: IndexedStack(
              index: _step,
              children: [
                _CalendarStep(
                  my: my,
                  span: _span,
                  onSpan: (v) => setState(() => _span = v),
                  year: _year,
                  onYear: (v) => setState(() => _year = v),
                  startMonth: _startMonth,
                  onStartMonth: (v) => setState(() => _startMonth = v),
                  weekStart: _weekStart,
                  onWeekStart: (v) => setState(() => _weekStart = v),
                  language: _language,
                  onLanguage: (v) => setState(() => _language = v),
                  showMyanmarDates: _showMyanmarDates,
                  onShowMyanmarDates: (v) =>
                      setState(() => _showMyanmarDates = v),
                  showMoonPhases: _showMoonPhases,
                  onShowMoonPhases: (v) =>
                      setState(() => _showMoonPhases = v),
                  showHolidays: _showHolidays,
                  onShowHolidays: (v) => setState(() => _showHolidays = v),
                  showAstrology: _showAstrology,
                  onShowAstrology: (v) =>
                      setState(() => _showAstrology = v),
                ),
                _ThemeStep(
                  my: my,
                  themeId: _themeId,
                  onThemeId: (v) => setState(() {
                    _themeId = v;
                    if (v != 'custom') _customiseOpen = false;
                  }),
                  customAccent: _customAccent,
                  onCustomAccent: (c) => setState(() {
                    _customAccent = c;
                    _customRoles.clear();
                  }),
                  customRoles: _customRoles,
                  onRoleColor: (key, c) =>
                      setState(() => _customRoles[key] = c),
                  customiseOpen: _customiseOpen,
                  onCustomiseOpen: (v) =>
                      setState(() => _customiseOpen = v),
                  headingFont: _headingFont,
                  onHeadingFont: (v) => setState(() => _headingFont = v),
                  bodyFont: _bodyFont,
                  onBodyFont: (v) => setState(() => _bodyFont = v),
                ),
                _FormatStep(
                  my: my,
                  pageSize: _pageSize,
                  onPageSize: (v) => setState(() => _pageSize = v),
                  bleed: _bleed,
                  onBleed: (v) => setState(() => _bleed = v),
                  safeMargin: _safeMargin,
                  onSafeMargin: (v) => setState(() => _safeMargin = v),
                  output: _output,
                  onOutput: (v) => setState(() => _output = v),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    OutlinedButton(
                      onPressed: () => _goTo(_step - 1),
                      child: Text(my ? 'နောက်သို့' : 'Back'),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _step < 2
                          ? () => _goTo(_step + 1)
                          : (_canCreate ? _create : null),
                      child: Text(
                        _step < 2
                            ? (my ? 'ရှေ့သို့' : 'Next')
                            : (my ? 'Project ဖန်တီးမယ်' : 'Create project'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

Widget _stepScroll(List<Widget> children) {
  return SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

// --------------------------------------------------------------- Step 1

class _CalendarStep extends StatelessWidget {
  final bool my;
  final StudioProjectSpan span;
  final ValueChanged<StudioProjectSpan> onSpan;
  final int year;
  final ValueChanged<int> onYear;
  final int startMonth;
  final ValueChanged<int> onStartMonth;
  final int weekStart;
  final ValueChanged<int> onWeekStart;
  final StudioCalendarLanguage language;
  final ValueChanged<StudioCalendarLanguage> onLanguage;
  final bool showMyanmarDates;
  final ValueChanged<bool> onShowMyanmarDates;
  final bool showMoonPhases;
  final ValueChanged<bool> onShowMoonPhases;
  final bool showHolidays;
  final ValueChanged<bool> onShowHolidays;
  final bool showAstrology;
  final ValueChanged<bool> onShowAstrology;

  const _CalendarStep({
    required this.my,
    required this.span,
    required this.onSpan,
    required this.year,
    required this.onYear,
    required this.startMonth,
    required this.onStartMonth,
    required this.weekStart,
    required this.onWeekStart,
    required this.language,
    required this.onLanguage,
    required this.showMyanmarDates,
    required this.onShowMyanmarDates,
    required this.showMoonPhases,
    required this.onShowMoonPhases,
    required this.showHolidays,
    required this.onShowHolidays,
    required this.showAstrology,
    required this.onShowAstrology,
  });

  @override
  Widget build(BuildContext context) {
    final nowYear = DateTime.now().year;
    return _stepScroll([
      _SectionTitle(my ? 'ပြက္ခဒိန် အမျိုးအစား' : 'Calendar span'),
      SegmentedButton<StudioProjectSpan>(
        segments: [
          ButtonSegment<StudioProjectSpan>(
            value: StudioProjectSpan.oneMonth,
            label: Text(my ? '၁ လ' : 'One month'),
          ),
          ButtonSegment<StudioProjectSpan>(
            value: StudioProjectSpan.twelveMonths,
            label: Text(my ? '၁၂ လ' : 'Twelve months'),
          ),
        ],
        selected: <StudioProjectSpan>{span},
        onSelectionChanged: (s) => onSpan(s.first),
      ),
      _SectionTitle(my ? 'နှစ်' : 'Year'),
      DropdownButtonFormField<int>(
        value: year,
        decoration: const InputDecoration(border: OutlineInputBorder()),
        items: [
          for (int y = nowYear - 1; y <= nowYear + 5; y++)
            DropdownMenuItem<int>(value: y, child: Text('$y')),
        ],
        onChanged: (v) {
          if (v != null) onYear(v);
        },
      ),
      _SectionTitle(my ? 'ဘယ်လက စမလဲ' : 'Starts from'),
      DropdownButtonFormField<int>(
        value: startMonth,
        decoration: const InputDecoration(border: OutlineInputBorder()),
        items: [
          for (int m = 1; m <= 12; m++)
            DropdownMenuItem<int>(
              value: m,
              child: Text(
                my ? _westernMonthsMy[m - 1] : _westernMonthsEn[m - 1],
              ),
            ),
        ],
        onChanged: (v) {
          if (v != null) onStartMonth(v);
        },
      ),
      _SectionTitle(my ? 'အပတ်အစနေ့' : 'Week starts'),
      SegmentedButton<int>(
        segments: [
          ButtonSegment<int>(
            value: 7,
            label: Text(my ? 'တနင်္ဂနွေ' : 'Sunday'),
          ),
          ButtonSegment<int>(
            value: 1,
            label: Text(my ? 'တနင်္လာ' : 'Monday'),
          ),
        ],
        selected: <int>{weekStart},
        onSelectionChanged: (s) => onWeekStart(s.first),
      ),
      _SectionTitle(my ? 'ပြက္ခဒိန်ပေါ်က ဘာသာစကား' : 'Language on the calendar'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: StudioCalendarLanguage.values.map((lang) {
          return ChoiceChip(
            label: Text(calendarLanguageLabelMy(lang)),
            selected: language == lang,
            onSelected: (_) => onLanguage(lang),
          );
        }).toList(),
      ),
      _SectionTitle(my ? 'ရက်တွေ ပြမယ်' : 'Days show'),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(my ? 'မြန်မာရက်' : 'Myanmar dates'),
        value: showMyanmarDates,
        onChanged: onShowMyanmarDates,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(my ? 'လအဆင့်' : 'Moon phases'),
        value: showMoonPhases,
        onChanged: onShowMoonPhases,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(my ? 'အများပြည်သူ ပိတ်ရက်' : 'Public holidays'),
        value: showHolidays,
        onChanged: onShowHolidays,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(my ? 'ဗေဒင် ရက်' : 'Astrology days'),
        value: showAstrology,
        onChanged: onShowAstrology,
      ),
    ]);
  }
}

// --------------------------------------------------------------- Step 2

class _ThemeStep extends StatelessWidget {
  final bool my;
  final String themeId;
  final ValueChanged<String> onThemeId;
  final Color? customAccent;
  final ValueChanged<Color> onCustomAccent;
  final Map<String, Color> customRoles;
  final void Function(String key, Color color) onRoleColor;
  final bool customiseOpen;
  final ValueChanged<bool> onCustomiseOpen;
  final String headingFont;
  final ValueChanged<String> onHeadingFont;
  final String bodyFont;
  final ValueChanged<String> onBodyFont;

  const _ThemeStep({
    required this.my,
    required this.themeId,
    required this.onThemeId,
    required this.customAccent,
    required this.onCustomAccent,
    required this.customRoles,
    required this.onRoleColor,
    required this.customiseOpen,
    required this.onCustomiseOpen,
    required this.headingFont,
    required this.onHeadingFont,
    required this.bodyFont,
    required this.onBodyFont,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final effectiveCustom = customThemeFrom(
      accent: customAccent ?? const Color(0xFFC9A227),
      dark: isDark,
      roles: customRoles.map(
        (key, color) => MapEntry(key, color),
      ),
    );
    return _stepScroll([
      _SectionTitle(my ? 'Theme' : 'Theme'),
      ...paletteIds.map((id) {
        final palette = themeById(id);
        return _ThemeCard(
          name: my ? palette.nameMy : palette.nameEn,
          dots: <Color>[
            palette.primary,
            palette.accent,
            palette.todayColor,
            palette.holidayColor,
          ],
          selected: themeId == id,
          onTap: () => onThemeId(id),
        );
      }),
      _ThemeCard(
        name: my ? 'ကိုယ်ပိုင် အရောင်' : 'Custom colours',
        dots: CustomColoursScreen.accentChoices.take(4).toList(),
        selected: themeId == 'custom',
        onTap: () => onThemeId('custom'),
      ),
      if (themeId == 'custom')
        ExpansionTile(
          title: Text(my ? 'အရောင်များ ပြင်ဆင်ရန်' : 'Customise colours'),
          initiallyExpanded: customiseOpen,
          onExpansionChanged: onCustomiseOpen,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: CustomColoursScreen.accentChoices.map((c) {
                      final selected = customAccent == c;
                      return InkWell(
                        onTap: () => onCustomAccent(c),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(
                                    color: theme.colorScheme.onSurface,
                                    width: 3,
                                  )
                                : null,
                          ),
                          child: selected
                              ? Icon(
                                  Icons.check,
                                  color: textOn(c),
                                  size: 20,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  ...CustomColoursScreen.advancedRoles.map((role) {
                    final key = role.$1;
                    final label = my ? role.$2 : role.$3;
                    final color = CustomColoursScreen.roleColor(
                      effectiveCustom,
                      key,
                    );
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(label),
                      trailing: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.2,
                            ),
                          ),
                        ),
                      ),
                      onTap: () => _pickRoleColor(context, my, key, label),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      _SectionTitle(my ? 'ဖောင့်' : 'Fonts'),
      DropdownButtonFormField<String>(
        value: headingFont,
        decoration: InputDecoration(
          labelText: my ? 'ခေါင်းစဉ် ဖောင့်' : 'Headings font',
          border: const OutlineInputBorder(),
        ),
        items: studioWizardFonts
            .map(
              (f) => DropdownMenuItem<String>(value: f, child: Text(f)),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) onHeadingFont(v);
        },
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: bodyFont,
        decoration: InputDecoration(
          labelText: my ? 'စာသား ဖောင့်' : 'Body font',
          border: const OutlineInputBorder(),
        ),
        items: studioWizardFonts
            .map(
              (f) => DropdownMenuItem<String>(value: f, child: Text(f)),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) onBodyFont(v);
        },
      ),
    ]);
  }

  Future<void> _pickRoleColor(
    BuildContext context,
    bool my,
    String key,
    String label,
  ) async {
    final picked = await showDialog<Color>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label),
        content: SizedBox(
          width: 280,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: CustomColoursScreen.roleChoices.map((c) {
              return InkWell(
                onTap: () => Navigator.of(context).pop(c),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.2),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(my ? 'ပိတ်မယ်' : 'Close'),
          ),
        ],
      ),
    );
    if (picked != null) onRoleColor(key, picked);
  }
}

class _ThemeCard extends StatelessWidget {
  final String name;
  final List<Color> dots;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeCard({
    required this.name,
    required this.dots,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: selected
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surface,
      child: ListTile(
        title: Text(
          name,
          style: TextStyle(
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: dots
              .map(
                (c) => Container(
                  margin: const EdgeInsets.only(left: 4),
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.15,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        onTap: onTap,
      ),
    );
  }
}

// --------------------------------------------------------------- Step 3

class _FormatStep extends StatelessWidget {
  final bool my;
  final StudioWizardPageSize pageSize;
  final ValueChanged<StudioWizardPageSize> onPageSize;
  final bool bleed;
  final ValueChanged<bool> onBleed;
  final int safeMargin;
  final ValueChanged<int> onSafeMargin;
  final StudioOutputFormat? output;
  final ValueChanged<StudioOutputFormat> onOutput;

  const _FormatStep({
    required this.my,
    required this.pageSize,
    required this.onPageSize,
    required this.bleed,
    required this.onBleed,
    required this.safeMargin,
    required this.onSafeMargin,
    required this.output,
    required this.onOutput,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _stepScroll([
      _SectionTitle(my ? 'စာမျက်နှာ အရွယ်အစား' : 'Page size'),
      ...StudioWizardPageSize.values.map(
        (size) => RadioListTile<StudioWizardPageSize>(
          contentPadding: EdgeInsets.zero,
          title: Text(
            my ? wizardPageSizeLabelMy(size) : wizardPageSizeLabelEn(size),
          ),
          subtitle: Text(wizardPageSizeDescMy(size)),
          value: size,
          groupValue: pageSize,
          onChanged: (v) {
            if (v != null) onPageSize(v);
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 4),
        child: Text(
          my
              ? 'စာမျက်နှာ အရွယ်အစား ပြောင်းရင် အစိတ်အပိုင်းတွေက သူ့နေရာမှာ ဆက်ရှိမယ် — ပြောင်းပြီးရင် စာမျက်နှာတွေ ပြန်စစ်ပါ။'
              : 'Changing the page size keeps every element in place — check the pages again after changing it.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(my ? 'Bleed' : 'Bleed'),
        subtitle: Text(
          my
              ? 'ဖြတ်ဖို့ အနားမှာ 3 mm ပိုထည့်မယ်'
              : '3 mm extra edge for trimming',
        ),
        value: bleed,
        onChanged: onBleed,
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(my ? 'Safe margin' : 'Safe margin'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.remove),
              onPressed: safeMargin > 0
                  ? () => onSafeMargin(safeMargin - 1)
                  : null,
            ),
            SizedBox(
              width: 44,
              child: Center(child: Text('$safeMargin%')),
            ),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: safeMargin < 10
                  ? () => onSafeMargin(safeMargin + 1)
                  : null,
            ),
          ],
        ),
      ),
      _SectionTitle(my ? 'ထုတ်မယ့် ပုံစံ' : 'Output'),
      ...StudioOutputFormat.values.map(
        (format) => RadioListTile<StudioOutputFormat>(
          contentPadding: EdgeInsets.zero,
          title: Text(
            my
                ? wizardOutputLabelMy(format)
                : _outputLabelEn(format),
          ),
          subtitle: Text(wizardOutputDescMy(format)),
          value: format,
          groupValue: output,
          onChanged: (v) {
            if (v != null) onOutput(v);
          },
        ),
      ),
      if (output == null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            my
                ? 'Project ဖန်တီးဖို့ ထုတ်မယ့် ပုံစံ တစ်ခုရွေးပါ။'
                : 'Pick an output format to create the project.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ),
    ]);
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
}
