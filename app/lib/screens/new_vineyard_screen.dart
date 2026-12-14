import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';

import '../app_state.dart';
import '../data/geometry.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/forms.dart';
import '../widgets/responsive.dart';
import '../widgets/sat_map.dart';
import '../widgets/vineyard_plan.dart';
import 'vineyard_screen.dart';

/// Novi vinograd, ili nova granica postojećeg: obilazak telefonom, crtanje na
/// satelitskom snimku ili bez mape. Redove aplikacija pravi sama.
class NewVineyardScreen extends StatefulWidget {
  const NewVineyardScreen({super.key, this.existing});

  /// Postojeći vinograd kome se crta nova granica; null: novi vinograd.
  final Vineyard? existing;

  @override
  State<NewVineyardScreen> createState() => _NewVineyardScreenState();
}

class _NewVineyardScreenState extends State<NewVineyardScreen> {
  late String _mode = switch (widget.existing?.boundaryMode) {
    BoundaryModes.satellite => BoundaryModes.satellite,
    BoundaryModes.manual => BoundaryModes.manual,
    _ => BoundaryModes.walk,
  };
  late List<GeoPoint> _points = [...?widget.existing?.boundary];
  late double _bearing = widget.existing?.rowBearingDeg ?? 0;
  late bool _passage = widget.existing?.hasPassage ?? false;

  final _name = TextEditingController();
  final _plantedYear = TextEditingController();
  final _rowSpacing = TextEditingController();
  final _vineSpacing = TextEditingController();
  final _headStart = TextEditingController();
  final _headEnd = TextEditingController();
  final _passageAt = TextEditingController();
  final _passageWidth = TextEditingController();
  final _rowCount = TextEditingController();
  final _firstLen = TextEditingController();
  final _lastLen = TextEditingController();
  final _map = MapController();
  bool _filled = false;
  bool _tried = false;

