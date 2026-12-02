import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/geometry.dart';
import '../data/models.dart';
import '../theme.dart';

/// Boje sorti na šemi, po redosledu sorti u vinogradu.
const varietyPalette = [
  Color(0xFF7F9D1F),
  Color(0xFFC47F17),
  Color(0xFF6B4FA0),
  Color(0xFF2F7F9E),
  Color(0xFFB0476A),
  Color(0xFF8A6D3B),
];
const noVarietyColor = Color(0xFFA9A49A);
const missingColor = Color(0xFFB3321F);
const _elevLow = Color(0xFFEFE6B8);

Color varietyColor(Vineyard v, String variety, [List<String>? order]) {
  if (variety.isEmpty) return noVarietyColor;
  final names = order ?? v.allVarieties;
  final i = names.indexWhere((x) => x.toLowerCase() == variety.toLowerCase());
  return i < 0 ? noVarietyColor : varietyPalette[i % varietyPalette.length];
}

/// Najniža i najviša nadmorska visina redova (null: nema visina).
(double, double)? elevationRange(Vineyard v) {
  final els = [
    for (final r in v.rows) ...[if (r.elevStartM != null) r.elevStartM!, if (r.elevEndM != null) r.elevEndM!],
  ];
  if (els.isEmpty) return null;
  return (els.reduce(math.min), els.reduce(math.max));
}

Color elevationColor(double t) => Color.lerp(_elevLow, AppColors.primary, 0.15 + 0.85 * t.clamp(0, 1))!;

/// Kako se boje redovi.
enum PlanColoring { variety, elevation }

/// Redovi vinograda u lokalnim metrima, za crtanje i dodir.
class _Layout {
  _Layout(this.v) {
    final r = (v.rowBearingDeg ?? 0) * math.pi / 180;
    d = (x: math.sin(r), y: math.cos(r));
    n = (x: math.cos(r), y: -math.sin(r));
    if (v.onMap) {
      final frame = LocalFrame.around([...v.boundary, for (final row in v.rows) for (final p in row.line) p.$1]);
      boundary = [for (final p in v.boundary) frame.toXY(p)];
      rows = [
        for (final row in v.rows) [for (final (a, b) in row.line) (frame.toXY(a), frame.toXY(b))],
      ];
      if (v.rowBearingDeg == null && rows.isNotEmpty && rows.first.isNotEmpty) {
        final (a, b) = rows.first.first;
        final len = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
        if (len > 0) {
          d = (x: (b.x - a.x) / len, y: (b.y - a.y) / len);
          n = (x: d.y, y: -d.x);
        }
      }
    } else {
      // Bez mape: redovi jedan do drugog, poravnati na početku.
      final rs = v.rowSpacingM > 0 ? v.rowSpacingM : 2.5;
      XY at(double across, double along) => (x: across * n.x + along * d.x, y: across * n.y + along * d.y);
      rows = [];
      for (final (i, row) in v.rows.indexed) {
        final len = math.max(1.0, row.lengthFor(v.vineSpacingM));
        final o = i * rs;
        final p0 = v.passageAtM, w = v.passageWidthM;
        if (p0 != null && w != null && p0 > 3 && p0 + 3 < len + w) {
          rows.add([(at(o, 0), at(o, p0)), (at(o, p0 + w), at(o, len + w))]);
        } else {
          rows.add([(at(o, 0), at(o, len))]);
        }
      }
      boundary = const [];
    }
  }

  final Vineyard v;
  late XY d;
  late XY n;
  late List<XY> boundary;
  late List<List<(XY, XY)>> rows;

  Iterable<XY> get allPoints sync* {
    yield* boundary;
    for (final r in rows) {
      for (final (a, b) in r) {
        yield a;
        yield b;
      }
    }
  }
}

