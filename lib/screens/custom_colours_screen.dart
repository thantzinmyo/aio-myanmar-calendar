import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';

/// Custom colours editor (Theme → Custom colours...).
///
/// Pick ONE accent colour and the whole light/dark scheme derives from
/// it (primary, surface, background, today, sabbath, accent text).
/// Advanced roles override single colours; picking a new accent resets
/// them to the accent-derived values. All original AIO design — the
/// accent swatches are the app's own palette choices.
class CustomColoursScreen extends StatelessWidget {
  const CustomColoursScreen({super.key});

  /// Accent choices: the five theme accents first, then the extra
  /// colours users ask for. All opaque ARGB.
  static const List<Color> accentChoices = <Color>[
    Color(0xFFC9A227), // AIO Gold
    Color(0xFFE0115F), // Red
    Color(0xFF42A5F5), // Blue
    Color(0xFF00A86B), // Jade
    Color(0xFF00ACC1), // Thingyan
    Color(0xFF7C5CF6), // Purple
    Color(0xFFFF8C00), // Orange
    Color(0xFFEC407A), // Pink
    Color(0xFF00897B), // Teal
    Color(0xFF8D6E63), // Brown
    Color(0xFF5C6BC0), // Indigo
    Color(0xFF9CCC65), // Lime
  ];

  /// Colours offered for a single role override.
  static const List<Color> roleChoices = <Color>[
    Color(0xFFC9A227),
    Color(0xFFE0115F),
    Color(0xFF42A5F5),
    Color(0xFF00A86B),
    Color(0xFF00ACC1),
    Color(0xFF7C5CF6),
    Color(0xFFFF8C00),
    Color(0xFFEC407A),
    Color(0xFF00897B),
    Color(0xFF8D6E63),
    Color(0xFF5C6BC0),
    Color(0xFF9CCC65),
    Color(0xFFFFFFFF),
    Color(0xFF1A1A1A),
    Color(0xFF757575),
    Color(0xFFBDBDBD),
  ];

  /// Advanced roles: (key, Burmese label, English label).
  static const List<(String, String, String)> advancedRoles =
      <(String, String, String)>[
    ('primary', 'အဓိက', 'Primary'),
    ('onPrimary', 'အဓိကအပေါ်စာ', 'On primary'),
    ('accent', 'ဒုတိယ', 'Secondary'),
    ('onSecondary', 'ဒုတိယအပေါ်စာ', 'On secondary'),
    ('today', 'တတိယ', 'Tertiary'),
    ('onTertiary', 'တတိယအပေါ်စာ', 'On tertiary'),
    ('holiday', 'အမှား', 'Error'),
    ('onError', 'အမှားအပေါ်စာ', 'On error'),
    ('surface', 'မျက်နှာပြင်', 'Surface'),
    ('onSurface', 'မျက်နှာပြင်အပေါ်စာ', 'On surface'),
  ];

