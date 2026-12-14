import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/geometry.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/forms.dart';
import '../widgets/responsive.dart';
import '../widgets/vineyard_plan.dart';
import 'new_vineyard_screen.dart';
import 'vineyard_edit_screen.dart';

/// Jedan vinograd kao šema: granica i redovi onako kako stoje u polju.
/// Dodir na red ga otvara; „Označi više“ bira prvi i poslednji red.
class VineyardScreen extends StatefulWidget {
  const VineyardScreen({super.key, required this.id, this.selectMany = false});

  final int id;

  /// Odmah u biranju više redova (posle pravljenja novog vinograda).
  final bool selectMany;

  @override
  State<VineyardScreen> createState() => _VineyardScreenState();
}

class _VineyardScreenState extends State<VineyardScreen> {
  PlanColoring _coloring = PlanColoring.variety;
  late bool _selecting = widget.selectMany;
  int? _anchor;

  Vineyard? _find(BuildContext context) {
    for (final v in AppScope.of(context).repository.holding().vineyards) {
      if (v.id == widget.id) return v;
    }
    return null;
  }

  Future<void> _save(Vineyard v) async {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    await repo.saveVineyard(v);
    final err = repo.takeSaveError();
    if (err != null) messenger.showSnackBar(SnackBar(content: Text(l.notSaved(err))));
  }

  Future<void> _tapRow(Vineyard v, int i) async {
    if (_selecting) {
      if (_anchor == null) {
        setState(() => _anchor = i);
        return;
      }
      final from = math.min(_anchor!, i), to = math.max(_anchor!, i);
      setState(() => _anchor = null);
      await _editRange(v, from, to);
      return;
    }
    await _editRow(v, i);
  }

