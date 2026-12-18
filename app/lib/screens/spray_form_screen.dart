import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/forms.dart';
import '../widgets/place_picker.dart';
import '../widgets/responsive.dart';
import 'entry_form_screen.dart';
import 'preparations_screen.dart';

/// Upis prskanja: koliko vode, šta je sve u rezervoaru i na kojoj površini.
/// Iz toga se računa doza po hektaru, koncentracija i bakar.
class SprayFormScreen extends StatefulWidget {
  const SprayFormScreen({super.key, this.product, this.entry});

  /// Šifra iz saveta (bakar, sumpor, bakar_sumpor, ...): taj preparat je već u rezervoaru.
  final String? product;

  /// Upis koji se ispravlja (null: novi upis).
  final JournalEntry? entry;

  @override
  State<SprayFormScreen> createState() => _SprayFormScreenState();
}

/// Jedan preparat u rezervoaru dok se upisuje.
class _Row {
  _Row(this.prep, this.controller, this.small);
  final Preparation prep;
  final TextEditingController controller;

  /// Količina u gramima ili mililitrima.
  bool small;

  /// Upisana količina u kg ili L (null: nije broj).
  double? get amount {
    final v = parseNumber(controller.text);
    return v == null ? null : (small ? v / 1000 : v);
  }
}

class _SprayFormScreenState extends State<SprayFormScreen> {
  DateTime? _date;
  Set<Place> _places = {};
  double? _areaOverride;
  final _water = TextEditingController();
  final _note = TextEditingController();
  final List<_Row> _rows = [];
  bool _suggested = false;
  bool _ready = false;

  DateTime get _today {
    final n = AppScope.of(context).repository.now;
    return DateTime(n.year, n.month, n.day);
  }

  double get _area {
    if (_areaOverride != null) return _areaOverride!;
    final h = AppScope.of(context).repository.holding();
    if (h.places.isEmpty) return AppScope.of(context).repository.parcel().areaHa;
    return h.areaOf(_places);
  }

