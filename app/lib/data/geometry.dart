import 'dart:math' as math;

import 'models.dart';

/// Tačka u lokalnim metrima: x ka istoku, y ka severu.
typedef XY = ({double x, double y});

/// Prevodi stepene u lokalne metre oko jedne tačke (ravna projekcija, dovoljno
/// tačna za vinograd od nekoliko stotina metara).
class LocalFrame {
  LocalFrame(this.origin) : _kx = _r * math.cos(origin.lat * math.pi / 180) * math.pi / 180;

  /// Okvir oko sredine tačaka.
  factory LocalFrame.around(Iterable<GeoPoint> pts) {
    var lat = 0.0, lon = 0.0, n = 0;
    for (final p in pts) {
      lat += p.lat;
      lon += p.lon;
      n++;
    }
    return LocalFrame(n == 0 ? const GeoPoint(0, 0) : GeoPoint(lat / n, lon / n));
  }

  static const _r = 6371008.8;
  static const _ky = _r * math.pi / 180;
  final GeoPoint origin;
  final double _kx;

  XY toXY(GeoPoint p) => (x: (p.lon - origin.lon) * _kx, y: (p.lat - origin.lat) * _ky);
  GeoPoint toGeo(XY p) => GeoPoint(origin.lat + p.y / _ky, origin.lon + p.x / _kx);
}

/// Površina mnogougla u m².
double polygonArea(List<XY> p) {
  var s = 0.0;
  for (var i = 0; i < p.length; i++) {
    final a = p[i], b = p[(i + 1) % p.length];
    s += a.x * b.y - b.x * a.y;
  }
  return s.abs() / 2;
}

/// Pravac od [a] ka [b], stepeni od severa (0..360).
double bearingDeg(GeoPoint a, GeoPoint b) {
  final f = LocalFrame(a);
  final q = f.toXY(b);
  return (math.atan2(q.x, q.y) * 180 / math.pi + 360) % 360;
}

/// Šifra pravca reda (osa reda, bez smera) iz stepeni.
String orientationOf(double bearing) {
  final a = ((bearing % 180) + 180) % 180;
  return const [
    Orientations.northSouth,
    Orientations.northeastSouthwest,
    Orientations.eastWest,
    Orientations.southeastNorthwest,
  ][(a / 45).round() % 4];
}

/// Jedan izračunat red: delovi u lokalnim metrima i ukupna dužina bez prolaza.
class PlannedRow {
  PlannedRow(this.parts, this.lengthM);
  final List<(XY, XY)> parts;
  final double lengthM;
  XY get start => parts.first.$1;
  XY get end => parts.last.$2;
}