  Future<void> _editRow(Vineyard v, int index) async {
    final result = await showModalBottomSheet<Vineyard>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _RowSheet(vineyard: v, index: index),
    );
    if (result != null) await _save(result);
  }

  Future<void> _editRange(Vineyard v, int from, int to) async {
    final result = await showModalBottomSheet<Vineyard>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _RangeSheet(vineyard: v, from: from, to: to),
    );
    if (result != null) {
      setState(() => _selecting = false);
      await _save(result);
    }
  }

  Future<void> _togglePassage(Vineyard v) async {
    if (v.hasPassage) {
      final l = AppLocalizations.of(context);
      if (!await confirmDelete(context, l.removePassageQuestion, action: l.removePassage)) return;
      await _save(withPassage(v, null, null));
      return;
    }
    final mid = (alongExtent(v) / 2 - 2).roundToDouble();
    await _save(withPassage(v, math.max(5, mid), 4));
  }

  Future<void> _addRow(Vineyard v) async {
    final last = v.rows.isNotEmpty ? v.rows.last : const VineRow(lengthM: 100);
    await _save(v.copyWith(rows: [
      ...v.rows,
      VineRow(variety: last.variety, lengthM: last.lengthFor(v.vineSpacingM), orientation: last.orientation),
    ]));
  }

  void _redraw(Vineyard v) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => NewVineyardScreen(existing: v)));

  void _settings(Vineyard v) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => VineyardEditScreen(vineyard: v)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = _find(context);
    if (v == null) {
      // Obrisan u podešavanjima.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
      });
      return const Scaffold();
    }
    const muted = TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600);
    final order = v.allVarieties;
    final range = elevationRange(v);
    final lens = [for (final r in v.rows) r.lengthFor(v.vineSpacingM)];
    final missingRows = v.rows.where((r) => r.missing > 0).length;
    final dir = v.rowBearingDeg != null
        ? l.orientationShort(orientationOf(v.rowBearingDeg!))
        : v.rows.isNotEmpty && v.rows.first.orientation.isNotEmpty
            ? l.orientationShort(v.rows.first.orientation)
            : '–';

    Widget legendLine(Widget swatch, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(children: [swatch, const SizedBox(width: 10), Expanded(child: Text(text, style: const TextStyle(fontSize: 16)))]),
        );
    Widget bar(Color c) => Container(width: 24, height: 9, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(5)));

    final legend = <Widget>[
      if (_coloring == PlanColoring.variety) ...[
        for (final name in order)
          if (v.rows.any((r) => r.variety == name))
            legendLine(
                bar(varietyColor(v, name, order)),
                '$name · ${l.rowsCount(v.rows.where((r) => r.variety == name).length)} · '
                '${l.vinesCount(v.rows.where((r) => r.variety == name).fold(0, (a, r) => a + r.vinesFor(v.vineSpacingM)))}'),
        if (v.rows.any((r) => r.variety.isEmpty))
          legendLine(bar(noVarietyColor), '${l.noVarietyLegend} · ${l.rowsCount(v.rows.where((r) => r.variety.isEmpty).length)}'),
      ] else if (range != null)
        legendLine(
          Container(
            width: 110,
            height: 9,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(colors: [elevationColor(0), elevationColor(1)]),
            ),
          ),
          l.elevationLegend(l.num0(range.$1), l.num0(range.$2)),
        )
      else
        Text(l.noElevationYet, style: muted),
      if (v.missing > 0)
        legendLine(
          Container(
            width: 24,
            alignment: Alignment.center,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: missingColor, width: 2)),
            ),
          ),
          l.missingLegend(v.missing),
        ),
    ];

    final hint = _selecting ? (_anchor == null ? l.selectFirstHint : l.selectLastHint) : l.tapRowHint;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(v.name),
        actions: [
          IconButton(
            iconSize: 28,
            tooltip: l.vineyardSettings,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _settings(v),
          ),
        ],
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text(l.rowsDirection(dir, l.num1(v.rowSpacingM), l.num1(v.vineSpacingM)), style: muted),
            const SizedBox(height: 10),
            SegmentedButton<PlanColoring>(
              style: SegmentedButton.styleFrom(
                minimumSize: const Size(0, 48),
                textStyle: const TextStyle(fontFamily: kFont, fontSize: 16, fontWeight: FontWeight.w700),
              ),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: PlanColoring.variety, label: Text(l.colorVarieties)),
                ButtonSegment(value: PlanColoring.elevation, label: Text(l.colorElevation)),
              ],
              selected: {_coloring},
              onSelectionChanged: (s) => setState(() => _coloring = s.first),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.chip,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.outline),
              ),
              child: v.rows.isEmpty
                  ? SizedBox(
                      height: 160,
                      child: Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(l.noRows, style: muted))))
                  : VineyardPlan(
                      vineyard: v,
                      coloring: _coloring,
                      highlighted: {if (_anchor != null) _anchor!},
                      onRowTap: (i) => _tapRow(v, i),
                    ),
            ),
            const SizedBox(height: 10),
            ...legend,
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(14)),
              child: Text(hint, style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _selecting
                  ? FilledButton.icon(
                      icon: const Icon(Icons.checklist_rounded),
                      label: Text(l.selectMany),
                      onPressed: () => setState(() {
                        _selecting = false;
                        _anchor = null;
                      }),
                    )
                  : OutlinedButton.icon(
                      icon: const Icon(Icons.checklist_rounded, color: AppColors.primary),
                      label: Text(l.selectMany),
                      onPressed: v.rows.isEmpty ? null : () => setState(() => _selecting = true),
                    ),
              if (v.onMap || v.boundaryMode == BoundaryModes.manual || v.hasPassage)
                OutlinedButton.icon(
                  icon: Icon(v.hasPassage ? Icons.remove_road_outlined : Icons.add_road_outlined, color: AppColors.primary),
                  label: Text(v.hasPassage ? l.removePassage : l.addPassage),
                  onPressed: () => _togglePassage(v),
                ),
              if (!v.onMap)
                OutlinedButton.icon(
                  icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                  label: Text(l.addRow),
                  onPressed: () => _addRow(v),
                ),
              OutlinedButton.icon(
                icon: const Icon(Icons.polyline_outlined, color: AppColors.primary),
                label: Text(v.boundary.isEmpty ? l.drawBoundary : l.redrawBoundary),
                onPressed: () => _redraw(v),
              ),
            ]),
            const SizedBox(height: 14),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(children: [
                if (v.plantedYear != null) _Fact(l.plantedYear, '${v.plantedYear}'),
                _Fact(
                  l.factPlanted,
                  '${l.num2(v.areaHa)} ha'
                  '${v.cadastralAreaHa > 0 ? ' ${l.ofCadastral(l.num2(v.cadastralAreaHa), l.num0(v.areaHa / v.cadastralAreaHa * 100))}' : ''}',
                ),
                _Fact(l.factRowsVines, '${v.rows.length} / ${l.num0(v.vines.toDouble())}'),
                if (v.missing > 0) _Fact(l.factMissing, '${v.missing} · ${l.rowsCount(missingRows)}'),
                if (lens.isNotEmpty)
                  _Fact(l.factRowLengths,
                      l.rowLengthsValue(l.num0(lens.reduce(math.min)), l.num0(lens.reduce(math.max)), l.num0(v.rowsLengthM))),
                if (range != null) _Fact(l.factElevation, '${l.num0(range.$1)}–${l.num0(range.$2)} m'),
                if (v.headlandStartM > 0 || v.headlandEndM > 0)
                  _Fact(l.factHeadlands, l.headlandsValue(l.num1(v.headlandStartM), l.num1(v.headlandEndM))),
                if (v.hasPassage)
                  _Fact(l.factPassage, l.passageValue(l.num0(v.passageAtM!), l.num1(v.passageWidthM!)), last: true),
              ]),
            ),
            const SizedBox(height: 16),
            SectionLabel(l.cadastralSection),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: v.cadastral.isEmpty
                  ? InkWell(
                      onTap: () => _settings(v),
                      child: _Fact(l.noCadastralShort, l.add, last: true, accent: true),
                    )
                  : Column(children: [
                      for (final (i, c) in v.cadastral.indexed)
                        _Fact(cadastralTitle(l, c), c.areaM2 > 0 ? '${l.num2(c.areaM2 / 10000)} ha' : '',
                            last: i == v.cadastral.length - 1),
                    ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.last = false, this.accent = false});
  final String label;
  final String value;
  final bool last;
  final bool accent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.divider))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: accent ? AppColors.primary : AppColors.ink)),
          ),
        ]),
      );
}

