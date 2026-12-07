import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../studio/preset_art.dart';
import '../studio/studio_project.dart';
import '../studio/studio_templates.dart';
import '../utils/date_utils.dart';
import 'studio_wizard_screen.dart';

/// Western month names in Burmese (local copy; the wizard keeps its own).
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

/// Weekday header, Monday first, matching [MonthGrid].
const List<String> _weekdaysMy = <String>[
  'လာ',
  'ဂါ',
  'ဟူး',
  'တေး',
  'ကြာ',
  'နေ',
  'နွေ',
];

/// Preset detail sheet: preview carousel, preset name, size | pages,
/// Fonts, Pages, and [Use preset] which opens the setup wizard.
///
/// Returns the created [StudioProject] when the wizard finishes, or null
/// when the sheet is dismissed.
Future<StudioProject?> showStudioPresetDetail(
  BuildContext context,
  StudioPreset preset,
) {
  return showModalBottomSheet<StudioProject>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => _StudioPresetDetailSheet(
        preset: preset,
        scrollController: scrollController,
      ),
    ),
  );
}

class _StudioPresetDetailSheet extends StatefulWidget {
  final StudioPreset preset;
  final ScrollController scrollController;

  const _StudioPresetDetailSheet({
    required this.preset,
    required this.scrollController,
  });

  @override
  State<_StudioPresetDetailSheet> createState() =>
      _StudioPresetDetailSheetState();
}

class _StudioPresetDetailSheetState extends State<_StudioPresetDetailSheet> {
  final PageController _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preset = widget.preset;
    final my =
        context.watch<AppSettings>().isMyanmar;
    final theme = Theme.of(context);
    final year = DateTime.now().year;
    final primary = Color(preset.primaryColor);
    final accent = Color(preset.accentColor);
    final background = Color(preset.backgroundColor);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        controller: widget.scrollController,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Preview carousel: cover, January, February.
              SizedBox(
                height: 300,
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    _CoverPage(
                      preset: preset,
                      primary: primary,
                      accent: accent,
                      background: background,
                      year: year,
                    ),
                    _MiniMonthPage(
                      preset: preset,
                      year: year,
                      month: 1,
                      primary: primary,
                      accent: accent,
                      background: background,
                    ),
                    _MiniMonthPage(
                      preset: preset,
                      year: year,
                      month: 2,
                      primary: primary,
                      accent: accent,
                      background: background,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  3,
                  (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _page == i ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _page == i
                          ? primary
                          : theme.colorScheme.onSurface.withValues(
                              alpha: 0.25,
                            ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                my ? preset.nameMy : preset.nameEn,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                my ? preset.sizeDisplayMy : preset.sizeDisplayEn,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                my ? preset.moodLabelMy : preset.mood.name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 16),
              _InfoRow(
                label: my ? 'ဖောင့်' : 'Fonts',
                value: 'Padauk | Pyidaungsu',
              ),
              const SizedBox(height: 8),
              _InfoRow(
                label: my ? 'စာမျက်နှာများ' : 'Pages',
                value: preset.pages == 1
                    ? (my ? 'တစ်မျက်နှာ' : '1 page')
                    : (my
                          ? 'တစ်လလျှင် တစ်မျက်နှာ'
                          : 'One page per month'),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  final project =
                      await Navigator.of(context).push<StudioProject>(
                        MaterialPageRoute<StudioProject>(
                          builder: (_) => StudioWizardScreen(preset: preset),
                        ),
                      );
                  if (!context.mounted) return;
                  if (project != null) Navigator.of(context).pop(project);
                },
                child: Text(my ? 'ဒီ Preset ကို သုံးမယ်' : 'Use preset'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
        Expanded(
          child: Text(value, style: theme.textTheme.bodyMedium),
        ),
      ],
    );
  }
}

class _CoverPage extends StatelessWidget {
  final StudioPreset preset;
  final Color primary;
  final Color accent;
  final Color background;
  final int year;

  const _CoverPage({
    required this.preset,
    required this.primary,
    required this.accent,
    required this.background,
    required this.year,
  });

  @override
  Widget build(BuildContext context) {
    final my =
        context.watch<AppSettings>().isMyanmar;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: PresetCover(
        art: preset.art,
        primary: primary,
        accent: accent,
        background: background,
        child: Container(
          alignment: Alignment.bottomLeft,
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                my ? preset.nameMy : preset.nameEn,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(blurRadius: 6, color: Colors.black54),
                  ],
                ),
              ),
              Text(
                '$year',
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  shadows: [
                    Shadow(blurRadius: 6, color: Colors.black54),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One mini month page: art header band + Burmese month name + weekday
/// header + day numbers (Monday start, matching the app default).
class _MiniMonthPage extends StatelessWidget {
  final StudioPreset preset;
  final int year;
  final int month;
  final Color primary;
  final Color accent;
  final Color background;

  const _MiniMonthPage({
    required this.preset,
    required this.year,
    required this.month,
    required this.primary,
    required this.accent,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    final my =
        context.watch<AppSettings>().isMyanmar;
    final days = daysInMonthGrid(year, month, weekStart: DateTime.monday);
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: theme.colorScheme.surface,
        child: Column(
          children: [
            SizedBox(
              height: 84,
              width: double.infinity,
              child: PresetCover(
                art: preset.art,
                primary: primary,
                accent: accent,
                background: background,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                children: [
                  Text(
                    my
                        ? '${_westernMonthsMy[month - 1]} $year'
                        : '${_MonthNamesEn[month - 1]} $year',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: _weekdaysMy
                    .map(
                      (d) => Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        childAspectRatio: 1.6,
                      ),
                  itemCount: days.length,
                  itemBuilder: (context, i) {
                    final d = days[i];
                    final inMonth = d.month == month;
                    return Center(
                      child: Text(
                        '${d.day}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: inMonth
                              ? theme.colorScheme.onSurface
                              : theme.colorScheme.onSurface.withValues(
                                  alpha: 0.3,
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const List<String> _MonthNamesEn = <String>[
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