  // Obilazak: položaj telefona.
  StreamSubscription<Position>? _gps;
  Position? _here;
  bool _measuring = false;
  String? _gpsError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    final l = AppLocalizations.of(context);
    final e = widget.existing;
    final last = AppScope.of(context).repository.holding().vineyards.lastOrNull;
    _rowSpacing.text = numberText(l, e?.rowSpacingM ?? last?.rowSpacingM ?? 2.5);
    _vineSpacing.text = numberText(l, e?.vineSpacingM ?? last?.vineSpacingM ?? 1);
    _headStart.text = numberText(l, e != null && e.headlandStartM > 0 ? e.headlandStartM : 5);
    _headEnd.text = numberText(l, e != null && e.headlandEndM > 0 ? e.headlandEndM : 5);
    _passageAt.text = numberText(l, e?.passageAtM ?? 40);
    _passageWidth.text = numberText(l, e?.passageWidthM ?? 4);
    final rows = e?.rows ?? const <VineRow>[];
    _rowCount.text = '${rows.isNotEmpty ? rows.length : 20}';
    _firstLen.text = numberText(l, rows.isNotEmpty ? rows.first.lengthFor(e!.vineSpacingM) : 100);
    _lastLen.text = numberText(l, rows.isNotEmpty ? rows.last.lengthFor(e!.vineSpacingM) : 100);
  }

  @override
  void dispose() {
    _gps?.cancel();
    for (final c in [
      _name, _plantedYear, _rowSpacing, _vineSpacing, _headStart, _headEnd, _passageAt, _passageWidth, _rowCount, _firstLen, _lastLen,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  RowLayout get _layout => RowLayout(
        mode: _mode,
        boundary: _mode == BoundaryModes.manual ? const [] : _points,
        bearing: _bearing,
        rowSpacing: parseNumber(_rowSpacing.text) ?? 0,
        vineSpacing: parseNumber(_vineSpacing.text) ?? 0,
        headStart: parseNumber(_headStart.text) ?? 0,
        headEnd: parseNumber(_headEnd.text) ?? 0,
        passageAt: _passage ? parseNumber(_passageAt.text) : null,
        passageWidth: _passage ? parseNumber(_passageWidth.text) : null,
        rowCount: parseCount(_rowCount.text) ?? 0,
        firstLengthM: parseNumber(_firstLen.text) ?? 0,
        lastLengthM: parseNumber(_lastLen.text) ?? 0,
      );

  Vineyard get _base =>
      widget.existing ?? Vineyard(name: _name.text.trim(), plantedYear: parsePlantedYear(_plantedYear.text).year);

  void _setMode(String m) => setState(() {
        _mode = m;
        if (m != BoundaryModes.manual && widget.existing?.boundaryMode != m) _points = [];
        if (m == BoundaryModes.manual && _points.isEmpty) _points = [];
      });

  Future<bool> _ensureGps() async {
    final l = AppLocalizations.of(context);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _gpsError = l.gpsUnavailable);
        return false;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        setState(() => _gpsError = l.gpsDenied);
        return false;
      }
      _gps ??= Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 0),
      ).listen((p) {
        if (!mounted) return;
        final first = _here == null;
        setState(() {
          _here = p;
          _gpsError = null;
        });
        if (first) _map.move(ll(GeoPoint(p.latitude, p.longitude)), 19);
      }, onError: (_) {
        if (mounted) setState(() => _gpsError = l.gpsUnavailable);
      });
      return true;
    } catch (_) {
      setState(() => _gpsError = l.gpsUnavailable);
      return false;
    }
  }

  /// „Ovde sam“: nekoliko sekundi merenja, pa prosek (tačnija merenja više vrede).
  Future<void> _hereIAm() async {
    if (_measuring || !await _ensureGps()) return;
    setState(() => _measuring = true);
    final samples = <Position>[];
    final sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 0),
    ).listen(samples.add, onError: (_) {});
    await Future<void>.delayed(const Duration(seconds: 6));
    await sub.cancel();
    if (samples.isEmpty) {
      try {
        samples.add(await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, timeLimit: Duration(seconds: 15))));
      } catch (_) {}
    }
    if (!mounted) return;
    if (samples.isEmpty) {
      setState(() {
        _measuring = false;
        _gpsError = AppLocalizations.of(context).gpsUnavailable;
      });
      return;
    }
    var w = 0.0, lat = 0.0, lon = 0.0;
    for (final s in samples) {
      final k = 1 / math.pow(math.max(s.accuracy, 1), 2);
      w += k;
      lat += s.latitude * k;
      lon += s.longitude * k;
    }
    setState(() {
      _points = [..._points, GeoPoint(lat / w, lon / w)];
      _measuring = false;
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _tried = true);
    final layout = _layout;
    if ((widget.existing == null && _name.text.trim().isEmpty) ||
        !parsePlantedYear(_plantedYear.text).ok ||
        !layout.ready ||
        layout.rowSpacing <= 0 ||
        layout.vineSpacing <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.fixFields)));
      return;
    }
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final before = repo.holding().vineyards.map((v) => v.id).toSet();
    await repo.saveVineyard(layout.applyTo(_base));
    final err = repo.takeSaveError();
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(l.notSaved(err))));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(l.vineyardSaved)));
    if (widget.existing != null) {
      nav.pop();
      return;
    }
    final added = repo.holding().vineyards.where((v) => !before.contains(v.id)).lastOrNull;
    if (added?.id == null) {
      nav.pop();
      return;
    }
    nav.pushReplacement(MaterialPageRoute(builder: (_) => VineyardScreen(id: added!.id!, selectMany: true)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final layout = _layout;
    final rows = layout.rows();
    final walk = _mode == BoundaryModes.walk;
    final manual = _mode == BoundaryModes.manual;
    const gap = SizedBox(height: 12);
    const muted = TextStyle(fontSize: 15, color: AppColors.muted);
    final preview = layout.applyTo(_base.copyWith(name: _base.name.isEmpty ? '–' : _base.name));

    final boundaryInfo = [
      l.pointsCount(_points.length),
      if (_points.length >= 3) l.boundaryArea(l.num2(layout.boundaryAreaM2 / 10000)),
    ].join(', ');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(widget.existing == null ? l.newVineyard : l.newBoundary),
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (widget.existing == null) ...[
              TextField(
                controller: _name,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                textCapitalization: TextCapitalization.sentences,
                decoration: fieldDecoration(l.vineyardName,
                    hint: l.vineyardNameHint, error: _tried && _name.text.trim().isEmpty ? l.nameRequired : null),
              ),
              gap,
              PlantedYearField(controller: _plantedYear, onChanged: (_) => setState(() {})),
              const SizedBox(height: 16),
            ] else ...[
              Text(l.redrawNote, style: muted),
              gap,
            ],
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.boundaryStep, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  style: SegmentedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    textStyle: const TextStyle(fontFamily: kFont, fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: BoundaryModes.walk, label: Text(l.modeWalk)),
                    ButtonSegment(value: BoundaryModes.satellite, label: Text(l.modeSatellite)),
                    ButtonSegment(value: BoundaryModes.manual, label: Text(l.modeManual)),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => _setMode(s.first),
                ),
                gap,
                if (walk) ...[
                  _Tip(_points.isEmpty
                      ? l.walkTipFirst
                      : _points.length == 1
                          ? l.walkTipSecond
                          : l.walkTipMore),
                  const SizedBox(height: 6),
                  Text('$boundaryInfo. ${l.walkWait}', style: muted),
                ] else if (!manual) ...[
                  _Tip(l.satelliteTip),
                  const SizedBox(height: 6),
                  Text(boundaryInfo, style: muted),
                ] else ...[
                  _Tip(l.manualTip),
                  gap,
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: NumberField(
                          controller: _rowCount,
                          label: l.rowCountField,
                          integer: true,
                          onChanged: (_) => setState(() {})),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NumberField(
                          controller: _rowSpacing, label: l.rowSpacing, suffix: 'm', onChanged: (_) => setState(() {})),
                    ),
                  ]),
                  gap,
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: NumberField(
                          controller: _firstLen, label: l.firstRowLength, suffix: 'm', onChanged: (_) => setState(() {})),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NumberField(
                          controller: _lastLen, label: l.lastRowLength, suffix: 'm', onChanged: (_) => setState(() {})),
                    ),
                  ]),
                ],
                gap,
                if (manual)
                  Container(
                    decoration: BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(18)),
                    child: rows.isEmpty
                        ? const SizedBox(height: 120)
                        : VineyardPlan(vineyard: preview, height: 220, labels: false),
                  )
                else
                  _BoundaryMap(
                    controller: _map,
                    points: _points,
                    rows: rows,
                    here: walk ? _here : null,
                    fallback: AppScope.of(context).repository.parcel().position,
                    onTap: walk ? null : (p) => setState(() => _points = [..._points, p]),
                  ),
                if (!manual) ...[
                  const SizedBox(height: 8),
                  if (walk && _here != null)
                    Text(l.gpsAccuracy(l.num0(_here!.accuracy)), style: muted),
                  if (_gpsError != null)
                    Text(_gpsError!, style: const TextStyle(fontSize: 15, color: AppColors.highFg)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    OutlinedButton(
                      onPressed: _points.isEmpty
                          ? null
                          : () async {
                              if (await confirmDelete(context, l.startOverQuestion, action: l.startOver)) {
                                setState(() => _points = []);
                              }
                            },
                      child: Text(l.startOver),
                    ),
                    OutlinedButton(
                      onPressed: _points.isEmpty
                          ? null
                          : () => setState(() => _points = _points.sublist(0, _points.length - 1)),
                      child: Text(l.undoPoint),
                    ),
                    if (walk)
                      FilledButton.icon(
                        icon: _measuring
                            ? const SizedBox(
                                width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                            : const Icon(Icons.my_location_rounded),
                        label: Text(_measuring ? l.measuring : l.hereIAm),
                        onPressed: _measuring ? null : _hereIAm,
                      ),
                  ]),
                ],
                const SizedBox(height: 8),
                Text(l.cadastralLater, style: muted),
              ]),
            ),
            gap,
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.rowsStep, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                if (walk)
                  Text(
                    _points.length >= 2
                        ? l.directionFromFirstRow(l.orientationShort(orientationOf(layout.effectiveBearing)),
                            l.num0(layout.effectiveBearing % 180))
                        : l.directionLater,
                    style: muted,
                  )
                else ...[
                  SegmentedButton<int>(
                    style: SegmentedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      textStyle: const TextStyle(fontFamily: kFont, fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    showSelectedIcon: false,
                    emptySelectionAllowed: true,
                    segments: [
                      for (final a in const [0, 45, 90, 135])
                        ButtonSegment(value: a, label: Text(l.orientationShort(orientationOf(a.toDouble())))),
                    ],
                    selected: {if (_bearing % 45 == 0) (_bearing % 180).round()},
                    onSelectionChanged: (s) => setState(() => _bearing = s.isEmpty ? _bearing : s.first.toDouble()),
                  ),
                  const SizedBox(height: 6),
                  Text(l.exactDirection(l.num0(_bearing % 180)), style: muted),
                  Slider(
                    value: _bearing % 180,
                    min: 0,
                    max: 179,
                    divisions: 179,
                    onChanged: (x) => setState(() => _bearing = x.roundToDouble()),
                  ),
                ],
                gap,
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (!manual) ...[
                    Expanded(
                      child: NumberField(
                          controller: _rowSpacing, label: l.rowSpacing, suffix: 'm', onChanged: (_) => setState(() {})),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: NumberField(
                        controller: _vineSpacing, label: l.vineSpacing, suffix: 'm', onChanged: (_) => setState(() {})),
                  ),
                ]),
                if (!walk && !manual) ...[
                  gap,
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: NumberField(
                          controller: _headStart, label: l.headlandStart, suffix: 'm', onChanged: (_) => setState(() {})),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NumberField(
                          controller: _headEnd, label: l.headlandEnd, suffix: 'm', onChanged: (_) => setState(() {})),
                    ),
                  ]),
                ],
                gap,
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.hasPassage, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  value: _passage,
                  onChanged: (x) => setState(() => _passage = x),
                ),
                if (_passage)
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: NumberField(
                          controller: _passageAt, label: l.passageAt, suffix: 'm', onChanged: (_) => setState(() {})),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NumberField(
                          controller: _passageWidth,
                          label: l.passageWidth,
                          suffix: 'm',
                          onChanged: (_) => setState(() {})),
                    ),
                  ]),
                gap,
                if (rows.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.lowBg, borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      [
                        l.planResult(
                          l.rowsCount(rows.length),
                          l.num0(rows.map((r) => r.lengthM).reduce(math.min)),
                          l.num0(rows.map((r) => r.lengthM).reduce(math.max)),
                          l.num0(rows.fold(0.0, (a, r) => a + r.lengthM)),
                          l.vinesCount(rows.fold(0, (a, r) => a + r.vinesFor(layout.vineSpacing))),
                        ),
                        if (!manual) l.elevationFromTerrain,
                      ].join(' '),
                      style: const TextStyle(fontSize: 16, color: AppColors.lowFg, fontWeight: FontWeight.w700),
                    ),
                  )
                else if (!manual)
                  Text(l.needThreePoints, style: muted),
                const SizedBox(height: 8),
                Text(l.varietiesLater, style: muted),
              ]),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SaveBar(
        label: widget.existing == null ? l.makeVineyard : l.saveBoundary,
        onPressed: _save,
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(14)),
        child: Text(text, style: const TextStyle(fontSize: 16)),
      );
}