/// Izbor sorte: postojeće sorte vinograda i nova.
class _VarietyChips extends StatelessWidget {
  const _VarietyChips({required this.vineyard, required this.selected, required this.onSelected, this.extra = const []});
  final Vineyard vineyard;
  final String selected;
  final ValueChanged<String> onSelected;
  final List<String> extra;

  Future<void> _new(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.newVariety),
        content: TextField(
          controller: c,
          autofocus: true,
          style: const TextStyle(fontSize: 18),
          textCapitalization: TextCapitalization.words,
          decoration: fieldDecoration(l.variety, hint: l.addVarietyHint),
          onSubmitted: (v) => Navigator.of(d).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.of(d).pop(c.text), child: Text(l.add)),
        ],
      ),
    );
    c.dispose();
    final n = (name ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (n.isNotEmpty) onSelected(n);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final names = [...vineyard.allVarieties];
    for (final e in [...extra, selected]) {
      if (e.isNotEmpty && !names.any((x) => x.toLowerCase() == e.toLowerCase())) names.add(e);
    }
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final name in names)
        ChoiceChip(
          avatar: CircleAvatar(radius: 7, backgroundColor: varietyColor(vineyard, name, names)),
          label: Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          selected: name == selected,
          showCheckmark: false,
          selectedColor: AppColors.primarySoft,
          backgroundColor: AppColors.surface,
          side: BorderSide(color: name == selected ? AppColors.primary : AppColors.outline, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          onSelected: (_) => onSelected(name),
        ),
      ActionChip(
        avatar: const Icon(Icons.add_rounded, color: AppColors.primary),
        label: Text(l.newVariety, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        onPressed: () => _new(context),
      ),
    ]);
  }
}

/// Jedan red: sorta, dužina, prazna mesta; visina je iz karte terena.
class _RowSheet extends StatefulWidget {
  const _RowSheet({required this.vineyard, required this.index});
  final Vineyard vineyard;
  final int index;