/// Redovi koji staju u granicu [poly] (lokalni metri).
///
/// Redovi idu u pravcu [bearing] (od početka ka kraju), na razmaku
/// [rowSpacing]. Uvratine [headStart] i [headEnd] se oduzimaju na krajevima
/// svakog dela reda; [passageAt]/[passageWidth] je prolaz preko svih redova,
/// meren od najranijeg početka. Kad je [firstRowAt] zadat (obilazak: prvi red
/// je linija između prve dve tačke), redovi kreću od njega; inače pola
/// razmaka od ivice. Red kraći od 5 m se ne računa.
List<PlannedRow> planRows(
  List<XY> poly, {
  required double bearing,
  required double rowSpacing,
  double headStart = 0,
  double headEnd = 0,
  double? passageAt,
  double? passageWidth,
  XY? firstRowAt,
}) {
  if (poly.length < 3 || rowSpacing <= 0) return [];
  final r = bearing * math.pi / 180;
  final d = (x: math.sin(r), y: math.cos(r)); // duž reda
  final n = (x: math.cos(r), y: -math.sin(r)); // preko redova
  double dot(XY p, XY v) => p.x * v.x + p.y * v.y;
  final across = [for (final p in poly) dot(p, n)];
  final lo = across.reduce(math.min), hi = across.reduce(math.max);
  final dMin = poly.map((p) => dot(p, d)).reduce(math.min);

  final offsets = <double>[];
  if (firstRowAt != null) {
    final o0 = dot(firstRowAt, n);
    final dir = (hi - o0) >= (o0 - lo) ? 1 : -1;
    for (var k = 0; k < 5000; k++) {
      final o = o0 + dir * k * rowSpacing;
      if (o > hi + 1e-6 || o < lo - 1e-6) break;
      offsets.add(o.clamp(lo + 0.05, hi - 0.05));
    }
  } else {
    for (var o = lo + rowSpacing / 2; o < hi; o += rowSpacing) {
      offsets.add(o);
    }
  }

  final out = <PlannedRow>[];
  for (final o in offsets) {
    final ts = <double>[];
    for (var i = 0; i < poly.length; i++) {
      final a = poly[i], b = poly[(i + 1) % poly.length];
      final sa = dot(a, n) - o, sb = dot(b, n) - o;
      if ((sa <= 0 && sb > 0) || (sa > 0 && sb <= 0)) {
        final f = sa / (sa - sb);
        ts.add(dot((x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f), d));
      }
    }
    ts.sort();
    var segs = <(double, double)>[];
    for (var k = 0; k + 1 < ts.length; k += 2) {
      final u = ts[k] + headStart, w = ts[k + 1] - headEnd;
      if (w - u >= 5) segs.add((u, w));
    }
    if (segs.isEmpty) continue;
    if (passageAt != null && passageWidth != null && passageWidth > 0) {
      final g0 = dMin + passageAt, g1 = g0 + passageWidth;
      segs = [
        for (final (u, w) in segs)
          if (g0 > u + 3 && g1 < w - 3) ...[(u, g0), (g1, w)] else (u, w),
      ];
    }
    XY at(double t) => (x: o * n.x + t * d.x, y: o * n.y + t * d.y);
    out.add(PlannedRow(
      [for (final (u, w) in segs) (at(u), at(w))],
      segs.fold(0.0, (a, s) => a + s.$2 - s.$1),
    ));
  }
  return out;
}

/// Podešavanja redova za novi vinograd ili novu granicu.
class RowLayout {
  const RowLayout({
    required this.mode,
    required this.boundary,
    this.bearing = 0,
    this.rowSpacing = 2.5,
    this.vineSpacing = 1,
    this.headStart = 5,
    this.headEnd = 5,
    this.passageAt,
    this.passageWidth,
    this.rowCount = 20,
    this.firstLengthM = 100,
    this.lastLengthM = 100,
  });

  final String mode;

  /// Granica (obilazak i satelit); kod obilaska su prve dve tačke prvi red.
  final List<GeoPoint> boundary;

  /// Pravac reda (satelit i bez mape); kod obilaska se uzima iz prvog reda.
  final double bearing;
  final double rowSpacing;
  final double vineSpacing;
  final double headStart;
  final double headEnd;
  final double? passageAt;
  final double? passageWidth;

  /// Bez mape: broj redova i dužine prvog i poslednjeg.
  final int rowCount;
  final double firstLengthM;
  final double lastLengthM;

  bool get walk => mode == BoundaryModes.walk;
  bool get manual => mode == BoundaryModes.manual;

  /// Pravac redova kakav će biti sačuvan.
  double get effectiveBearing => walk && boundary.length >= 2 ? bearingDeg(boundary[0], boundary[1]) : bearing;

  /// Uvratine: kod obilaska se stoji kod čokota, pa ih nema.
  double get effectiveHeadStart => walk ? 0 : headStart;
  double get effectiveHeadEnd => walk ? 0 : headEnd;

  bool get ready => manual ? rowCount > 0 && firstLengthM > 0 && lastLengthM > 0 : boundary.length >= 3;

