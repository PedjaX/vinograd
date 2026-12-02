import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/models.dart';
import '../theme.dart';

/// Satelitski snimak (Esri World Imagery). U testovima se snimak ne učitava.
class MapTiles {
  static bool enabled = true;
  static const url = 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
}

LatLng ll(GeoPoint p) => LatLng(p.lat, p.lon);
GeoPoint geo(LatLng p) => GeoPoint(p.latitude, p.longitude);

/// Mapa sa satelitskim snimkom i slojevima koje daje pozivalac.
///
/// Dodir se prepoznaje ovde, a ne preko [MapOptions.onTap]: na telefonu prst
/// ostane malo duže ili se malo pomeri, pa mapa to shvati kao dugi pritisak
/// ili prevlačenje i tačka se ne postavi. Ovde se računa svaki dodir jednim
/// prstom koji se nije pomerao više od [_tapSlop], koliko god dugo trajao.
class SatMap extends StatefulWidget {
  const SatMap({
    super.key,
    required this.height,
    required this.fit,
    this.fallbackCenter,
    this.layers = const [],
    this.onTap,
    this.controller,
  });

  final double height;

  /// Tačke koje treba da se vide na početku.
  final List<GeoPoint> fit;
  final GeoPoint? fallbackCenter;
  final List<Widget> layers;
  final ValueChanged<GeoPoint>? onTap;
  final MapController? controller;

  @override
  State<SatMap> createState() => _SatMapState();
}

/// Koliko prst sme da se pomeri da bi to i dalje bio dodir (logički pikseli).
const _tapSlop = 24.0;

class _SatMapState extends State<SatMap> {
  MapController? _own;
  MapController get _controller => widget.controller ?? (_own ??= MapController());

  // Prst koji je trenutno na mapi; null kad dodir ne važi (dva prsta, pomeranje).
  int? _pointer;
  Offset _down = Offset.zero;
  int _fingers = 0;

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  void _pointerDown(PointerDownEvent e) {
    _fingers++;
    if (_fingers == 1 && e.buttons & kSecondaryButton == 0) {
      _pointer = e.pointer;
      _down = e.localPosition;
    } else {
      _pointer = null;
    }
  }

  void _pointerMove(PointerMoveEvent e) {
    if (e.pointer == _pointer && (e.localPosition - _down).distance > _tapSlop) _pointer = null;
  }

  void _pointerUp(PointerUpEvent e) {
    _fingers = _fingers > 0 ? _fingers - 1 : 0;
    if (e.pointer != _pointer) return;
    _pointer = null;
    if ((e.localPosition - _down).distance > _tapSlop) return;
    widget.onTap?.call(geo(_controller.camera.offsetToCrs(e.localPosition)));
  }

  void _pointerCancel(PointerCancelEvent e) {
    _fingers = _fingers > 0 ? _fingers - 1 : 0;
    if (e.pointer == _pointer) _pointer = null;
  }

  @override
  Widget build(BuildContext context) {
    final fit = widget.fit;
    final center = fit.isNotEmpty ? fit.first : widget.fallbackCenter ?? const GeoPoint(45.2, 19.85);
    final tappable = widget.onTap != null;
    Widget map = FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: ll(center),
        initialZoom: 17,
        maxZoom: 20,
        initialCameraFit: fit.length >= 2
            ? CameraFit.coordinates(
                coordinates: [for (final p in fit) ll(p)], padding: const EdgeInsets.all(28), maxZoom: 19)
            : null,
        // Bez okretanja; kad se dodirom postavljaju tačke, ni dupli dodir ne
        // uvećava (inače bi dva brza dodira i postavila tačke i uvećala).
        interactionOptions: InteractionOptions(
          flags: InteractiveFlag.all &
              ~InteractiveFlag.rotate &
              (tappable ? ~(InteractiveFlag.doubleTapZoom | InteractiveFlag.doubleTapDragZoom) : InteractiveFlag.all),
          cursorKeyboardRotationOptions: CursorKeyboardRotationOptions.disabled(),
        ),
      ),
      children: [
        if (MapTiles.enabled)
          TileLayer(
            urlTemplate: MapTiles.url,
            maxNativeZoom: 19,
            userAgentPackageName: 'com.vinovojo.vinograd',
          ),
        ...widget.layers,
        const Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.all(4),
            child: DecoratedBox(
              decoration: BoxDecoration(color: Color(0xCCFFFFFF)),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                child: Text('Esri, Maxar, Earthstar Geographics', style: TextStyle(fontSize: 10)),
              ),
            ),
          ),
        ),
      ],
    );
    if (tappable) {
      map = Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _pointerDown,
        onPointerMove: _pointerMove,
        onPointerUp: _pointerUp,
        onPointerCancel: _pointerCancel,
        child: map,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: widget.height,
        child: ColoredBox(color: AppColors.mapFill, child: map),
      ),
    );
  }
}

/// Slojevi jednog vinograda: granica i redovi u boji sorte.
List<Widget> vineyardLayers(Vineyard v, Color Function(VineRow r) color, {bool highlight = false}) => [
      if (v.boundary.length >= 3)
        PolygonLayer(polygons: [
          Polygon(
            points: [for (final p in v.boundary) ll(p)],
            color: Colors.white.withValues(alpha: 0.25),
            borderColor: highlight ? Colors.white : AppColors.primaryLight,
            borderStrokeWidth: 2.5,
          ),
        ]),
      PolylineLayer(polylines: [
        for (final r in v.rows)
          for (final (a, b) in r.line) Polyline(points: [ll(a), ll(b)], color: color(r), strokeWidth: 2),
      ]),
    ];

/// Da li je tačka u mnogouglu (za dodir na vinograd na mapi).
bool insidePolygon(GeoPoint p, List<GeoPoint> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i], b = poly[j];
    if ((a.lat > p.lat) != (b.lat > p.lat) && p.lon < (b.lon - a.lon) * (p.lat - a.lat) / (b.lat - a.lat) + a.lon) {
      inside = !inside;
    }
  }
  return inside;
}
