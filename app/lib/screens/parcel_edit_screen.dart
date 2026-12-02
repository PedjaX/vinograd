import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../data/coordinates.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';

/// Izmena parcele: naziv, redovi i razmaci (površina se računa sama),
/// sorte i položaj (katastar i koordinate sa Google mapa).
class ParcelEditScreen extends StatefulWidget {
  const ParcelEditScreen({super.key, required this.parcel});

  final Parcel parcel;

  @override
  State<ParcelEditScreen> createState() => _ParcelEditScreenState();
}

/// Broj iz polja: prihvata i zarez i tačku (2,5 ili 2.5). Prazno je 0.
double? parseNumber(String s) {
  final t = s.trim().replaceAll(' ', '').replaceAll(',', '.');
  if (t.isEmpty) return 0;
  final v = double.tryParse(t);
  return v == null || v < 0 ? null : v;
}

class _ParcelEditScreenState extends State<ParcelEditScreen> {
  late final _name = TextEditingController(text: widget.parcel.name);
  late final _rows = TextEditingController(text: widget.parcel.rows > 0 ? '${widget.parcel.rows}' : '');
  // Decimalni zarez zavisi od jezika, pa se ova polja popunjavaju u didChangeDependencies.
  final _rowLength = TextEditingController();
  final _rowSpacing = TextEditingController();
  final _vineSpacing = TextEditingController();
  bool _filled = false;
  late final _municipality = TextEditingController(text: widget.parcel.cadastralMunicipality);
  late final _number = TextEditingController(text: widget.parcel.cadastralNumber);
  late final _coords = TextEditingController(
      text: widget.parcel.hasLocation ? formatLatLon(widget.parcel.lat!, widget.parcel.lon!) : '');
  final _newVariety = TextEditingController();
  late final List<String> _varieties = [...widget.parcel.varieties];
  bool _tried = false;

  String _fmt(double v) {
    if (v <= 0) return '';
    final s = v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
    return AppLocalizations.of(context).localeName.startsWith('en') ? s : s.replaceAll('.', ',');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    _rowLength.text = _fmt(widget.parcel.rowLengthM);
    _rowSpacing.text = _fmt(widget.parcel.rowSpacingM);
    _vineSpacing.text = _fmt(widget.parcel.vineSpacingM);
  }