  /// Izračunati redovi. Na mapi imaju liniju; bez mape samo dužinu.
  List<VineRow> rows() {
    if (!ready) return [];
    final orientation = orientationOf(effectiveBearing);
    if (manual) {
      final pass = passageAt != null && passageWidth != null ? passageWidth! : 0.0;
      return [
        for (var i = 0; i < rowCount; i++)
          VineRow(
            lengthM: _round1(math.max(
                1,
                (rowCount == 1 ? firstLengthM : firstLengthM + (lastLengthM - firstLengthM) * i / (rowCount - 1)) -
                    (pass > 0 && passageAt! < firstLengthM ? pass : 0))),
            orientation: orientation,
          ),
      ];
    }
    final frame = LocalFrame.around(boundary);
    final poly = [for (final p in boundary) frame.toXY(p)];
    final planned = planRows(
      poly,
      bearing: effectiveBearing,
      rowSpacing: rowSpacing,
      headStart: effectiveHeadStart,
      headEnd: effectiveHeadEnd,
      passageAt: passageAt,
      passageWidth: passageWidth,
      firstRowAt: walk ? poly[0] : null,
    );
    return [
      for (final r in planned)
        VineRow(
          lengthM: _round1(r.lengthM),
          orientation: orientation,
          line: [for (final (a, b) in r.parts) (frame.toGeo(a), frame.toGeo(b))],
        ),
    ];
  }

  /// Površina granice u m² (0 bez granice).
  double get boundaryAreaM2 {
    if (boundary.length < 3) return 0;
    final f = LocalFrame.around(boundary);
    return polygonArea([for (final p in boundary) f.toXY(p)]);
  }

  /// Vinograd sa novim redovima. Sorte i prazna mesta postojećih redova
  /// ostaju po rednom broju.
  Vineyard applyTo(Vineyard v) {
    final fresh = rows();
    return v.copyWith(
      rowSpacingM: rowSpacing,
      vineSpacingM: vineSpacing,
      boundary: manual ? const [] : boundary,
      boundaryMode: mode,
      rowBearingDeg: () => effectiveBearing,
      headlandStartM: manual ? 0 : effectiveHeadStart,
      headlandEndM: manual ? 0 : effectiveHeadEnd,
      passageAtM: () => passageAt,
      passageWidthM: () => passageAt == null ? null : passageWidth,
      rows: [
        for (final (i, r) in fresh.indexed)
          i < v.rows.length ? VineRow(
            variety: v.rows[i].variety,
            lengthM: r.lengthM,
            orientation: r.orientation,
            missing: v.rows[i].missing,
            line: r.line,
          ) : r,
      ],
    );
  }
}

double _round1(double v) => (v * 10).round() / 10;

/// Redovi postojećeg vinograda ponovo, kad se doda ili ukloni prolaz.
/// Vinograd bez granice ostaje kakav je.
Vineyard withPassage(Vineyard v, double? at, double? width) {
  if (v.boundary.length < 3 || v.rowBearingDeg == null) {
    return v.copyWith(passageAtM: () => at, passageWidthM: () => at == null ? null : width);
  }
  return RowLayout(
    mode: v.boundaryMode.isEmpty ? BoundaryModes.satellite : v.boundaryMode,
    boundary: v.boundary,
    bearing: v.rowBearingDeg!,
    rowSpacing: v.rowSpacingM,
    vineSpacing: v.vineSpacingM,
    headStart: v.headlandStartM,
    headEnd: v.headlandEndM,
    passageAt: at,
    passageWidth: width,
  ).applyTo(v);
}

/// Dužina vinograda duž redova (od najranijeg početka do najkasnijeg kraja), m.
double alongExtent(Vineyard v) {
  if (v.boundary.length < 3 || v.rowBearingDeg == null) {
    return v.rows.fold(0.0, (a, r) => math.max(a, r.lengthFor(v.vineSpacingM)));
  }
  final f = LocalFrame.around(v.boundary);
  final r = v.rowBearingDeg! * math.pi / 180;
  final ds = [for (final p in v.boundary) f.toXY(p)].map((p) => p.x * math.sin(r) + p.y * math.cos(r));
  return ds.reduce(math.max) - ds.reduce(math.min);
}
