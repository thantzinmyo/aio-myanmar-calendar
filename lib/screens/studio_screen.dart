import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../services/studio_project_service.dart';
import '../studio/preset_art.dart';
import '../studio/studio_project.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import 'studio_editor_screen.dart';
import 'studio_gallery_screen.dart';

/// Calendar Studio home: the project list. Empty when the user has no
/// projects yet (empty state + Browse presets / Import), otherwise the
/// saved projects with a Browse / Import row on top. Tapping a project
/// opens it in the editor; Browse presets runs the gallery → detail →
/// wizard flow and opens the project it creates.
class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  List<StudioProject>? _projects;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final projects = await const StudioProjectService().loadAll();
    if (!mounted) return;
    setState(() => _projects = projects);
  }

  Future<void> _openGallery() async {
    final project = await Navigator.of(context).push<StudioProject>(
      MaterialPageRoute<StudioProject>(
        builder: (_) => const StudioGalleryScreen(),
      ),
    );
    if (project == null || !mounted) return;
    await _load();
    if (!mounted) return;
    await _openEditor(project);
  }

  Future<void> _openEditor(StudioProject project) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => StudioEditorScreen(project: project),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _import() async {
    final my = context.read<AppSettings>().isMyanmar;
    try {
      final project = await const StudioProjectService().importFromFile();
      if (project == null || !mounted) return; // user cancelled
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            my ? 'Project ထည့်သွင်းပြီးပါပြီ' : 'Project imported',
          ),
        ),
      );
    } on StudioProjectException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(StudioProject project) async {
    await const StudioProjectService().delete(project.id);
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    final projects = _projects;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'Calendar Studio' : 'Calendar Studio'),
      ),
      body: projects == null
          ? const GlassLoading()
          : projects.isEmpty
          ? _EmptyState(onBrowse: _openGallery, onImport: _import, my: my)
          : _ProjectList(
              projects: projects,
              my: my,
              onBrowse: _openGallery,
              onImport: _import,
              onOpen: _openEditor,
              onDelete: _delete,
            ),
    );
  }
}

/// Empty state: fanned mini-calendar art, "design your first calendar"
/// title, a "pick a preset" explainer, Browse presets + Import buttons.
class _EmptyState extends StatelessWidget {
  final VoidCallback onBrowse;
  final VoidCallback onImport;
  final bool my;

  const _EmptyState({
    required this.onBrowse,
    required this.onImport,
    required this.my,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Column(
        children: [
          SizedBox(
            height: 170,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _FanCard(
                  art: PresetArtKind.pagoda,
                  primary: const Color(0xFF8D6E63),
                  accent: const Color(0xFFC9A227),
                  background: const Color(0xFF2B2118),
                  angle: -0.14,
                ),
                _FanCard(
                  art: PresetArtKind.lacquer,
                  primary: const Color(0xFFC9A227),
                  accent: const Color(0xFFE0115F),
                  background: const Color(0xFF1A1A1A),
                  angle: 0,
                ),
                _FanCard(
                  art: PresetArtKind.jadeHills,
                  primary: const Color(0xFF00A86B),
                  accent: const Color(0xFFC9A227),
                  background: const Color(0xFF0E2A1E),
                  angle: 0.14,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            my
                ? 'ပထမဆုံး ပြက္ခဒိန် ဒီဇိုင်းဆွဲပါ'
                : 'Design your first calendar',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            my
                ? 'Preset တစ်ခုရွေးပါ — မြန်မာရက်၊ လအဆင့်၊ ပိတ်ရက်တွေ အသင့်ပါပြီးသား။'
                : 'Pick a preset — Myanmar dates, moon phases and holidays are already in.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onBrowse,
            icon: const Icon(Icons.grid_view),
            label: Text(my ? 'Preset များ ကြည့်ရန်' : 'Browse presets'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onImport,
            icon: const Icon(Icons.file_upload_outlined),
            label: Text(
              my ? 'Project ဖိုင်ထည့်သွင်းရန်' : 'Import a project file',
            ),
          ),
        ],
      ),
    );
  }
}

class _FanCard extends StatelessWidget {
  final PresetArtKind art;
  final Color primary;
  final Color accent;
  final Color background;
  final double angle;

  const _FanCard({
    required this.art,
    required this.primary,
    required this.accent,
    required this.background,
    required this.angle,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 104,
        height: 150,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: PresetCover(
            art: art,
            primary: primary,
            accent: accent,
            background: background,
          ),
        ),
      ),
    );
  }
}

class _ProjectList extends StatelessWidget {
  final List<StudioProject> projects;
  final bool my;
  final VoidCallback onBrowse;
  final VoidCallback onImport;
  final ValueChanged<StudioProject> onOpen;
  final ValueChanged<StudioProject> onDelete;

  const _ProjectList({
    required this.projects,
    required this.my,
    required this.onBrowse,
    required this.onImport,
    required this.onOpen,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onBrowse,
                icon: const Icon(Icons.grid_view, size: 18),
                label: Text(my ? 'Preset များ ကြည့်ရန်' : 'Browse presets'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.file_upload_outlined, size: 18),
                label: Text(
                  my ? 'Project ဖိုင်ထည့်ရန်' : 'Import a project file',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...projects.map((project) {
          final preset = project.preset;
          final primary = Color(preset.primaryColor);
          final accent = Color(preset.accentColor);
          final background = Color(preset.backgroundColor);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onOpen(project),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 64,
                    width: double.infinity,
                    child: PresetCover(
                      art: preset.art,
                      primary: primary,
                      accent: accent,
                      background: background,
                    ),
                  ),
                  ListTile(
                    title: Text(
                      my ? project.displayNameMy : project.displayNameEn,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      my
                          ? '${preset.sizeDisplayMy} | ${project.year} | ${project.spanLabelMy}'
                          : '${preset.sizeDisplayEn} | ${project.year} | ${project.span == StudioProjectSpan.twelveMonths ? '12 months' : '1 month'}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: my ? 'ဖျက်မယ်' : 'Delete',
                      onPressed: () => onDelete(project),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Text(
                      my
                          ? 'ထုတ်မယ့် ပုံစံ: ${wizardOutputLabelMy(project.output)}'
                          : 'Output: ${_outputLabelEn(project.output)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.65,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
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
}
