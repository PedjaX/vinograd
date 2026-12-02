import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../data/coordinates.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/forms.dart';
import '../widgets/responsive.dart';

/// Uzastopni redovi sa istim podacima, za kraći spisak: redovi [from]..[to] (od 1).
typedef RowGroup = ({int from, int to, VineRow row});

List<RowGroup> groupRows(List<VineRow> rows) {
  final out = <RowGroup>[];
  for (var i = 0; i < rows.length; i++) {
    if (out.isNotEmpty && out.last.to == i && out.last.row.same(rows[i])) {
      out[out.length - 1] = (from: out.last.from, to: i + 1, row: out.last.row);
    } else {
      out.add((from: i + 1, to: i + 1, row: rows[i]));
    }
  }
  return out;
}

/// Izmena jednog vinograda: naziv, razmaci, sorte, katastarske parcele i redovi.
/// Sve se čuva tek na „Sačuvaj".
class VineyardEditScreen extends StatefulWidget {
  const VineyardEditScreen({super.key, required this.vineyard});

  /// Vinograd bez broja je nov.
  final Vineyard vineyard;

  @override
  State<VineyardEditScreen> createState() => _VineyardEditScreenState();
}

class _VineyardEditScreenState extends State<VineyardEditScreen> {
  late final _name = TextEditingController(text: widget.vineyard.name);
  final _rowSpacing = TextEditingController();
  final _vineSpacing = TextEditingController();
  final _newVariety = TextEditingController();
  late List<String> _varieties = [...widget.vineyard.allVarieties];
  late List<CadastralParcel> _cadastral = [...widget.vineyard.cadastral];
  late List<VineRow> _rows = [...widget.vineyard.rows];
  bool _filled = false;
  bool _tried = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    final l = AppLocalizations.of(context);
    _rowSpacing.text = numberText(l, widget.vineyard.rowSpacingM);
    _vineSpacing.text = numberText(l, widget.vineyard.vineSpacingM);
  }

  @override
  void dispose() {
    for (final c in [_name, _rowSpacing, _vineSpacing, _newVariety]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _vineSpacingM => parseNumber(_vineSpacing.text) ?? 0;

  Vineyard get _current => widget.vineyard.copyWith(
        name: _name.text.trim(),
        rowSpacingM: parseNumber(_rowSpacing.text) ?? 0,
        vineSpacingM: _vineSpacingM,
        varieties: List.unmodifiable(_varieties),
        cadastral: List.unmodifiable(_cadastral),
        rows: List.unmodifiable(_rows),
      );

  void _addVariety() {
    final v = _newVariety.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (v.isEmpty) return;
    setState(() {
      if (!_varieties.any((x) => x.toLowerCase() == v.toLowerCase())) _varieties.add(v);
      _newVariety.clear();
    });
  }

  Future<void> _editCadastral(int? index) async {
    final result = await Navigator.of(context).push<_CadastralResult>(MaterialPageRoute(
      builder: (_) => _CadastralForm(parcel: index == null ? null : _cadastral[index]),
    ));
    if (result == null) return;
    setState(() {
      final list = [..._cadastral];
      if (result.delete) {
        list.removeAt(index!);
      } else if (index == null) {
        list.add(result.parcel!);
      } else {
        list[index] = result.parcel!;
      }
      _cadastral = list;
    });
  }

  Future<void> _editRows(RowGroup? group) async {
    final result = await Navigator.of(context).push<_RowsResult>(MaterialPageRoute(
      builder: (_) => _RowsForm(
        group: group,
        rowCount: _rows.length,
        varieties: _varieties,
        vineSpacingM: _vineSpacingM,
        template: group?.row ?? (_rows.isNotEmpty ? _rows.last : null),
      ),
    ));
    if (result == null) return;
    setState(() {
      final list = [..._rows];
      if (result.add != null) {
        list.addAll(List.filled(result.add!, result.row));
      } else if (result.delete) {
        list.removeRange(result.from - 1, result.to);
      } else {
        for (var i = result.from - 1; i < result.to; i++) {
          list[i] = result.row;
        }
      }
      _rows = list;
      final v = result.row.variety;
      if (v.isNotEmpty && !_varieties.any((x) => x.toLowerCase() == v.toLowerCase())) {
        _varieties = [..._varieties, v];
      }
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _tried = true);
    if (_name.text.trim().isEmpty || parseNumber(_rowSpacing.text) == null || parseNumber(_vineSpacing.text) == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.fixFields)));
      return;
    }
    if (_newVariety.text.trim().isNotEmpty) _addVariety();
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    final v = _current;
    Navigator.of(context).pop();
    await repo.saveVineyard(v);
    final err = repo.takeSaveError();
    messenger.showSnackBar(SnackBar(content: Text(err == null ? l.vineyardSaved : l.notSaved(err))));
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.deleteVineyardQuestion(widget.vineyard.name)),
        content: Text(l.deleteVineyardHint),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(l.cancel)),
          TextButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: Text(l.delete, style: const TextStyle(color: AppColors.highFg)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    Navigator.of(context).pop();
    await repo.deleteVineyard(widget.vineyard.id!);
    final err = repo.takeSaveError();
    messenger.showSnackBar(SnackBar(content: Text(err == null ? l.vineyardDeleted : l.notSaved(err))));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = _current;
    final groups = groupRows(_rows);
    const gap = SizedBox(height: 12);
    final muted = const TextStyle(fontSize: 16, color: AppColors.muted);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(widget.vineyard.id == null ? l.addVineyard : l.editVineyard),
        actions: [
          if (widget.vineyard.id != null && !widget.vineyard.main)
            IconButton(
              iconSize: 28,
              tooltip: l.deleteVineyard,
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.highFg),
              onPressed: _delete,
            ),
        ],
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextField(
              controller: _name,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              textCapitalization: TextCapitalization.sentences,
              decoration: fieldDecoration(l.vineyardName,
                  hint: l.vineyardNameHint, error: _tried && _name.text.trim().isEmpty ? l.nameRequired : null),
            ),
            const SizedBox(height: 20),
            SectionLabel(l.spacingSection),
            NumberField(
                controller: _rowSpacing,
                label: l.rowSpacing,
                suffix: 'm',
                hint: l.rowSpacingHint,
                onChanged: (_) => setState(() {})),
            gap,
            NumberField(
                controller: _vineSpacing,
                label: l.vineSpacing,
                suffix: 'm',
                hint: l.vineSpacingHint,
                onChanged: (_) => setState(() {})),
            gap,
            _SizeSummary(v: v),
            const SizedBox(height: 24),
            SectionLabel(l.rowsSection(v.rows.length)),
            if (_rows.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(l.noRows, style: muted)),
            if (groups.isNotEmpty)
              Panel(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (final (i, g) in groups.indexed)
                    InkWell(
                      onTap: () => _editRows(g),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 64),
                        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                        decoration: BoxDecoration(
                          border:
                              i < groups.length - 1 ? const Border(bottom: BorderSide(color: AppColors.divider)) : null,
                        ),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(
                                [
                                  g.from == g.to ? l.rowSingle(g.from) : l.rowRange(g.from, g.to),
                                  if (g.row.variety.isNotEmpty) g.row.variety,
                                ].join(' · '),
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                              Text(rowDetails(l, g.row, v.vineSpacingM),
                                  style: const TextStyle(
                                      fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                          const Icon(Icons.chevron_right_rounded, size: 28, color: AppColors.muted),
                        ]),
                      ),
                    ),
                ]),
              ),
            gap,
            OutlinedButton.icon(
              icon: const Icon(Icons.add_rounded, color: AppColors.primary),
              label: Text(l.addRows),
              onPressed: () => _editRows(null),
            ),
            const SizedBox(height: 24),
            SectionLabel(l.cadastralSection),
            if (_cadastral.isEmpty)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(l.noCadastral, style: muted)),
            for (final (i, c) in _cadastral.indexed) ...[
              _CadastralTile(parcel: c, onTap: () => _editCadastral(i)),
              const SizedBox(height: 8),
            ],
            OutlinedButton.icon(
              icon: const Icon(Icons.add_location_alt_outlined, color: AppColors.primary),
              label: Text(l.addCadastral),
              onPressed: () => _editCadastral(null),
            ),
            const SizedBox(height: 8),
            Text(l.cadastreNote, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
            const SizedBox(height: 24),
            SectionLabel(l.varieties),
            if (_varieties.isEmpty)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(l.noVarieties, style: muted)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final name in _varieties)
                // Sorta koja je u redovima ne može da se ukloni.
                if (_rows.any((r) => r.variety == name))
                  Chip(
                    label: Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    backgroundColor: AppColors.surface,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  )
                else
                  InputChip(
                    label: Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    backgroundColor: AppColors.surface,
                    deleteIcon: const Icon(Icons.close_rounded, size: 22),
                    deleteButtonTooltipMessage: l.removeVariety,
                    onDeleted: () => setState(() => _varieties.remove(name)),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  ),
            ]),
            gap,
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: TextField(
                  controller: _newVariety,
                  style: const TextStyle(fontSize: 18),
                  textCapitalization: TextCapitalization.words,
                  onSubmitted: (_) => _addVariety(),
                  decoration: fieldDecoration(l.addVariety, hint: l.addVarietyHint),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(height: 58, child: OutlinedButton(onPressed: _addVariety, child: Text(l.add))),
            ]),
          ],
        ),
      ),
      bottomNavigationBar: SaveBar(label: l.save, onPressed: _save),
    );
  }
}

