/// Original preset cover art for Calendar Studio, drawn with Flutter
/// CustomPaint — no copied artwork, no stock images, no reference
/// screenshots. Each preset wears one of twelve Myanmar-inspired
/// motifs (pagoda, lacquer waves, jade hills, lotus, temple roof,
/// moon phases, heritage band, lantern, clouds, stars, sunburst,
/// palm leaf), painted in the preset's own primary / accent colours
/// on its background. A motif is deliberately simple geometry —
/// it must read at gallery-tile size as well as on a full cover.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The twelve original cover motifs.
enum PresetArtKind {
  pagoda,
  lacquer,
  jadeHills,
  lotus,
  templeRoof,
  moonPhases,
  patternBand,
  lantern,
  clouds,
  stars,
  sunburst,
  leaf,
}

/// A cover painted in [primary] / [accent] on [background].
/// Sizes itself to its parent (use inside a SizedBox / Expanded).
class PresetCover extends StatelessWidget {
  final PresetArtKind art;
  final Color primary;
  final Color accent;
  final Color background;
  final Widget? child;

  const PresetCover({
    super.key,
    required this.art,
    required this.primary,
    required this.accent,
    required this.background,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      child: CustomPaint(
        painter: _PresetArtPainter(
          art: art,
          primary: primary,
          accent: accent,
          background: background,
        ),
        child: child,
      ),
    );
  }
}

class _PresetArtPainter extends CustomPainter {
  final PresetArtKind art;
  final Color primary;
  final Color accent;
  final Color background;