  double get _waterL => parseNumber(_water.text) ?? 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final repo = AppScope.of(context).repository;
    _date = _today;
    _places = {...repo.holding().places};
    final old = widget.entry;
    if (old != null) {
      _fill(old);
      return;
    }
    // Voda: koliko po hektaru prošli put.
    final last = repo.lastOf(Kinds.protection);
    final area = _area;
    if (last != null && (last.waterL ?? 0) > 0 && (last.areaHa ?? 0) > 0 && area > 0) {
      final w = (last.waterL! / last.areaHa! * area / 10).round() * 10.0;
      if (w > 0) _water.text = numberText(AppLocalizations.of(context), w);
    }
    final codes = switch (widget.product) {
      Products.copperSulfur => [Products.copper, Products.sulfur],
      null || Products.other => <String>[],
      final c => [c],
    };
    for (final c in codes) {
      final p = repo.preparations().where((p) => p.code == c).firstOrNull;
      if (p != null) _addRow(p, notify: false);
    }
  }

  /// Ispravka: sve iz upisa, a preparati sa istom količinom.
  void _fill(JournalEntry e) {
    final repo = AppScope.of(context).repository;
    final l = AppLocalizations.of(context);
    _date = e.date;
    final all = repo.holding().places;
    if (e.places.isNotEmpty) _places = {...e.places.where(all.contains)};
    if (e.areaHa != null && (e.areaHa! - _area).abs() > 0.005) _areaOverride = e.areaHa;
    if ((e.waterL ?? 0) > 0) _water.text = numberText(l, e.waterL!);
    _note.text = e.note ?? '';
    for (final i in e.items) {
      final p = repo.preparations().where((p) => i.productId != null && p.id == i.productId).firstOrNull ??
          Preparation(
            id: i.productId,
            code: i.code ?? '',
            name: i.name,
            category: i.category.isEmpty ? PrepCategories.other : i.category,
            unit: i.unit,
            activeSubstance: i.activeSubstance,
            copperPct: i.copperPct,
            nPct: i.nPct,
            phiDays: i.phiDays,
            targets: i.targets,
          );
      final amount = i.amount > 0 ? i.amount : i.doseHa * (e.areaHa ?? 0);
      final small = amount > 0 && amount < 1;
      final shown = small ? (amount * 1000).roundToDouble() : (amount * 100 + 1e-9).round() / 100;
      _rows.add(_Row(p, TextEditingController(text: numberText(l, shown)), small));
    }
  }

  @override
  void dispose() {
    _water.dispose();
    _note.dispose();
    for (final r in _rows) {
      r.controller.dispose();
    }
    super.dispose();
  }

  void _addRow(Preparation p, {bool notify = true}) {
    final l = AppLocalizations.of(context);
    final amount = p.suggestAmount(waterL: _waterL, areaHa: _area);
    final small = amount > 0 && amount < 1;
    final shown = small ? (amount * 1000).roundToDouble() : (amount * 100 + 1e-9).round() / 100;
    final row = _Row(p, TextEditingController(text: numberText(l, shown)), small);
    if (amount > 0) _suggested = true;
    if (notify) {
      setState(() => _rows.add(row));
    } else {
      _rows.add(row);
    }
  }

  Future<void> _pickDate() async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date!,
      firstDate: DateTime(today.year - 1, today.month, today.day),
      lastDate: today,
      helpText: AppLocalizations.of(context).pickDate,
    );
    if (picked != null) setState(() => _date = picked);
  }

  String _dateLabel(AppLocalizations l) {
    final days = _today.difference(_date!).inDays;
    if (days == 0) return l.today;
    if (days == 1) return l.yesterday;
    return l.dayMonthYear(_date!);
  }

  Future<void> _editArea() async {
    final l = AppLocalizations.of(context);
    final c = TextEditingController(text: numberText(l, _area));
    final v = await showDialog<double>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.sprayAreaLabel),
        content: NumberField(controller: c, label: l.sprayAreaLabel, suffix: 'ha'),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.of(d).pop(parseNumber(c.text)), child: Text(l.apply)),
        ],
      ),
    );
    c.dispose();
    if (v != null && v > 0) setState(() => _areaOverride = v);
  }

  Future<void> _pickPreparation() async {
    final l = AppLocalizations.of(context);
    final p = await showModalBottomSheet<Preparation>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, scroll) {
          final preps = AppScope.of(context).repository.preparations();
          return ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            Text(l.pickPreparation, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final cat in PrepCategories.sprayable)
              if (preps.any((p) => p.category == cat)) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Text(l.category(cat), style: Theme.of(context).textTheme.labelLarge),
                ),
                for (final p in preps.where((p) => p.category == cat))
                  ListTile(
                    minTileHeight: 56,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Icon(_categoryIcon(cat), color: AppColors.primary),
                    title: Text(p.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    subtitle: preparationSummary(l, p).isEmpty
                        ? null
                        : Text(preparationSummary(l, p), style: const TextStyle(fontSize: 15, color: AppColors.muted)),
                    onTap: () => Navigator.of(sheet).pop(p),
                  ),
              ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.edit_note_rounded),
              label: Text(l.editLibrary),
              onPressed: () {
                Navigator.of(sheet).pop();
                Navigator.of(this.context).push(MaterialPageRoute(builder: (_) => const PreparationsScreen()));
              },
            ),
          ]);
        },
      ),
    );
    if (p != null && mounted) _addRow(p);
  }

  bool get _valid =>
      (_places.isNotEmpty || AppScope.of(context).repository.holding().places.isEmpty) &&
      _rows.isNotEmpty &&
      _rows.every((r) => r.amount != null) &&
      _area > 0 &&
      parseNumber(_water.text) != null;

  void _save() {
    final repo = AppScope.of(context).repository;
    final area = _area;
    final water = _waterL;
    final note = _note.text.trim();
    final e = JournalEntry(
      id: widget.entry?.id,
      kind: Kinds.protection,
      date: _date!,
      areaHa: area,
      waterL: water > 0 ? water : null,
      items: [for (final r in _rows) SprayItem.of(r.prep, amount: r.amount ?? 0, areaHa: area, waterL: water)],
      note: note.isEmpty ? null : note,
      places: orderedPlaces(repo.holding(), _places),
    );
    widget.entry == null ? repo.add(e) : repo.update(e);
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.saved)));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final parcel = repo.parcel();
    final area = _area;
    final water = _waterL;
    const muted = TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600);
    final items = [
      for (final r in _rows) SprayItem.of(r.prep, amount: r.amount ?? 0, areaHa: area, waterL: water),
    ];
    final copper = items.fold(0.0, (a, i) => a + i.copperKgHa);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l.kind(Kinds.protection)),
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              InfoChip(icon: Icons.calendar_today_rounded, label: _dateLabel(l), tooltip: l.pickDate, onTap: _pickDate),
              InfoChip(
                icon: Icons.place_outlined,
                label: l.sprayArea(l.num2(area)),
                tooltip: l.sprayAreaLabel,
                onTap: _editArea,
              ),
            ]),
            const SizedBox(height: 16),
            PlacePicker(
                title: l.sprayWhere,
                selected: _places,
                onChanged: (p) => setState(() {
                      _places = p;
                      _areaOverride = null;
                    })),
            if (area <= 0) ...[
              const SizedBox(height: 8),
              Text(l.sprayAreaMissing,
                  style: const TextStyle(fontSize: 16, color: AppColors.highFg, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 20),
            SectionLabel(l.waterTitle),
            NumberField(
              controller: _water,
              label: l.waterTotal,
              suffix: 'L',
              hint: '200',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 6),
            Text(water > 0 && area > 0 ? l.waterPerHa(l.numMax(water / area, 0)) : l.waterHint, style: muted),
            const SizedBox(height: 20),
            SectionLabel(l.tankTitle),
            for (final (i, r) in _rows.indexed) ...[
              _RowCard(
                row: r,
                item: items[i],
                onChanged: () => setState(() {}),
                onRemove: () async {
                  final r = _rows[i];
                  if (!await confirmDelete(context, l.removeItemQuestion(items[i].name), action: l.removeItem)) return;
                  if (!mounted || !_rows.contains(r)) return;
                  setState(() => _rows.remove(r));
                  r.controller.dispose();
                },
              ),
              const SizedBox(height: 10),
            ],
            if (_rows.isEmpty) ...[Text(l.tankEmpty, style: muted), const SizedBox(height: 10)],
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(kTouch)),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.addPreparation),
              onPressed: _pickPreparation,
            ),
            if (_suggested && _rows.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(l.suggestedAmount, style: muted),
            ],
            if (copper > 0) ...[
              const SizedBox(height: 20),
              CopperBar(parcel: parcel, adding: copper),
            ],
            if (_rows.isNotEmpty && items.every((i) => i.targets.isEmpty)) ...[
              const SizedBox(height: 16),
              Panel(child: Text(l.noDiseaseProtection, style: muted)),
            ],
            const SizedBox(height: 20),
            TextField(
              controller: _note,
              minLines: 1,
              maxLines: 3,
              style: const TextStyle(fontSize: 18),
              decoration: fieldDecoration(l.note, hint: l.noteHint),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: CenteredBox(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(68)),
              onPressed: _valid ? _save : null,
              child: Text(l.save),
            ),
          ),
        ),
      ),
    );
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({required this.row, required this.item, required this.onChanged, required this.onRemove});

  final _Row row;
  final SprayItem item;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = row.prep;
    final big = p.liquid ? 'L' : 'kg';
    final small = p.liquid ? 'ml' : 'g';
    final stats = [
      if (item.doseHa > 0) '${l.numMax(item.doseHa)} ${p.unit}/ha',
      if (item.concentrationPct > 0) l.sprayConcentration(l.numMax(item.concentrationPct)),
      if (item.copperKgHa > 0) l.sprayCopper(l.numMax(item.copperKgHa)),
      if (item.nitrogenKgHa >= 0.01) l.sprayNitrogen(l.numMax(item.nitrogenKgHa)),
    ];
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(_categoryIcon(p.category), color: AppColors.primary, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              Text(l.category(p.category), style: const TextStyle(fontSize: 14, color: AppColors.muted)),
            ]),
          ),
          IconButton(
            tooltip: l.removeItem,
            icon: const Icon(Icons.close_rounded, size: 28),
            onPressed: onRemove,
          ),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: NumberField(controller: row.controller, label: l.amountLabel, onChanged: (_) => onChanged()),
          ),
          const SizedBox(width: 8),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              minimumSize: const Size(0, kTouch),
              textStyle: const TextStyle(fontFamily: kFont, fontSize: 17, fontWeight: FontWeight.w700),
            ),
            segments: [
              ButtonSegment(value: true, label: Text(small)),
              ButtonSegment(value: false, label: Text(big)),
            ],
            selected: {row.small},
            onSelectionChanged: (s) {
              row.small = s.first;
              onChanged();
            },
          ),
        ]),
        if (stats.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(stats.join(' · '), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ],
        if (p.category == PrepCategories.homemade && p.recipe.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(p.recipe,
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
              maxLines: 4,
              overflow: TextOverflow.ellipsis),
        ],
      ]),
    );
  }
}

IconData _categoryIcon(String c) => categoryIcon(c);
