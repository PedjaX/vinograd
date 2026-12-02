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
class SatMap extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final center = fit.isNotEmpty ? fit.first : fallbackCenter ?? const GeoPoint(45.2, 19.85);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: height,
        child: ColoredBox(
          color: AppColors.mapFill,
          child: FlutterMap(
            mapController: controller,
            options: MapOptions(
              initialCenter: ll(center),
              initialZoom: 17,
              maxZoom: 20,
              initialCameraFit: fit.length >= 2
                  ? CameraFit.coordinates(
                      coordinates: [for (final p in fit) ll(p)], padding: const EdgeInsets.all(28), maxZoom: 19)
                  : null,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              onTap: onTap == null ? null : (_, p) => onTap!(geo(p)),
            ),
            children: [
              if (MapTiles.enabled)
                TileLayer(
                  urlTemplate: MapTiles.url,
                  maxNativeZoom: 19,
                  userAgentPackageName: 'com.vinovojo.vinograd',
                ),
              ...layers,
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
          ),
        ),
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