  _PresetArtPainter({
    required this.art,
    required this.primary,
    required this.accent,
    required this.background,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final primaryPaint = Paint()..color = primary;
    final accentPaint = Paint()..color = accent;
    final softPrimary = Paint()..color = primary.withValues(alpha: 0.35);
    final softAccent = Paint()..color = accent.withValues(alpha: 0.45);
    switch (art) {
      case PresetArtKind.pagoda:
        _pagoda(canvas, w, h, primaryPaint, accentPaint, softAccent);
      case PresetArtKind.lacquer:
        _lacquer(canvas, w, h, primaryPaint, softPrimary, accentPaint);
      case PresetArtKind.jadeHills:
        _jadeHills(canvas, w, h, primaryPaint, accentPaint, softPrimary);
      case PresetArtKind.lotus:
        _lotus(canvas, w, h, primaryPaint, accentPaint);
      case PresetArtKind.templeRoof:
        _templeRoof(canvas, w, h, primaryPaint, accentPaint);
      case PresetArtKind.moonPhases:
        _moonPhases(canvas, w, h, primaryPaint, accentPaint, softAccent);
      case PresetArtKind.patternBand:
        _patternBand(canvas, w, h, primaryPaint, accentPaint);
      case PresetArtKind.lantern:
        _lantern(canvas, w, h, primaryPaint, accentPaint);
      case PresetArtKind.clouds:
        _clouds(canvas, w, h, primaryPaint, softPrimary, accentPaint);
      case PresetArtKind.stars:
        _stars(canvas, w, h, primaryPaint, accentPaint);
      case PresetArtKind.sunburst:
        _sunburst(canvas, w, h, primaryPaint, accentPaint);
      case PresetArtKind.leaf:
        _leaf(canvas, w, h, primaryPaint, accentPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PresetArtPainter old) =>
      old.art != art ||
      old.primary != primary ||
      old.accent != accent ||
      old.background != background;

  /// Tiered stupa silhouette with a sun disc behind the spire.
  void _pagoda(Canvas c, double w, double h, Paint p, Paint a, Paint soft) {
    c.drawCircle(Offset(w * 0.72, h * 0.30), h * 0.22, soft);
    final cx = w * 0.5;
    // Base platform.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.86), width: w * 0.72, height: h * 0.10),
        const Radius.circular(2),
      ),
      p,
    );
    // Three tapering tiers.
    for (var i = 0; i < 3; i++) {
      final tierW = w * (0.58 - i * 0.13);
      final tierY = h * (0.78 - i * 0.12);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, tierY), width: tierW, height: h * 0.09),
          const Radius.circular(2),
        ),
        p,
      );
    }
    // Dome + spire + finial.
    c.drawCircle(Offset(cx, h * 0.36), w * 0.09, p);
    final spire = Path()
      ..moveTo(cx - w * 0.05, h * 0.34)
      ..lineTo(cx, h * 0.06)
      ..lineTo(cx + w * 0.05, h * 0.34)
      ..close();
    c.drawPath(spire, a);
    c.drawCircle(Offset(cx, h * 0.05), w * 0.02, a);
  }

  /// Three flowing lacquerware wave bands.
  void _lacquer(Canvas c, double w, double h, Paint p, Paint soft, Paint a) {
    for (var i = 0; i < 3; i++) {
      final y = h * (0.28 + i * 0.22);
      final paint = i == 1 ? a : (i == 0 ? p : soft);
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= w; x += w / 24) {
        path.lineTo(x, y + math.sin(x / w * math.pi * 2 + i) * h * 0.07);
      }
      path.lineTo(w, y + h * 0.16);
      path.lineTo(0, y + h * 0.16);
      path.close();
      c.drawPath(path, paint);
    }
  }

  /// Layered jade hills with a rising sun.
  void _jadeHills(Canvas c, double w, double h, Paint p, Paint a, Paint soft) {
    c.drawCircle(Offset(w * 0.76, h * 0.26), h * 0.14, a);
    final back = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.25, h * 0.30, w * 0.55, h * 0.58)
      ..quadraticBezierTo(w * 0.8, h * 0.78, w, h * 0.52)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    c.drawPath(back, soft);
    final front = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.3, h * 0.52, w * 0.6, h * 0.74)
      ..quadraticBezierTo(w * 0.85, h * 0.90, w, h * 0.72)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    c.drawPath(front, p);
  }

  /// A lotus: five petals over a water line.
  void _lotus(Canvas c, double w, double h, Paint p, Paint a) {
    final cx = w * 0.5;
    final cy = h * 0.58;
    for (var i = -2; i <= 2; i++) {
      final angle = i * 0.5;
      c.save();
      c.translate(cx, cy);
      c.rotate(angle);
      c.drawOval(
        Rect.fromCenter(center: Offset(0, -h * 0.16), width: w * 0.16, height: h * 0.34),
        i == 0 ? a : p,
      );
      c.restore();
    }
    c.drawCircle(Offset(cx, cy - h * 0.05), w * 0.05, a);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.86), width: w * 0.8, height: h * 0.05),
        const Radius.circular(4),
      ),
      p,
    );
  }

  /// Three stacked temple-roof tiers with upturned eaves.
  void _templeRoof(Canvas c, double w, double h, Paint p, Paint a) {
    final cx = w * 0.5;
    for (var i = 0; i < 3; i++) {
      final tierW = w * (0.86 - i * 0.18);
      final y = h * (0.30 + i * 0.20);
      final path = Path()
        ..moveTo(cx - tierW / 2, y)
        ..quadraticBezierTo(cx - tierW / 4, y - h * 0.06, cx, y - h * 0.02)
        ..quadraticBezierTo(cx + tierW / 4, y - h * 0.06, cx + tierW / 2, y)
        ..lineTo(cx + tierW / 2 - w * 0.04, y + h * 0.07)
        ..lineTo(cx - tierW / 2 + w * 0.04, y + h * 0.07)
        ..close();
      c.drawPath(path, i == 1 ? a : p);
    }
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.88), width: w * 0.5, height: h * 0.07),
        const Radius.circular(2),
      ),
      p,
    );
  }

  /// Five moon discs, waxing to full and back.
  void _moonPhases(Canvas c, double w, double h, Paint p, Paint a, Paint soft) {
    final cy = h * 0.5;
    final fills = <double>[0.25, 0.6, 1.0, 0.6, 0.25];
    for (var i = 0; i < 5; i++) {
      final cx = w * (0.14 + i * 0.18);
      final r = h * 0.16;
      c.drawCircle(Offset(cx, cy), r, soft);
      final phase = Path()
        ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
      c.save();
      c.clipPath(phase);
      c.drawRect(
        Rect.fromLTWH(cx - r, cy - r, r * 2 * fills[i], r * 2),
        i == 2 ? a : p,
      );
      c.restore();
    }
  }

  /// A heritage diamond-and-zigzag band across the middle.
  void _patternBand(Canvas c, double w, double h, Paint p, Paint a) {
    final bandY = h * 0.42;
    final bandH = h * 0.16;
    c.drawRect(Rect.fromLTWH(0, bandY, w, bandH), p);
    final step = w / 8;
    for (var i = 0; i < 8; i++) {
      final cx = step * (i + 0.5);
      final diamond = Path()
        ..moveTo(cx, bandY + 4)
        ..lineTo(cx + step * 0.32, bandY + bandH / 2)
        ..lineTo(cx, bandY + bandH - 4)
        ..lineTo(cx - step * 0.32, bandY + bandH / 2)
        ..close();
      c.drawPath(diamond, i.isEven ? a : Paint()..color = primary.withValues(alpha: 0.4));
    }
    final zig = Path()..moveTo(0, h * 0.78);
    for (var i = 0; i <= 8; i++) {
      zig.lineTo(step * i, h * (i.isEven ? 0.72 : 0.84));
    }
    c.drawPath(zig, a);
  }

  /// Three hanging round lanterns with tassels.
  void _lantern(Canvas c, double w, double h, Paint p, Paint a) {
    c.drawLine(Offset(0, h * 0.12), Offset(w, h * 0.12), p..strokeWidth = 2);
    final xs = <double>[0.22, 0.5, 0.78];
    final rs = <double>[0.16, 0.20, 0.16];
    for (var i = 0; i < 3; i++) {
      final cx = w * xs[i];
      final r = h * rs[i];
      final cy = h * 0.42;
      c.drawLine(Offset(cx, h * 0.12), Offset(cx, cy - r), p..strokeWidth = 2);
      c.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: r * 1.7, height: r * 2),
        i == 1 ? a : p,
      );
      for (var k = -1; k <= 1; k++) {
        c.drawLine(
          Offset(cx + k * r * 0.3, cy + r),
          Offset(cx + k * r * 0.3, cy + r + h * 0.12),
          (i == 1 ? a : p)..strokeWidth = 2,
        );
      }
    }
  }

  /// Soft drifting cloud clusters.
  void _clouds(Canvas c, double w, double h, Paint p, Paint soft, Paint a) {
    void cloud(double cx, double cy, double s, Paint paint) {
      c.drawCircle(Offset(cx, cy), s, paint);
      c.drawCircle(Offset(cx - s * 0.9, cy + s * 0.25), s * 0.7, paint);
      c.drawCircle(Offset(cx + s * 0.9, cy + s * 0.25), s * 0.75, paint);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + s * 0.35), width: s * 3.4, height: s * 0.9),
          Radius.circular(s * 0.45),
        ),
        paint,
      );
    }

    cloud(w * 0.26, h * 0.30, h * 0.13, soft);
    cloud(w * 0.74, h * 0.52, h * 0.16, p);
    cloud(w * 0.5, h * 0.76, h * 0.11, a);
  }

  /// A crescent moon and scattered four-point stars.
  void _stars(Canvas c, double w, double h, Paint p, Paint a) {
    void star(double cx, double cy, double r, Paint paint) {
      final path = Path()
        ..moveTo(cx, cy - r)
        ..quadraticBezierTo(cx, cy, cx + r, cy)
        ..quadraticBezierTo(cx, cy, cx, cy + r)
        ..quadraticBezierTo(cx, cy, cx - r, cy)
        ..quadraticBezierTo(cx, cy, cx, cy - r);
      c.drawPath(path, paint);
    }

    // Crescent: an accent disc with a bite taken out of it
    // (even-odd path, so the background shows through the bite).
    final crescent = Path()
      ..addOval(Rect.fromCircle(center: Offset(w * 0.72, h * 0.28), radius: h * 0.16))
      ..addOval(Rect.fromCircle(center: Offset(w * 0.72 + h * 0.07, h * 0.24), radius: h * 0.14))
      ..fillType = PathFillType.evenOdd;
    c.drawPath(crescent, a);
    final spots = <(double, double, double, Paint)>[
      (0.18, 0.22, 0.05, p),
      (0.38, 0.38, 0.035, a),
      (0.58, 0.18, 0.04, p),
      (0.86, 0.55, 0.045, a),
      (0.30, 0.62, 0.04, p),
      (0.62, 0.68, 0.03, a),
      (0.14, 0.78, 0.035, a),
      (0.82, 0.80, 0.04, p),
    ];
    for (final (fx, fy, fr, paint) in spots) {
      star(w * fx, h * fy, h * fr, paint);
    }
  }

  /// Sun rays bursting from a corner sun.
  void _sunburst(Canvas c, double w, double h, Paint p, Paint a) {
    final cx = w * 0.82;
    final cy = h * 0.18;
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final x2 = cx + math.cos(angle) * w * 0.55;
      final y2 = cy + math.sin(angle) * h * 0.55;
      final x3 = cx + math.cos(angle + 0.18) * w * 0.55;
      final y3 = cy + math.sin(angle + 0.18) * h * 0.55;
      final ray = Path()
        ..moveTo(cx, cy)
        ..lineTo(x2, y2)
        ..lineTo(x3, y3)
        ..close();
      c.drawPath(ray, i.isEven ? p : a);
    }
    c.drawCircle(Offset(cx, cy), h * 0.12, a);
  }

  /// Palm fronds arcing from the lower corners.
  void _leaf(Canvas c, double w, double h, Paint p, Paint a) {
    void frond(double x0, double y0, double bend, Paint paint) {
      final stem = Path()..moveTo(x0, y0);
      stem.quadraticBezierTo(x0 + w * bend, y0 - h * 0.45, x0 + w * bend * 1.6, y0 - h * 0.62);
      c.drawPath(stem, paint..strokeWidth = 3);
      for (var i = 1; i <= 6; i++) {
        final t = i / 7;
        final lx = x0 + w * bend * 1.6 * t;
        final ly = y0 - h * 0.62 * t * t - h * 0.1 * t;
        final leaf = Path()
          ..moveTo(lx, ly)
          ..quadraticBezierTo(lx + w * 0.10, ly - h * 0.10, lx + w * 0.16, ly - h * 0.02)
          ..quadraticBezierTo(lx + w * 0.08, ly + h * 0.04, lx, ly)
          ..close();
        c.drawPath(leaf, paint);
      }
    }

    frond(0, h, 0.5, p);
    frond(w, h, -0.5, a);
  }
}