/// Opis reda: čokoti, dužina, orijentacija, visina.
String rowDetails(AppLocalizations l, VineRow r, double vineSpacingM) {
  final len = r.lengthFor(vineSpacingM);
  final vines = r.vinesFor(vineSpacingM);
  return [
    if (vines > 0) l.vinesCount(vines),
    if (len > 0) '${l.num0(len)} m',
    if (r.orientation.isNotEmpty) l.orientationShort(r.orientation),
    if (r.elevStartM != null && r.elevEndM != null)
      '${l.num0(r.elevStartM!)} → ${l.num0(r.elevEndM!)} m n.v.'
    else if (r.elevStartM != null || r.elevEndM != null)
      '${l.num0(r.elevStartM ?? r.elevEndM!)} m n.v.',
  ].join(' · ');
}

/// Dužina, širina i površina koju vinograd zauzima, prema površini parcela.
class _SizeSummary extends StatelessWidget {
  const _SizeSummary({required this.v});
  final Vineyard v;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = [
      (l.sizeRows, '${v.rows.length}'),
      (l.sizeVines, v.vines > 0 ? l.num0(v.vines.toDouble()) : '–'),
      (l.sizeLength, v.avgRowLengthM > 0 ? '${l.num0(v.avgRowLengthM)} m' : '–'),
      (l.sizeWidth, v.widthM > 0 ? '${l.num0(v.widthM)} m' : '–'),
      (l.sizePlanted, v.areaHa > 0 ? '${l.num2(v.areaHa)} ha' : '–'),
      if (v.cadastralAreaHa > 0) (l.sizeCadastral, '${l.num2(v.cadastralAreaHa)} ha'),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
            ]),
          ),
        if (v.cadastralAreaHa > 0 && v.areaHa > 0) ...[
          const SizedBox(height: 4),
          Text(l.plantedShare(l.num0(v.areaHa / v.cadastralAreaHa * 100)),
              style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w700)),
        ],
        if (v.rows.isEmpty || v.rowSpacingM == 0) ...[
          const SizedBox(height: 4),
          Text(l.sizeHow, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        ],
      ]),
    );
  }
}