/// Prevođenje lokalnih metara u piksele (sever gore).
class _Fit {
  _Fit(Iterable<XY> pts, Size size, EdgeInsets pad) {
    var x0 = double.infinity, x1 = -double.infinity, y0 = double.infinity, y1 = -double.infinity;
    for (final p in pts) {
      x0 = math.min(x0, p.x);
      x1 = math.max(x1, p.x);
      y0 = math.min(y0, p.y);
      y1 = math.max(y1, p.y);
    }
    if (!x0.isFinite) x0 = x1 = y0 = y1 = 0;
    final w = size.width - pad.horizontal, h = size.height - pad.vertical;
    k = math.min(w / math.max(x1 - x0, 1), h / math.max(y1 - y0, 1));
    ox = pad.left + (w - (x1 - x0) * k) / 2 - x0 * k;
    oy = pad.top + (h - (y1 - y0) * k) / 2 + y1 * k;
  }
  late double k, ox, oy;
  Offset call(XY p) => Offset(ox + p.x * k, oy - p.y * k);
}

/// Šema vinograda: granica i redovi u boji sorte (ili visine), prazna mesta,
/// brojevi redova. Dodir na red javlja njegov indeks.
class VineyardPlan extends StatelessWidget {
  const VineyardPlan({
    super.key,
    required this.vineyard,
    this.coloring = PlanColoring.variety,
    this.highlighted = const {},
    this.onRowTap,
    this.labels = true,
    this.height = 340,
  });

  final Vineyard vineyard;
  final PlanColoring coloring;
  final Set<int> highlighted;
  final ValueChanged<int>? onRowTap;
  final bool labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    final layout = _Layout(vineyard);
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, box) {
        final size = Size(box.maxWidth, height);
        final painter = _PlanPainter(layout, coloring, highlighted, labels);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: onRowTap == null
              ? null
              : (e) {
                  final i = painter.rowAt(e.localPosition, size);
                  if (i != null) onRowTap!(i);
                },
          child: CustomPaint(size: size, painter: painter),
        );
      }),
    );
  }
}

class _PlanPainter extends CustomPainter {
  _PlanPainter(this.layout, this.coloring, this.highlighted, this.labels);
  final _Layout layout;
  final PlanColoring coloring;
  final Set<int> highlighted;
  final bool labels;

  EdgeInsets get _pad => labels ? const EdgeInsets.fromLTRB(30, 34, 30, 44) : const EdgeInsets.all(6);

  _Fit _fit(Size size) => _Fit(layout.allPoints, size, _pad);

  double _strokeWidth(_Fit f) {
    final rs = layout.v.rowSpacingM > 0 ? layout.v.rowSpacingM : 2.5;
    return (rs * f.k * 0.45).clamp(labels ? 2.5 : 1.0, 10.0);
  }

  int? rowAt(Offset pos, Size size) {
    final f = _fit(size);
    final reach = math.max(14.0, _strokeWidth(f));
    int? best;
    var bestD = reach;
    for (final (i, parts) in layout.rows.indexed) {
      for (final (a, b) in parts) {
        final dist = _segDist(pos, f(a), f(b));
        if (dist < bestD) {
          bestD = dist;
          best = i;
        }
      }
    }
    return best;
  }