  @override
  State<_RowSheet> createState() => _RowSheetState();
}

class _RowSheetState extends State<_RowSheet> {
  late int _index = widget.index;
  late List<VineRow> _rows = [...widget.vineyard.rows];
  final _length = TextEditingController();
  bool _filled = false;

  Vineyard get v => widget.vineyard;
  VineRow get _row => _rows[_index];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_filled) {
      _filled = true;
      _fill();
    }
  }

  void _fill() => _length.text = numberText(AppLocalizations.of(context), _row.lengthFor(v.vineSpacingM));

  @override
  void dispose() {
    _length.dispose();
    super.dispose();
  }

  void _set(VineRow r) => setState(() => _rows = [..._rows]..[_index] = r);

  void _go(int i) {
    _commitLength();
    setState(() => _index = i.clamp(0, _rows.length - 1));
    _fill();
  }

  /// Ručno upisan broj sadnica (mesta) u redu; dužina reda ostaje ista.
  void _setPlants(int n) {
    _commitLength();
    final len = _row.lengthFor(v.vineSpacingM);
    _set(_row.copyWith(lengthM: len, vines: () => n, missing: math.min(_row.missing, n)));
  }

  Future<void> _typePlants(int current) async {
    final l = AppLocalizations.of(context);
    final c = TextEditingController(text: '$current');
    final n = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.plantsInRow),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          onSubmitted: (t) => Navigator.of(d).pop(int.tryParse(t.trim())),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.of(d).pop(int.tryParse(c.text.trim())), child: Text(l.save)),
        ],
      ),
    );
    if (n != null && n > 0) _setPlants(n);
  }

  void _commitLength() {
    final len = parseNumber(_length.text);
    if (len != null && len > 0 && len != _row.lengthFor(v.vineSpacingM)) {
      _set(_row.copyWith(lengthM: len, vines: () => null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = _row;
    final len = parseNumber(_length.text) ?? r.lengthFor(v.vineSpacingM);
    final places = r.vines ?? (v.vineSpacingM > 0 ? (len / v.vineSpacingM + 1e-9).floor() : 0);
    final vines = math.max(0, places - r.missing);
    final dir = r.orientation.isNotEmpty ? l.orientationShort(r.orientation) : '–';
    final parts = r.line.length;
    const muted = TextStyle(fontSize: 15, color: AppColors.muted);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            IconButton(
              iconSize: 30,
              tooltip: l.previousRow,
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: _index > 0 ? () => _go(_index - 1) : null,
            ),
            Expanded(
              child: Text(l.rowOf(_index + 1, _rows.length),
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            ),
            IconButton(
              iconSize: 30,
              tooltip: l.nextRow,
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: _index < _rows.length - 1 ? () => _go(_index + 1) : null,
            ),
          ]),
          Text(
            [
              l.rowFromMap(dir, l.num0(r.lengthFor(v.vineSpacingM))),
              if (parts > 1) l.rowParts(parts),
            ].join(' · '),
            textAlign: TextAlign.center,
            style: muted,
          ),
          const SizedBox(height: 14),
          SectionLabel(l.variety),
          _VarietyChips(
            vineyard: v,
            selected: r.variety,
            extra: [for (final x in _rows) x.variety],
            onSelected: (name) => _set(r.copyWith(variety: name)),
          ),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: NumberField(
                controller: _length,
                label: l.lengthMeters,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InputDecorator(
                decoration: fieldDecoration(l.emptyPlaces),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  IconButton(
                    tooltip: '−',
                    icon: const Icon(Icons.remove_rounded, color: AppColors.primary),
                    onPressed: r.missing > 0 ? () => _set(r.copyWith(missing: r.missing - 1)) : null,
                  ),
                  Text('${r.missing}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  IconButton(
                    tooltip: '+',
                    icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                    onPressed: r.missing < places ? () => _set(r.copyWith(missing: r.missing + 1)) : null,
                  ),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          // Broj sadnica u redu može ručno, jer sadnice nisu uvek na istom razmaku.
          InputDecorator(
            decoration: fieldDecoration(l.plantsInRow),
            child: Row(children: [
              IconButton(
                tooltip: '−',
                icon: const Icon(Icons.remove_rounded, color: AppColors.primary),
                onPressed: places > math.max(1, r.missing) ? () => _setPlants(places - 1) : null,
              ),
              Expanded(
                child: TextButton(
                  onPressed: () => _typePlants(places),
                  child: Text('$places', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ),
              ),
              IconButton(
                tooltip: '+',
                icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                onPressed: () => _setPlants(places + 1),
              ),
            ]),
          ),
          if (r.vines != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.straighten_rounded),
                label: Text(l.plantsFromLength(l.num1(v.vineSpacingM))),
                onPressed: () => _set(r.copyWith(vines: () => null)),
              ),
            ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: AppColors.lowBg, borderRadius: BorderRadius.circular(12)),
            child: Text(
              [
                l.vinesOfPlaces(l.num0(vines.toDouble()), l.num0(places.toDouble())),
                if (r.missing > 0) l.toReplant(r.missing),
              ].join(' · '),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.lowFg),
            ),
          ),
          const SizedBox(height: 6),
          Text(r.vines != null ? l.plantsManualNote : l.placesNote(l.num1(v.vineSpacingM)), style: muted),
          const SizedBox(height: 10),
          if (r.elevStartM != null && r.elevEndM != null) ...[
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              child: _Fact(
                l.factElevation,
                l.rowElevation(l.num0(r.elevStartM!), l.num0(r.elevEndM!),
                    l.num1(len > 0 ? (r.elevEndM! - r.elevStartM!) / len * 100 : 0)),
                last: true,
              ),
            ),
            const SizedBox(height: 4),
            Text(l.elevationAuto, style: muted),
          ] else
            Text(l.noElevationYet, style: muted),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _index > 0 ? () => _set(r.copyWith(variety: _rows[_index - 1].variety)) : null,
                child: Text(l.sameAsPrevious),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(kTouch)),
                onPressed: () {
                  _commitLength();
                  Navigator.of(context).pop(v.copyWith(rows: List.unmodifiable(_rows)));
                },
                child: Text(l.save),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Više redova odjednom: sorta za sve ili brisanje.