class _CadastralTile extends StatelessWidget {
  const _CadastralTile({required this.parcel, required this.onTap});
  final CadastralParcel parcel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = parcel;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(children: [
            const Icon(Icons.place_outlined, size: 28, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cadastralTitle(l, c), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text(
                  [
                    if (c.areaM2 > 0) l.areaM2(l.num0(c.areaM2)),
                    if (c.hasLocation) formatLatLon(c.lat!, c.lon!),
                  ].join(' · '),
                  style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600),
                ),
              ]),
            ),
            if (c.hasLocation)
              IconButton(
                iconSize: 26,
                tooltip: l.openInMaps,
                icon: const Icon(Icons.map_outlined, color: AppColors.primary),
                onPressed: () => launchUrl(googleMapsUri(c.lat!, c.lon!), mode: LaunchMode.externalApplication),
              ),
            const Icon(Icons.chevron_right_rounded, size: 28, color: AppColors.muted),
          ]),
        ),
      ),
    );
  }
}

/// „KO Irig, 512/3"
String cadastralTitle(AppLocalizations l, CadastralParcel c) {
  final parts = [
    if (c.municipality.isNotEmpty) l.cadastralMunicipalityShort(c.municipality),
    if (c.number.isNotEmpty) c.number,
  ];
  return parts.isEmpty ? l.cadastralUnnamed : parts.join(', ');
}

