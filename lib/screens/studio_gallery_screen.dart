/// "Choose a preset" gallery (Calendar Studio → Browse presets).
///
/// The reference app's preset gallery, rebuilt with our own original
/// designs: size + mood filter chips, a count badge, and a grid of
/// preset cards — each card wears its own redrawn cover art
/// (see lib/studio/preset_art.dart). Tapping a card opens the preset
/// detail sheet; [Use preset] there opens the set-up wizard.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../studio/preset_art.dart';
import '../studio/studio_project.dart';
import '../studio/studio_templates.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import 'studio_preset_detail.dart';

/// Result of the gallery flow: the project created in the wizard,
/// or null when the user backs out.
class StudioGalleryScreen extends StatefulWidget {
  const StudioGalleryScreen({super.key});

  @override
  State<StudioGalleryScreen> createState() => _StudioGalleryScreenState();
}

class _StudioGalleryScreenState extends State<StudioGalleryScreen> {
  StudioPresetSize? _sizeFilter;
  StudioPresetMood? _moodFilter;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    final presets =
        studioPresetsFiltered(size: _sizeFilter, mood: _moodFilter);
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'Preset ရွေးပါ' : 'Choose a preset'),
        actions: [
          IconButton(
            icon: const Icon(Icons.folder_open),
            tooltip: my ? 'ကျွန်တော့် project များ' : 'My projects',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                Text(
                  my ? 'Preset gallery' : 'Preset gallery',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _FilterChip(
                  label: my ? 'အားလုံး' : 'All',
                  selected: _sizeFilter == null,
                  onTap: () => setState(() => _sizeFilter = null),
                ),
                ...StudioPresetSize.values.map(
                  (s) => _FilterChip(
                    label: _sizeLabel(s, my),
                    selected: _sizeFilter == s,
                    onTap: () => setState(() => _sizeFilter = s),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _FilterChip(
                  label: my ? 'အားလုံး' : 'All',
                  selected: _moodFilter == null,
                  onTap: () => setState(() => _moodFilter = null),
                ),
                ...StudioPresetMood.values.map(
                  (m) => _FilterChip(
                    label: _moodLabel(m, my),
                    selected: _moodFilter == m,
                    onTap: () => setState(() => _moodFilter = m),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: presets.isEmpty
                ? Center(
                    child: Text(
                      my
                          ? 'ဒီအမျိုးအစားမှာ preset မရှိပါ'
                          : 'No presets in this filter',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: theme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.82,
                    ),
                    itemCount: presets.length,
                    itemBuilder: (_, i) => _PresetCard(
                      preset: presets[i],
                      my: my,
                      onTap: () => _openDetail(presets[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDetail(StudioPreset preset) async {
    final project = await showStudioPresetDetail(context, preset);
    if (project != null && mounted) {
      Navigator.of(context).pop<StudioProject>(project);
    }
  }

  String _sizeLabel(StudioPresetSize s, bool my) {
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

  String _moodLabel(StudioPresetMood m, bool my) {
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

class _PresetCard extends StatelessWidget {
  final StudioPreset preset;
  final bool my;
  final VoidCallback onTap;

  const _PresetCard({
    required this.preset,
    required this.my,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppSettings>().currentTheme;
    final bg = Color(preset.backgroundColor);
    final onBg = textOn(bg);
    final card = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
            child: PresetCover(
              art: preset.art,
              primary: Color(preset.primaryColor),
              accent: Color(preset.accentColor),
              background: bg,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
          child: Text(
            my ? preset.nameMy : preset.nameEn,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: Text(
            '${preset.sizeLabelMy} | ${preset.moodLabelMy}',
            style: TextStyle(
              fontSize: 11,
              color: onBg.withValues(alpha: 0.75),
            ),
          ),
        ),
      ],
    );
    // The tile keeps the preset's own background for the text rows
    // too, so the whole card reads as one cover.
    final decorated = Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.onSurface.withValues(alpha: 0.2),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: onBg),
          child: card,
        ),
      ),
    );
    if (theme.isGlass && context.watch<AppSettings>().useGlass) {
      return GestureDetector(
        onTap: onTap,
        child: GlassCard(padding: EdgeInsets.zero, child: decorated),
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: decorated,
      ),
    );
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