class _RangeSheet extends StatefulWidget {
  const _RangeSheet({required this.vineyard, required this.from, required this.to});
  final Vineyard vineyard;
  final int from;
  final int to;

  @override
  State<_RangeSheet> createState() => _RangeSheetState();
}

class _RangeSheetState extends State<_RangeSheet> {
  String _variety = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = widget.vineyard;
    final rows = v.rows.sublist(widget.from, widget.to + 1);
    final vines = rows.fold(0, (a, r) => a + r.vinesFor(v.vineSpacingM));
    final len = rows.fold(0.0, (a, r) => a + r.lengthFor(v.vineSpacingM));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(widget.from == widget.to ? l.rowSingle(widget.from + 1) : l.rowRange(widget.from + 1, widget.to + 1),
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('${l.rowsCount(rows.length)} · ${l.vinesCount(vines)} · ${l.num0(len)} m',
            style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        const SizedBox(height: 14),
        SectionLabel(l.varietyForSelected),
        _VarietyChips(vineyard: v, selected: _variety, onSelected: (n) => setState(() => _variety = n)),
        const SizedBox(height: 16),
        Row(children: [
          if (!v.onMap) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final nav = Navigator.of(context);
                  if (!await confirmDelete(context, l.deleteRowsQuestion(l.rowsCount(rows.length)))) return;
                  nav.pop(v.copyWith(rows: [
                    ...v.rows.sublist(0, widget.from),
                    ...v.rows.sublist(widget.to + 1),
                  ]));
                },
                child: Text(l.deleteRows, style: const TextStyle(color: AppColors.highFg)),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(kTouch)),
              onPressed: _variety.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(v.copyWith(rows: [
                        for (final (i, r) in v.rows.indexed)
                          i >= widget.from && i <= widget.to ? r.copyWith(variety: _variety) : r,
                      ])),
              child: Text(l.apply),
            ),
          ),
        ]),
      ]),
    );
  }
}