  static String hexOf(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  static Color roleColor(CalendarTheme theme, String key) {
    switch (key) {
      case 'primary':
        return theme.primary;
      case 'onPrimary':
        return theme.textOnPrimary;
      case 'accent':
        return theme.accent;
      case 'onSecondary':
        return theme.textOnSecondary;
      case 'today':
        return theme.todayColor;
      case 'onTertiary':
        return theme.textOnTertiary;
      case 'holiday':
        return theme.holidayColor;
      case 'onError':
        return theme.textOnError;
      case 'surface':
        return theme.surface;
      case 'onSurface':
        return theme.onSurface;
      default:
        return theme.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    final theme = settings.currentTheme;
    final customActive =
        paletteOf(settings.themeId) == customPaletteId &&
        settings.customAccent != null;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'Custom colours' : 'Custom colours'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _section(my ? 'အစမ်းကြည့်ရန်' : 'Live preview', [
            _CustomPreview(theme: theme, my: my),
          ]),
          _section(my ? 'အရောင်ရွေးချယ်ရန်' : 'Pick an accent', [
            Text(
              my
                  ? 'အရောင်တစ်ခု ရွေးလိုက်ရင် အလင်း / အမှောင် ပုံစံ တစ်ခုလုံး အဲဒီအရောင်ကနေ ဆင်းသက်လာမည်။ အရောင်အသစ်ရွေးလိုက်ရင် Advanced roles တွေ မူလအတိုင်း ပြန်ဖြစ်သွားမည်။'
                  : 'Pick one accent and the whole light and dark scheme derives from it. Picking a new accent resets the Advanced roles.',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: theme.onSurface.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: accentChoices.map((c) {
                final selected =
                    customActive && settings.customAccent == c.toARGB32();
                return InkWell(
                  onTap: () async {
                    await settings.setCustomAccent(c.toARGB32());
                    await settings.setPalette(customPaletteId);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? theme.onSurface
                            : theme.onSurface.withValues(alpha: 0.2),
                        width: selected ? 3 : 1,
                      ),
                    ),
                    child: selected
                        ? Icon(Icons.check, color: textOn(c), size: 26)
                        : null,
                  ),
                );
              }).toList(),
            ),
            if (!customActive) ...[
              const SizedBox(height: 12),
              Text(
                my
                    ? 'လောလောဆယ် built-in theme တစ်ခုသုံးနေပါသည် — အရောင်ရွေးလိုက်ရင် Custom theme ဖြစ်သွားမည်။'
                    : 'A built-in theme is active — picking a colour switches to the Custom theme.',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: theme.onSurface.withValues(alpha: 0.85),
                ),
              ),
            ],
          ]),
          _section(my ? 'Advanced roles' : 'Advanced roles', [
            if (!customActive)
              Text(
                my
                    ? 'အရောင်အရင်ရွေးပြီးမှ role တစ်ခုချင်းစီကို ပြင်နိုင်ပါသည်။'
                    : 'Pick an accent first, then override individual roles.',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: theme.onSurface.withValues(alpha: 0.85),
                ),
              )
            else ...[
              ...advancedRoles.map(
                (r) => _RoleRow(
                  roleKey: r.$1,
                  labelMy: r.$2,
                  labelEn: r.$3,
                  color: roleColor(theme, r.$1),
                  isOverride: settings.customRoles.containsKey(r.$1),
                  my: my,
                  onTap: () =>
                      _pickRoleColor(context, settings, r.$1, r.$2, my),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: settings.customRoles.isEmpty
                      ? null
                      : () => settings.clearCustomRoles(),
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: Text(
                    my ? 'Roles အားလုံး မူလအတိုင်း ပြန်ထားရန်' : 'Reset all roles',
                  ),
                ),
              ),
            ],
          ]),
        ],
      ),
    );
  }

  Future<void> _pickRoleColor(
    BuildContext context,
    AppSettings settings,
    String roleKey,
    String labelMy,
    bool my,
  ) async {
    final theme = settings.currentTheme;
    final current = roleColor(theme, roleKey);
    final picked = await showDialog<Color>(
      context: context,
      builder: (dialogContext) => GlassAlertDialog(
        title: Text(my ? '$labelMy အရောင်' : '$roleKey colour'),
        content: SizedBox(
          width: double.maxFinite,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: roleChoices.map((c) {
              final selected = c.toARGB32() == current.toARGB32();
              return InkWell(
                onTap: () => Navigator.of(dialogContext).pop(c),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: c,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? theme.onSurface
                          : theme.onSurface.withValues(alpha: 0.2),
                      width: selected ? 3 : 1,
                    ),
                  ),
                  child: selected
                      ? Icon(Icons.check, color: textOn(c), size: 22)
                      : null,
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(my ? 'မလုပ်ပါ' : 'Cancel'),
          ),
        ],
      ),
    );
    if (picked != null) {
      await settings.setCustomRole(roleKey, picked.toARGB32());
    }
  }

  Widget _section(String title, List<Widget> children) => GlassCard(
    margin: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
        ...children,
      ],
    ),
  );
}

/// Live preview of the current (possibly custom) theme: hero strip +
/// sample button, mirroring the Theme screen's preview shapes.
class _CustomPreview extends StatelessWidget {
  final CalendarTheme theme;
  final bool my;

  const _CustomPreview({required this.theme, required this.my});

  @override
  Widget build(BuildContext context) {
    final t = theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: t.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                my ? 'ဒီနေ့' : 'Today',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: t.textOnPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                t.nameMy,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: t.textOnPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: t.accent,
              foregroundColor: t.textOnSecondary,
            ),
            onPressed: () {},
            child: Text(
              my ? 'ယနေ့ကြည့်ရန်' : 'View today',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}

/// One Advanced role row: colour dot + labels + current hex + chevron.
/// A filled dot means this role is overridden; an outline dot means it
/// still derives from the accent.
class _RoleRow extends StatelessWidget {
  final String roleKey;
  final String labelMy;
  final String labelEn;
  final Color color;
  final bool isOverride;
  final bool my;
  final VoidCallback onTap;

  const _RoleRow({
    required this.roleKey,
    required this.labelMy,
    required this.labelEn,
    required this.color,
    required this.isOverride,
    required this.my,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.25),
          ),
        ),
        child: isOverride
            ? Icon(Icons.edit, size: 16, color: textOn(color))
            : null,
      ),
      title: Text(my ? labelMy : labelEn),
      subtitle: Text(CustomColoursScreen.hexOf(color)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