/// Mapa za granicu: tačke redom, granica i redovi koji se dobijaju.
class _BoundaryMap extends StatelessWidget {
  const _BoundaryMap({
    required this.controller,
    required this.points,
    required this.rows,
    required this.here,
    required this.fallback,
    required this.onTap,
  });

  final MapController controller;
  final List<GeoPoint> points;
  final List<VineRow> rows;
  final Position? here;
  final GeoPoint? fallback;
  final ValueChanged<GeoPoint>? onTap;

  @override
  Widget build(BuildContext context) {
    return SatMap(
      height: 320,
      controller: controller,
      fit: points,
      fallbackCenter: fallback,
      onTap: onTap,
      layers: [
        if (points.length >= 3)
          PolygonLayer(polygons: [
            Polygon(
              points: [for (final p in points) ll(p)],
              color: Colors.white.withValues(alpha: 0.2),
              borderColor: Colors.white,
              borderStrokeWidth: 2.5,
            ),
          ])
        else if (points.length == 2)
          PolylineLayer(polylines: [
            Polyline(points: [ll(points[0]), ll(points[1])], color: varietyPalette[0], strokeWidth: 4),
          ]),
        PolylineLayer(polylines: [
          for (final r in rows)
            for (final (a, b) in r.line) Polyline(points: [ll(a), ll(b)], color: const Color(0xCCFFF6D8), strokeWidth: 1.5),
        ]),
        MarkerLayer(markers: [
          for (final (i, p) in points.indexed)
            Marker(
              point: ll(p),
              width: 26,
              height: 26,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 2.5),
                ),
                child: Text('${i + 1}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ),
            ),
          if (here != null)
            Marker(
              point: ll(GeoPoint(here!.latitude, here!.longitude)),
              width: 34,
              height: 34,
              child: Container(
                decoration: BoxDecoration(color: const Color(0x332F6FD6), shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2F6FD6),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                  ),
                ),
              ),
            ),
        ]),
      ],
    );
  }
}