  static double _segDist(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    final t = len2 == 0 ? 0.0 : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final v = layout.v;
    final f = _fit(size);
    if (layout.boundary.length >= 3) {
      final path = Path()..addPolygon([for (final p in layout.boundary) f(p)], true);
      canvas.drawPath(path, Paint()..color = const Color(0xFFFBFAF5));
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = labels ? 2 : 1.2
            ..color = AppColors.primary);
    }
    final sw = _strokeWidth(f);
    final range = elevationRange(v);
    final order = v.allVarieties;
    for (final (i, parts) in layout.rows.indexed) {
      final row = v.rows[i];
      Color c;
      if (coloring == PlanColoring.elevation) {
        if (range == null || row.elevStartM == null || row.elevEndM == null) {
          c = noVarietyColor;
        } else {
          final mean = (row.elevStartM! + row.elevEndM!) / 2;
          c = elevationColor(range.$2 > range.$1 ? (mean - range.$1) / (range.$2 - range.$1) : 0.5);
        }
      } else {
        c = varietyColor(v, row.variety, order);
      }
      if (highlighted.contains(i)) {
        final under = Paint()
          ..color = AppColors.ink
          ..strokeWidth = sw + 4
          ..strokeCap = StrokeCap.round;
        for (final (a, b) in parts) {
          canvas.drawLine(f(a), f(b), under);
        }
      }
      final paint = Paint()
        ..color = c
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.round;
      for (final (a, b) in parts) {
        canvas.drawLine(f(a), f(b), paint);
      }
      if (row.missing > 0) _drawMissing(canvas, f, parts, row.missing, i, sw);
    }
    if (labels) {
      _drawRowNumbers(canvas, f);
      _drawPassageLabel(canvas, f);
      _drawNorth(canvas, const Offset(22, 22));
      _drawScale(canvas, size, f);
    }
  }

  void _drawMissing(Canvas canvas, _Fit f, List<(XY, XY)> parts, int missing, int row, double sw) {
    final (a, _) = parts.first;
    final (_, b) = parts.last;
    final shown = math.min(missing, 8);
    final r = labels ? math.max(3.5, sw * 0.75) : 1.6;
    for (var k = 0; k < shown; k++) {
      final t = (k + 1) / (shown + 1) * 0.8 + 0.1 + (((row * 7 + k * 3) % 5) - 2) * 0.02;
      final p = f((x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t));
      canvas.drawCircle(p, r, Paint()..color = Colors.white);
      canvas.drawCircle(
          p,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = labels ? 2 : 1
            ..color = missingColor);
    }
  }

  void _text(Canvas canvas, String s, Offset center, {double size = 13, Color color = AppColors.ink, FontWeight w = FontWeight.w700}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: kFont, fontSize: size, fontWeight: w, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawRowNumbers(Canvas canvas, _Fit f) {
    final rows = layout.rows;
    if (rows.isEmpty) return;
    final d = layout.d, n = layout.n;
    double dot(XY p, XY v) => p.x * v.x + p.y * v.y;
    final t0 = rows.map((r) => dot(r.first.$1, d)).reduce(math.min);
    final s0 = f((x: 0, y: 0)), s1 = f(d);
    final u = (s1 - s0) / (s1 - s0).distance;
    for (var i = 0; i < rows.length; i++) {
      final last = i == rows.length - 1;
      if (!(i == 0 || (i + 1) % 5 == 0 || (last && (i + 1) % 5 > 2))) continue;
      final o = dot(rows[i].first.$1, n);
      final p = f((x: o * n.x + t0 * d.x, y: o * n.y + t0 * d.y)) - u * 14;
      _text(canvas, '${i + 1}', p);
    }
  }

  void _drawPassageLabel(Canvas canvas, _Fit f) {
    final split = [for (final r in layout.rows) if (r.length > 1) r];
    if (split.isEmpty || !layout.v.hasPassage) return;
    final r = split.last;
    final a = f(r[0].$2), b = f(r[1].$1);
    _text(canvas, 'prolaz', (a + b) / 2 + const Offset(0, 0) + _away((a + b) / 2, f), color: AppColors.muted);
  }

  /// Pomeraj natpisa od poslednjeg reda, na stranu bez redova.
  Offset _away(Offset at, _Fit f) {
    final n = layout.n;
    final s0 = f((x: 0, y: 0)), s1 = f(n);
    final u = (s1 - s0) / (s1 - s0).distance;
    return u * 18;
  }

  void _drawNorth(Canvas canvas, Offset c) {
    canvas.drawCircle(c, 14, Paint()..color = Colors.white.withValues(alpha: 0.9));
    final path = Path()
      ..moveTo(c.dx, c.dy - 9)
      ..lineTo(c.dx + 5, c.dy + 5)
      ..lineTo(c.dx, c.dy + 2)
      ..lineTo(c.dx - 5, c.dy + 5)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.ink);
    _text(canvas, 'S', c + const Offset(0, -21), size: 12, w: FontWeight.w800);
  }

  void _drawScale(Canvas canvas, Size size, _Fit f) {
    final steps = [5, 10, 20, 50, 100, 200, 500];
    final m = steps.firstWhere((s) => s * f.k >= 50, orElse: () => 500);
    final len = m * f.k;
    final y = 26.0, x1 = size.width - 14, x0 = x1 - len;
    final p = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 2;
    canvas.drawLine(Offset(x0, y), Offset(x1, y), p);
    canvas.drawLine(Offset(x0, y - 4), Offset(x0, y + 4), p);
    canvas.drawLine(Offset(x1, y - 4), Offset(x1, y + 4), p);
    _text(canvas, '$m m', Offset((x0 + x1) / 2, y - 10), size: 12, w: FontWeight.w600);
  }

  @override
  bool shouldRepaint(covariant _PlanPainter old) => true;
}
