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
import '../widgets/journal_tools.dart';
import '../widgets/responsive.dart';

/// Podešavanja vinograda: naziv, razmaci, sorte i katastarske parcele.
/// Redovi se menjaju na šemi (VineyardScreen).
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
  late final _plantedYear = TextEditingController(text: widget.vineyard.plantedYear?.toString() ?? '');
  final _newVariety = TextEditingController();
  late final List<String> _varieties = [...widget.vineyard.allVarieties];
  late List<CadastralParcel> _cadastral = [...widget.vineyard.cadastral];
  late final List<VineRow> _rows = [...widget.vineyard.rows];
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
    for (final c in [_name, _plantedYear, _rowSpacing, _vineSpacing, _newVariety]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _vineSpacingM => parseNumber(_vineSpacing.text) ?? 0;

  Vineyard get _current => widget.vineyard.copyWith(
        name: _name.text.trim(),
        plantedYear: () => parsePlantedYear(_plantedYear.text).year,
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

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _tried = true);
    if (_name.text.trim().isEmpty ||
        !parsePlantedYear(_plantedYear.text).ok ||
        parseNumber(_rowSpacing.text) == null ||
        parseNumber(_vineSpacing.text) == null) {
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

  /// Vinograd koji preuzima stanicu, dnevnik i fenofaze kada se obriše
  /// vinograd sa stanicom (isti izbor kao na serveru: najmanji broj).
  Vineyard? _heir(Holding holding) {
    final others = [
      for (final o in holding.vineyards)
        if (o.id != null && o.id != widget.vineyard.id) o
    ]..sort((a, b) => a.id!.compareTo(b.id!));
    return others.isEmpty ? null : others.first;
  }

  /// Vinograd sa stanicom može da se obriše samo ako postoji još neki.
  bool _canDelete(Holding holding) => widget.vineyard.id != null && (!widget.vineyard.main || _heir(holding) != null);

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final heir = widget.vineyard.main ? _heir(repo.holding()) : null;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.deleteVineyardQuestion(widget.vineyard.name)),
        content: Text(heir == null ? l.deleteVineyardHint : l.deleteMainVineyardHint(heir.name)),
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
        title: Text(widget.vineyard.id == null ? l.addVineyard : l.vineyardSettings),
        actions: [
          if (_canDelete(AppScope.of(context).repository.holding()))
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
            gap,
            PlantedYearField(controller: _plantedYear, onChanged: (_) => setState(() {})),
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
                    onDeleted: () async {
                      if (await confirmDelete(context, l.removeVarietyQuestion(name), action: l.removeVariety)) {
                        setState(() => _varieties.remove(name));
                      }
                    },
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
            if (widget.vineyard.id != null) ..._journalSection(context, l),
          ],
        ),
      ),
      bottomNavigationBar: SaveBar(label: l.save, onPressed: _save),
    );
  }
}

extension on _VineyardEditScreenState {
  /// Radovi u ovom vinogradu (izmena, brisanje) i fenofaze po sortama.
  List<Widget> _journalSection(BuildContext context, AppLocalizations l) {
    final repo = AppScope.of(context).repository;
    final saved = repo.holding().vineyard(widget.vineyard.id!);
    if (saved == null) return const [];
    final works = repo.journal().where((e) => e.phase == null && e.inVineyard(saved.id!)).toList();
    return [
      const SizedBox(height: 32),
      SectionLabel(l.worksInVineyard),
      if (works.isEmpty) Text(l.noWorksInVineyard, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
      for (final e in works) ...[
        EntryTile(
          entry: e,
          onTap: () => openEntryEdit(context, e),
          trailing: Column(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              tooltip: l.editEntry,
              icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              onPressed: () => openEntryEdit(context, e),
            ),
            IconButton(
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.highFg),
              onPressed: () => deleteEntryFrom(context, e, saved),
            ),
          ]),
        ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 24),
      SectionLabel(l.phasesByVariety('${repo.now.year}')),
      PhaseTable(vineyard: saved),
    ];
  }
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
            child: LabelValue(
              label: label,
              value: value,
              labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              valueStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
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
                onPressed: () async {
                  final nav = Navigator.of(context);
                  if (await confirmDelete(context, l.removeCadastralQuestion, action: l.removeCadastral)) {
                    nav.pop(const _CadastralResult(delete: true));
                  }
                },
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SaveBar(label: l.apply, onPressed: _done),
    );
  }
}
