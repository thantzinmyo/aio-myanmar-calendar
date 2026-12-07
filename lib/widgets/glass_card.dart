import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../themes/app_themes.dart';

/// Frosted-glass surface — the app's design language on every palette.
///
/// [GlassCard] renders a real frosted-glass card (translucent theme
/// surface + backdrop blur + soft shadow + large radius + pale
/// gold-tinted border), and falls back to a plain [Card] only for a
/// theme that opts out with [CalendarTheme.isGlass] false — none of
/// the five palettes does (2026-12-07).
///
/// Use [GlassCard] for every card/row/container in every screen so the
/// glass look is in all the details, not just the Home hero:
/// Home hero + month grid + legend + promo banner, Day Detail cards,
/// Holiday/Event/Note/Merit/Good-days rows, Studio tiles, Converter
/// sections, Settings sections, About rows, Views tiles.
///
/// Small tiles that cannot host a full [GlassCard] (month-grid day cells,
/// Myanmar-month fortnight cells, Studio template tiles) use
/// [glassDecoration] instead — same translucent surface + radius + border.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final Color? borderColor;
  final double borderRadius;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.color,
    this.borderColor,
    this.borderRadius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    if (!theme.isGlass || !settings.useGlass) {
      return Card(
        margin: margin,
        color: color,
        child: Padding(padding: padding, child: child),
      );
    }
    // Frosted glass: blur what is behind, translucent theme surface,
    // soft border + shadow, large corners, theme accent border tint.
    // Contrast pass (2026-12-02): gradient alphas raised 0.68/0.45 ->
    // 0.88/0.75 and border 0.45 -> 0.75 — the old wash-out let the page
    // show through so strongly that text on glass looked faded.
    final surface = color ?? theme.surface;
    final border = borderColor ?? theme.accent;
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                surface.withValues(alpha: 0.88),
                surface.withValues(alpha: 0.75),
              ],
            ),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: border.withValues(alpha: 0.75),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          // Transparent Material inside the decoration so ListTile ink
          // splashes (and other Material widgets) render on the glass.
          child: Material(
            color: Colors.transparent,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
    if (margin == EdgeInsets.zero) return card;
    return Padding(padding: margin, child: card);
  }
}

/// Glass decoration for small cells that cannot host a full [GlassCard]:
/// month-grid day cells, Myanmar-month fortnight cells, Studio template
/// tiles. Same translucent surface + radius + border; plain solid fill
/// for non-glass themes.
BoxDecoration glassDecoration(
  BuildContext context, {
  Color? color,
  double radius = 16,
  Color? borderColor,
  double borderWidth = 1,
}) {
  final settings = context.read<AppSettings>();
  final theme = settings.currentTheme;
  if (!theme.isGlass || !settings.useGlass) {
    return BoxDecoration(
      color: color ?? Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(radius),
      border: borderColor == null
          ? null
          : Border.all(color: borderColor, width: borderWidth),
    );
  }
  // Contrast pass: cell fill 0.55 -> 0.78 and border 0.45 -> 0.75 so
  // text on small glass tiles stays crisp.
  return BoxDecoration(
    color: (color ?? theme.surface).withValues(alpha: 0.78),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: (borderColor ?? theme.accent)
          .withValues(alpha: 0.75),
      width: borderWidth,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.06),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

/// A dialog with a frosted-glass surface (glass is the design
/// language on every palette) or a plain dialog surface for a theme
/// that opts out. Drop-in replacement for [AlertDialog] with
/// the same [title]/[content]/[actions] slots.
class GlassAlertDialog extends StatelessWidget {
  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;

  const GlassAlertDialog({super.key, this.title, this.content, this.actions});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          DefaultTextStyle.merge(
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            child: title!,
          ),
          const SizedBox(height: 12),
        ],
        // Flexible so long form content (event/note/merit editors)
        // scrolls inside the dialog instead of overflowing it.
        if (content != null) Flexible(child: content!),
        if (actions != null && actions!.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              for (var i = 0; i < actions!.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                actions![i],
              ],
            ],
          ),
        ],
      ],
    );
    if (!theme.isGlass || !settings.useGlass) {
      return AlertDialog(title: title, content: content, actions: actions);
    }
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: GlassCard(child: body),
    );
  }
}

/// Shows a [GlassAlertDialog] like [showDialog], with a translucent
/// barrier so the frosted surface reads over the dimmed screen.
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  Widget? title,
  Widget? content,
  List<Widget>? actions,
}) {
  return showDialog<T>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    builder: (ctx) => GlassAlertDialog(
      title: title,
      content: content,
      actions: actions,
    ),
  );
}

/// Empty state: a glass card with an icon and centred text.
class GlassEmptyState extends StatelessWidget {
  final IconData icon;
  final String text;

  const GlassEmptyState({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassCard(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 40, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

/// Loading state: a glass pill around a spinner.
class GlassLoading extends StatelessWidget {
  const GlassLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: GlassCard(
        padding: EdgeInsets.all(24),
        child: CircularProgressIndicator(),
      ),
    );
  }
}