// ---------------------------------------------------------------------------
// Redovi

class _RowsResult {
  const _RowsResult({required this.row, this.add, this.from = 0, this.to = 0, this.delete = false});
  final VineRow row;

  /// Dodaj toliko redova na kraj (null: izmena redova from..to).
  final int? add;
  final int from;
  final int to;
  final bool delete;
}

/// Dodavanje redova (više odjednom) ili izmena redova od-do.
class _RowsForm extends StatefulWidget {
  const _RowsForm({
    required this.group,
    required this.rowCount,
    required this.varieties,
    required this.vineSpacingM,
    this.template,
  });

  /// null: dodavanje novih redova.
  final RowGroup? group;
  final int rowCount;
  final List<String> varieties;
  final double vineSpacingM;
  final VineRow? template;

  @override
  State<_RowsForm> createState() => _RowsFormState();
}

class _RowsFormState extends State<_RowsForm> {
  final _count = TextEditingController(text: '1');
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _vines = TextEditingController();
  final _length = TextEditingController();
  final _elevStart = TextEditingController();
  final _elevEnd = TextEditingController();
  final _variety = TextEditingController();
  late String _orientation = widget.template?.orientation ?? '';
  bool _filled = false;

  bool get _adding => widget.group == null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    final l = AppLocalizations.of(context);
    final t = widget.template;
    if (widget.group != null) {
      _from.text = '${widget.group!.from}';
      _to.text = '${widget.group!.to}';
    }
    if (t != null) {
      _variety.text = t.variety;
      _vines.text = t.vines == null ? '' : '${t.vines}';
      _length.text = numberText(l, t.lengthM);
      _elevStart.text = numberText(l, t.elevStartM);
      _elevEnd.text = numberText(l, t.elevEndM);
    }
  }

  @override
  void dispose() {
    for (final c in [_count, _from, _to, _vines, _length, _elevStart, _elevEnd, _variety]) {
      c.dispose();
    }
    super.dispose();
  }

  VineRow? get _row {
    final vines = parseCount(_vines.text);
    final length = parseNumber(_length.text);
    final es = parseNumber(_elevStart.text);
    final ee = parseNumber(_elevEnd.text);
    if (vines == null || length == null || es == null || ee == null) return null;
    return VineRow(
      variety: _variety.text.trim().replaceAll(RegExp(r'\s+'), ' '),
      lengthM: length,
      vines: _vines.text.trim().isEmpty ? null : vines,
      orientation: _orientation,
      elevStartM: _elevStart.text.trim().isEmpty ? null : es,
      elevEndM: _elevEnd.text.trim().isEmpty ? null : ee,
    );
  }

  String? _problem(AppLocalizations l) {
    final r = _row;
    if (r == null) return l.fixFields;
    if (r.lengthM == 0 && (r.vines ?? 0) == 0) return l.rowNeedsLengthOrVines;
    if (r.lengthM == 0 && widget.vineSpacingM == 0) return l.rowNeedsVineSpacing;
    if (_adding) {
      final n = parseCount(_count.text);
      if (n == null || n < 1 || n > 1000) return l.rowCountInvalid;
    } else {
      final from = parseCount(_from.text), to = parseCount(_to.text);
      if (from == null || to == null || from < 1 || to < from || to > widget.rowCount) {
        return l.rowRangeInvalid(widget.rowCount);
      }
    }
    return null;
  }

  void _done({bool delete = false}) {
    final l = AppLocalizations.of(context);
    if (!delete) {
      final p = _problem(l);
      if (p != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(p)));
        return;
      }
    }
    final from = parseCount(_from.text) ?? 0, to = parseCount(_to.text) ?? 0;
    if (delete && (from < 1 || to < from || to > widget.rowCount)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.rowRangeInvalid(widget.rowCount))));
      return;
    }
    Navigator.of(context).pop(_RowsResult(
      row: _row ?? const VineRow(),
      add: _adding ? parseCount(_count.text) : null,
      from: from,
      to: to,
      delete: delete,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = _row;
    final spacing = widget.vineSpacingM;
    String? computed;
    if (r != null && spacing > 0) {
      if (r.lengthM == 0 && (r.vines ?? 0) > 0) computed = l.computedLength(l.num1(r.lengthFor(spacing)));
      if (r.lengthM > 0 && r.vines == null) computed = l.computedVines(r.vinesFor(spacing));
    }
    const gap = SizedBox(height: 12);
    void refresh(String _) => setState(() {});

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(_adding ? l.addRows : l.editRows),
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (_adding)
              NumberField(
                  controller: _count,
                  label: l.howManyRows,
                  suffix: l.rowsUnit,
                  integer: true,
                  helper: l.howManyRowsHint,
                  onChanged: refresh)
            else
              Row(children: [
                Expanded(child: NumberField(controller: _from, label: l.fromRow, integer: true, onChanged: refresh)),
                const SizedBox(width: 10),
                Expanded(child: NumberField(controller: _to, label: l.toRow, integer: true, onChanged: refresh)),
              ]),
            if (!_adding) ...[
              const SizedBox(height: 6),
              Text(l.rangeHint, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
            ],
            const SizedBox(height: 20),
            SectionLabel(l.variety),
            if (widget.varieties.isNotEmpty) ...[
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final v in widget.varieties)
                  ChoiceChip(
                    label: Text(v, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    selected: _variety.text == v,
                    onSelected: (_) => setState(() => _variety.text = v),
                  ),
              ]),
              gap,
            ],
            TextField(
              controller: _variety,
              onChanged: refresh,
              style: const TextStyle(fontSize: 18),
              textCapitalization: TextCapitalization.words,
              decoration: fieldDecoration(l.varietyInRows, hint: l.addVarietyHint),
            ),
            const SizedBox(height: 20),
            SectionLabel(l.rowSize),
            NumberField(controller: _vines, label: l.vinesPerRow, integer: true, onChanged: refresh),
            gap,
            NumberField(controller: _length, label: l.rowLength, suffix: 'm', onChanged: refresh),
            const SizedBox(height: 6),
            Text(
              computed ?? (spacing > 0 ? l.lengthOrVinesHint(l.num2(spacing)) : l.lengthOrVinesNoSpacing),
              style: TextStyle(
                fontSize: 16,
                color: computed != null ? AppColors.primary : AppColors.muted,
                fontWeight: computed != null ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            SectionLabel(l.orientationSection),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final o in [...Orientations.all, ''])
                ChoiceChip(
                  label: Text(o.isEmpty ? l.orientationUnknown : l.orientation(o),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  selected: _orientation == o,
                  onSelected: (_) => setState(() => _orientation = o),
                ),
            ]),
            const SizedBox(height: 20),
            SectionLabel(l.elevationSection),
            Row(children: [
              Expanded(child: NumberField(controller: _elevStart, label: l.elevStart, suffix: 'm', onChanged: refresh)),
              const SizedBox(width: 10),
              Expanded(child: NumberField(controller: _elevEnd, label: l.elevEnd, suffix: 'm', onChanged: refresh)),
            ]),
            const SizedBox(height: 6),
            Text(l.elevationHint, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
            if (!_adding) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.highFg),
                label: Text(l.deleteRows, style: const TextStyle(color: AppColors.highFg)),
                onPressed: () => _done(delete: true),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SaveBar(label: _adding ? l.add : l.apply, onPressed: _done),
    );
  }
}