  @override
  void initState() {
    super.initState();
    for (final c in [_rows, _rowLength, _rowSpacing, _vineSpacing, _coords, _name]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _rows,
      _rowLength,
      _rowSpacing,
      _vineSpacing,
      _municipality,
      _number,
      _coords,
      _newVariety
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _rowsValue {
    final t = _rows.text.trim();
    if (t.isEmpty) return 0;
    final v = int.tryParse(t);
    return v == null || v < 0 ? null : v;
  }

  (double, double)? get _location => parseLatLon(_coords.text);
  bool get _coordsInvalid => _coords.text.trim().isNotEmpty && _location == null;

  void _addVariety() {
    final v = _newVariety.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (v.isEmpty) return;
    setState(() {
      if (!_varieties.any((x) => x.toLowerCase() == v.toLowerCase())) _varieties.add(v);
      _newVariety.clear();
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _tried = true);
    final rows = _rowsValue;
    final length = parseNumber(_rowLength.text);
    final spacing = parseNumber(_rowSpacing.text);
    final vine = parseNumber(_vineSpacing.text);
    if (_name.text.trim().isEmpty ||
        rows == null ||
        length == null ||
        spacing == null ||
        vine == null ||
        _coordsInvalid) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.fixFields)));
      return;
    }
    if (_newVariety.text.trim().isNotEmpty) _addVariety();
    final loc = _location;
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    final p = widget.parcel.edited(
      name: _name.text.trim(),
      rows: rows,
      rowLengthM: length,
      rowSpacingM: spacing,
      vineSpacingM: vine,
      varieties: List.unmodifiable(_varieties),
      cadastralMunicipality: _municipality.text.trim(),
      cadastralNumber: _number.text.trim(),
      lat: loc?.$1,
      lon: loc?.$2,
    );
    Navigator.of(context).pop();
    await repo.updateParcel(p);
    final err = repo.takeSaveError();
    messenger.showSnackBar(SnackBar(content: Text(err == null ? l.parcelSaved : l.notSaved(err))));
  }

  InputDecoration _decoration(String label, {String? hint, String? suffix, String? error, String? helper}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        errorText: error,
        helperText: helper,
        helperMaxLines: 5,
        helperStyle: const TextStyle(fontSize: 15, color: AppColors.muted),
        errorMaxLines: 3,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      );

  Widget _numberField(TextEditingController c, String label, String suffix, {bool integer = false, String? hint}) {
    final l = AppLocalizations.of(context);
    final bad = integer ? _rowsValue == null : parseNumber(c.text) == null;
    return TextField(
      controller: c,
      keyboardType: TextInputType.numberWithOptions(decimal: !integer),
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      decoration: _decoration(label, suffix: suffix, hint: hint, error: bad ? l.badNumber : null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = _rowsValue ?? 0;
    final length = parseNumber(_rowLength.text) ?? 0;
    final spacing = parseNumber(_rowSpacing.text) ?? 0;
    final vine = parseNumber(_vineSpacing.text) ?? 0;
    final preview = widget.parcel.edited(
      name: '',
      rows: rows,
      rowLengthM: length,
      rowSpacingM: spacing,
      vineSpacingM: vine,
      varieties: const [],
      cadastralMunicipality: '',
      cadastralNumber: '',
      lat: null,
      lon: null,
    );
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
        title: Text(l.editParcel),
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextField(
              controller: _name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              textCapitalization: TextCapitalization.sentences,
              decoration:
                  _decoration(l.parcelName, error: _tried && _name.text.trim().isEmpty ? l.parcelNameRequired : null),
            ),
            const SizedBox(height: 20),
            SectionLabel(l.areaSection),
            _numberField(_rows, l.rowCount, l.rowsUnit, integer: true),
            gap,
            _numberField(_rowLength, l.rowLength, 'm'),
            gap,
            _numberField(_rowSpacing, l.rowSpacing, 'm', hint: l.rowSpacingHint),
            gap,
            _numberField(_vineSpacing, l.vineSpacing, 'm', hint: l.optional),
            gap,
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.square_foot_rounded, color: AppColors.primary, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    preview.areaHa > 0
                        ? [
                            l.areaResult(l.num2(preview.areaHa),
                                NumberFormat.decimalPattern(l.localeName).format((preview.areaHa * 10000).round())),
                            if (preview.vines > 0) l.vinesAbout(preview.vines),
                          ].join(' · ')
                        : l.areaHow,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 24),
            SectionLabel(l.varieties),
            if (_varieties.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(l.noVarieties, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
              ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final v in _varieties)
                InputChip(
                  label: Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  backgroundColor: AppColors.surface,
                  deleteIcon: const Icon(Icons.close_rounded, size: 22),
                  deleteButtonTooltipMessage: l.removeVariety,
                  onDeleted: () => setState(() => _varieties.remove(v)),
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
                  decoration: _decoration(l.addVariety, hint: l.addVarietyHint),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 58,
                child: OutlinedButton(onPressed: _addVariety, child: Text(l.add)),
              ),
            ]),
            const SizedBox(height: 24),
            SectionLabel(l.locationSection),
            TextField(
              controller: _municipality,
              style: const TextStyle(fontSize: 18),
              textCapitalization: TextCapitalization.words,
              decoration: _decoration(l.cadastralMunicipality, hint: l.cadastralMunicipalityHint),
            ),
            gap,
            TextField(
              controller: _number,
              style: const TextStyle(fontSize: 18),
              decoration: _decoration(l.cadastralNumber, hint: '1234/5'),
            ),
            gap,
            TextField(
              controller: _coords,
              style: const TextStyle(fontSize: 18),
              decoration: _decoration(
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
            const SizedBox(height: 8),
            Text(l.cadastreNote, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: CenteredBox(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(68)),
              onPressed: _save,
              child: Text(l.save),
            ),
          ),
        ),
      ),
    );
  }
}