// ---------------------------------------------------------------------------
// Katastarska parcela

class _CadastralResult {
  const _CadastralResult({this.parcel, this.delete = false});
  final CadastralParcel? parcel;
  final bool delete;
}

class _CadastralForm extends StatefulWidget {
  const _CadastralForm({this.parcel});

  /// null: nova parcela.
  final CadastralParcel? parcel;

  @override
  State<_CadastralForm> createState() => _CadastralFormState();
}

class _CadastralFormState extends State<_CadastralForm> {
  late final _municipality = TextEditingController(text: widget.parcel?.municipality ?? '');
  late final _number = TextEditingController(text: widget.parcel?.number ?? '');
  final _area = TextEditingController();
  late final _coords = TextEditingController(
      text: widget.parcel?.hasLocation ?? false ? formatLatLon(widget.parcel!.lat!, widget.parcel!.lon!) : '');
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    final a = widget.parcel?.areaM2 ?? 0;
    _area.text = a > 0 ? a.round().toString() : '';
  }

  @override
  void dispose() {
    for (final c in [_municipality, _number, _area, _coords]) {
      c.dispose();
    }
    super.dispose();
  }

  (double, double)? get _location => parseLatLon(_coords.text);
  bool get _coordsInvalid => _coords.text.trim().isNotEmpty && _location == null;

  void _done() {
    final l = AppLocalizations.of(context);
    final area = parseNumber(_area.text);
    if (area == null || _coordsInvalid) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.fixFields)));
      return;
    }
    final loc = _location;
    Navigator.of(context).pop(_CadastralResult(
      parcel: CadastralParcel(
        municipality: _municipality.text.trim(),
        number: _number.text.trim(),
        areaM2: area,
        lat: loc?.$1,
        lon: loc?.$2,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final loc = _location;
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l.cadastralParcel),
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextField(
              controller: _municipality,
              style: const TextStyle(fontSize: 18),
              textCapitalization: TextCapitalization.words,
              decoration: fieldDecoration(l.cadastralMunicipality, hint: l.cadastralMunicipalityHint),
            ),
            gap,
            TextField(
              controller: _number,
              style: const TextStyle(fontSize: 18),
              decoration: fieldDecoration(l.cadastralNumber, hint: '1234/5'),
            ),
            gap,
            NumberField(
                controller: _area,
                label: l.cadastralArea,
                suffix: 'm²',
                helper: l.cadastralAreaHint,
                onChanged: (_) => setState(() {})),
            gap,
            TextField(
              controller: _coords,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 18),
              decoration: fieldDecoration(
                l.coordinates,
                hint: '45.17950, 19.93060',
                helper: l.coordinatesHelp,
                error: _coordsInvalid ? l.coordinatesInvalid : null,
              ),
            ),
            if (loc != null) ...[
              gap,
              OutlinedButton.icon(
                icon: const Icon(Icons.map_outlined, color: AppColors.primary),
                label: Text(l.checkOnMap),
                onPressed: () => launchUrl(googleMapsUri(loc.$1, loc.$2), mode: LaunchMode.externalApplication),
              ),
            ],
            if (widget.parcel != null) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.highFg),
                label: Text(l.removeCadastral, style: const TextStyle(color: AppColors.highFg)),
                onPressed: () => Navigator.of(context).pop(const _CadastralResult(delete: true)),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SaveBar(label: l.apply, onPressed: _done),
    );
  }
}
