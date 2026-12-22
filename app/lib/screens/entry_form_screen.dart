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
import 'preparations_screen.dart';
import 'spray_form_screen.dart';

/// Unos jednog rada. Datum i parcelu popunjava sama aplikacija.
/// Prskanje (zaštita, prihrana preko lista) ima svoj ekran: [SprayFormScreen].
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({super.key, required this.kind, this.product, this.entry});

  final String kind;
  final String? product;

  /// Upis koji se ispravlja (null: novi upis).
  final JournalEntry? entry;

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  late DateTime _date = _today;
  final _note = TextEditingController();
  Set<Place> _places = {};
  bool _ready = false;

  // Đubrenje: đubrivo iz spiska i ukupna količina za izabrana mesta.
  int? _fertId;

  /// Đubrivo koje više nije u spisku (ispravka starog upisa).
  Preparation? _orphan;
  final _amount = TextEditingController();

  /// Jedinica u polju za količinu: kg, t ili L.
  String _amountUnit = 'kg';

  /// Korisnik je sam upisao količinu: ne menjati je pri promeni mesta.
  bool _amountTyped = false;

  /// Zapažanje: bolest → koliko je viđeno (Amounts). Bolest koje nema ovde nije gledana.
  final Map<String, String> _symptoms = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final repo = AppScope.of(context).repository;
    final all = repo.holding().places;
    _places = {...all};
    final e = widget.entry;
    if (e != null) {
      _date = e.date;
      _note.text = e.note ?? '';
      for (final s in e.symptoms) {
        _symptoms[s.disease] = s.amount;
      }
      if (e.places.isNotEmpty) _places = {...e.places.where(all.contains)};
    }
    if (_isFertilizing) _initFertilizer(e);
  }

  List<Preparation> get _fertilizers =>
      AppScope.of(context).repository.preparations().where((p) => p.isFertilizer).toList();

  Preparation? get _fert => _fertilizers.where((p) => p.id == _fertId).firstOrNull ?? _orphan;

  void _initFertilizer(JournalEntry? e) {
    final ferts = _fertilizers;
    if (e == null) {
      // Predlog: đubrivo iz poslednjeg đubrenja, inače prvo iz spiska.
      final last = AppScope.of(context)
          .repository
          .journal()
          .where((x) => x.kind == Kinds.fertilizing && x.items.isNotEmpty)
          .fold<JournalEntry?>(null, (a, x) => a == null || x.date.isAfter(a.date) ? x : a);
      final id = last?.items.first.productId;
      _fertId = ferts.any((p) => p.id == id) ? id : ferts.firstOrNull?.id;
      _suggestAmount();
      return;
    }
    if (e.items.isNotEmpty) {
      final i = e.items.first;
      final p = ferts.where((p) => p.id == i.productId).firstOrNull ?? ferts.where((p) => p.name == i.name).firstOrNull;
      if (p != null) {
        _fertId = p.id;
      } else {
        _orphan = Preparation(
            name: i.name,
            category: PrepCategories.fertilizer,
            unit: i.unit,
            nPct: i.nPct,
            pPct: i.pPct,
            kPct: i.kPct,
            caPct: i.caPct,
            mgPct: i.mgPct,
            sPct: i.sPct,
            omPct: i.omPct);
      }
      _setAmount(i.amount > 0 ? i.amount : i.doseHa * _area, i.unit);
    } else {
      // Upis pre spiska đubriva: šifra i doza po hektaru.
      final p = ferts.where((p) => p.code.isNotEmpty && p.code == e.product).firstOrNull;
      _fertId = p?.id ?? ferts.firstOrNull?.id;
      final f = Fertilizer.all.where((f) => f.code == e.product).firstOrNull;
      if (p == null && f != null) {
        _orphan = Preparation(
            name: AppLocalizations.of(context).product(f.code),
            category: PrepCategories.fertilizer,
            nPct: (e.nShare ?? f.nPercent / 100) * 100);
        _fertId = null;
      }
      _setAmount((e.doseKgHa ?? 0) * _area, 'kg');
    }
    _amountTyped = true;
  }

  /// Količina u kg (ili L) iz polja; null ako nije broj.
  double? get _amountKg {
    final v = parseNumber(_amount.text);
    return v == null ? null : (_amountUnit == 't' ? v * 1000 : v);
  }

  void _setAmount(double kg, String unit) {
    final l = AppLocalizations.of(context);
    if (unit == 'L') {
      _amountUnit = 'L';
    } else {
      _amountUnit = kg >= 1000 ? 't' : 'kg';
    }
    _amount.text = numberText(l, _amountUnit == 't' ? kg / 1000 : kg);
  }

  /// Predlog količine iz uobičajene količine po hektaru i površine.
  void _suggestAmount() {
    final f = _fert;
    if (f == null) return;
    final kg = f.doseHa * _area;
    _setAmount(kg >= 1000 ? (kg / 100).roundToDouble() * 100 : kg.roundToDouble(), f.unit);
  }

  Future<void> _newFertilizer() async {
    final before = {for (final p in _fertilizers) p.id};
    final name = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => const PreparationEditScreen(category: PrepCategories.fertilizer)));
    if (name == null || !mounted) return;
    final added = _fertilizers.where((p) => !before.contains(p.id) && p.name == name).firstOrNull ??
        _fertilizers.where((p) => !before.contains(p.id)).firstOrNull;
    if (added == null) return;
    setState(() {
      _fertId = added.id;
      _orphan = null;
      _amountTyped = false;
      _suggestAmount();
    });
  }

  Future<void> _editFertilizer(Preparation p) async {
    await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => PreparationEditScreen(preparation: p)));
    if (!mounted) return;
    setState(() {
      if (!_fertilizers.any((x) => x.id == _fertId)) _fertId = _fertilizers.firstOrNull?.id;
    });
  }

  /// Površina izabranih sorti (bez sorti: ceo posed).
  double get _area {
    final repo = AppScope.of(context).repository;
    final h = repo.holding();
    return h.places.isEmpty ? repo.parcel().areaHa : h.areaOf(_places);
  }

  /// Oznaka fenofaze je isto zapažanje, ali bez pitanja o bolestima.
  bool get _asksSymptoms => widget.kind == Kinds.observation && widget.entry?.phase == null;

  bool get _isFertilizing => widget.kind == Kinds.fertilizing;

  DateTime get _today {
    final n = AppScope.of(context).repository.now;
    return DateTime(n.year, n.month, n.day);
  }

  /// Kalendar: od danas do godinu dana unazad.
  Future<void> _pickDate() async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year - 1, today.month, today.day),
      lastDate: today,
      helpText: AppLocalizations.of(context).pickDate,
    );
    if (picked != null) setState(() => _date = picked);
  }

  String _dateLabel(AppLocalizations l) {
    final days = _today.difference(_date).inDays;
    if (days == 0) return l.today;
    if (days == 1) return l.yesterday;
    return l.dayMonthYear(_date);
  }

  @override
  void dispose() {
    _note.dispose();
    _amount.dispose();
    super.dispose();
  }

  bool get _fertOk => _fert != null && (_amountKg ?? 0) > 0;

  void _save() {
    final repo = AppScope.of(context).repository;
    final note = _note.text.trim();
    final old = widget.entry;
    final area = _area;
    final fert = _isFertilizing ? _fert : null;
    final e = JournalEntry(
      id: old?.id,
      kind: widget.kind,
      date: _date,
      product: fert != null ? null : old?.product,
      doseKgHa: fert != null ? null : old?.doseKgHa,
      nShare: fert != null ? null : old?.nShare,
      items: fert != null ? [SprayItem.of(fert, amount: _amountKg!, areaHa: area, waterL: 0)] : old?.items ?? const [],
      areaHa: fert != null ? (area > 0 ? area : null) : old?.areaHa,
      waterL: old?.waterL,
      note: note.isEmpty ? null : note,
      phase: old?.phase,
      places: orderedPlaces(repo.holding(), _places),
      symptoms: [
        for (final d in Targets.all)
          if (_symptoms[d] != null) Symptom(d, _symptoms[d]!),
      ],
    );
    old == null ? repo.add(e) : repo.update(e);
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.saved)));
    Navigator.of(context).pop();
  }

  /// Zapažanje: za svaku bolest nema, malo ili mnogo. Ponovni dodir poništava izbor.
  List<Widget> _symptomChoice(AppLocalizations l) {
    const muted = TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600);
    return [
      SectionLabel(l.symptomsTitle),
      Text(l.symptomsHint, style: muted),
      const SizedBox(height: 12),
      for (final d in Targets.all) ...[
        Text(l.disease(d), style: Theme.of(context).textTheme.titleMedium),
        Text(l.diseaseSign(d), style: muted),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final a in Amounts.all)
            ChoiceChip(
              key: ValueKey('$d-$a'),
              label: Text(l.amountSeen(a), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              selected: _symptoms[d] == a,
              showCheckmark: false,
              onSelected: (on) => setState(() => on ? _symptoms[d] = a : _symptoms.remove(d)),
            ),
        ]),
        const SizedBox(height: 14),
      ],
    ];
  }

  /// Đubrenje, prvi deo: koje đubrivo (iz spiska, novo ili izmena sastava).
  List<Widget> _fertilizerChoice(AppLocalizations l) {
    const muted = TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600);
    final ferts = [..._fertilizers, if (_orphan != null) _orphan!];
    final sel = _fert;
    final summary = sel == null ? '' : preparationSummary(l, sel);
    return [
      SectionLabel(l.fertWhich),
      if (ferts.isEmpty)
        Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(l.fertNoneYet, style: muted))
      else
        TileGrid(
          spacing: 10,
          minHeight: 56,
          children: [
            for (final f in ferts)
              ChoiceButton(
                label: f.name,
                selected: identical(f, sel) || (f.id != null && f.id == sel?.id),
                onTap: () => setState(() {
                  _fertId = f.id;
                  if (f.id != null) _orphan = null;
                  _amountTyped = false;
                  _suggestAmount();
                }),
              ),
          ],
        ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, kTouch)),
          icon: const Icon(Icons.add_rounded),
          label: Text(l.newFertilizer),
          onPressed: _newFertilizer,
        ),
        if (sel?.id != null)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, kTouch)),
            icon: const Icon(Icons.edit_outlined),
            label: Text(l.fertEditComposition),
            onPressed: () => _editFertilizer(sel!),
          ),
      ]),
      if (sel != null) ...[
        const SizedBox(height: 8),
        Text(summary.isEmpty ? l.fertNoComposition : summary, style: muted),
      ],
      const SizedBox(height: 20),
    ];
  }

  /// Đubrenje, drugi deo: ukupna količina za izabrano i šta to znači po hektaru.
  List<Widget> _fertilizerAmount(AppLocalizations l) {
    final sel = _fert;
    if (sel == null) return const [];
    const muted = TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600);
    final area = _area;
    final kg = _amountKg ?? 0;
    final doseHa = area > 0 ? kg / area : 0.0;
    final perHa = l.nutrientsPerHa(sel, doseHa);
    final liquid = sel.unit == 'L';
    return [
      SectionLabel(l.fertHowMuch),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: NumberField(
            controller: _amount,
            label: l.fertAmount,
            suffix: _amountUnit,
            onChanged: (_) => setState(() => _amountTyped = true),
          ),
        ),
        if (!liquid) ...[
          const SizedBox(width: 10),
          SegmentedButton<String>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              minimumSize: const Size(0, 58),
              textStyle: const TextStyle(fontFamily: kFont, fontSize: 18, fontWeight: FontWeight.w700),
            ),
            segments: [
              const ButtonSegment(value: 'kg', label: Text('kg')),
              ButtonSegment(value: 't', label: Text(l.unitTonnes)),
            ],
            selected: {_amountUnit},
            // Broj u polju ostaje, menja se samo jedinica (upisano 500, izabrano kg).
            onSelectionChanged: (s) => setState(() {
              _amountUnit = s.first;
              _amountTyped = true;
            }),
          ),
        ],
      ]),
      if (kg > 0 || area <= 0) ...[
        const SizedBox(height: 8),
        Text(area > 0 ? l.fertPerHa(l.fertAmountText(doseHa, sel.unit), l.num2(area)) : l.fertNoArea, style: muted),
      ],
      if (area > 0 && kg > 0 && perHa.isNotEmpty) ...[
        const SizedBox(height: 12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.fertAddedPerHa, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(perHa, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ]),
        ),
      ],
      const SizedBox(height: 20),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.kind == Kinds.protection) return SprayFormScreen(product: widget.product, entry: widget.entry);
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final pick = repo.holding().places.length > 1;
    final canSave = !(_places.isEmpty && pick) && (!_isFertilizing || _fertOk);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l.kind(widget.kind)),
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            if (_isFertilizing) ..._fertilizerChoice(l),
            if (_asksSymptoms) ..._symptomChoice(l),
            Wrap(spacing: 8, runSpacing: 8, children: [
              InfoChip(
                icon: Icons.calendar_today_rounded,
                label: _dateLabel(l),
                tooltip: l.pickDate,
                onTap: _pickDate,
              ),
              if (!pick) InfoChip(icon: Icons.place_outlined, label: l.wholeParcel),
            ]),
            if (pick) ...[
              const SizedBox(height: 16),
              PlacePicker(
                  title: _symptoms.isEmpty ? l.whereDone : l.whereSeen,
                  selected: _places,
                  onChanged: (p) => setState(() {
                        _places = p;
                        if (_isFertilizing && !_amountTyped) _suggestAmount();
                      })),
            ],
            const SizedBox(height: 16),
            if (_isFertilizing) ..._fertilizerAmount(l),
            TextField(
              controller: _note,
              minLines: 1,
              maxLines: 3,
              style: const TextStyle(fontSize: 18),
              decoration: InputDecoration(
                labelText: l.note,
                hintText: l.noteHint,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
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
              onPressed: canSave ? _save : null,
              child: Text(l.save),
            ),
          ),
        ),
      ),
    );
  }
}

class ValueStepper extends StatelessWidget {
  const ValueStepper(
      {super.key,
      required this.value,
      required this.unit,
      required this.onLess,
      required this.onMore,
      this.big = true});

  final String value;
  final String unit;
  final VoidCallback? onLess;
  final VoidCallback? onMore;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Panel(
      padding: const EdgeInsets.all(10),
      radius: 20,
      child: Row(children: [
        StepButton(icon: Icons.remove_rounded, label: l.less, onTap: onLess),
        Expanded(
          child: Column(children: [
            Text(value, style: TextStyle(fontSize: big ? 38 : 30, fontWeight: FontWeight.w800, height: 1)),
            Text(unit, style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600)),
          ]),
        ),
        StepButton(icon: Icons.add_rounded, label: l.more, onTap: onMore),
      ]),
    );
  }
}

class ChoiceButton extends StatelessWidget {
  const ChoiceButton({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          backgroundColor: selected ? AppColors.primarySoft : AppColors.surface,
          side: BorderSide(color: selected ? AppColors.primary : AppColors.outline, width: selected ? 3 : 2),
          textStyle:
              TextStyle(fontFamily: kFont, fontSize: 19, fontWeight: selected ? FontWeight.w800 : FontWeight.w700),
        ),
        onPressed: onTap,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (selected) ...[
            const Icon(Icons.check_rounded, color: AppColors.primary, size: 24),
            const SizedBox(width: 6)
          ],
          Flexible(child: Text(label, textAlign: TextAlign.center, maxLines: 2)),
        ]),
      );
}

class StepButton extends StatelessWidget {
  const StepButton({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 72,
        height: 72,
        child: IconButton.filledTonal(
          style: IconButton.styleFrom(
            backgroundColor: AppColors.chip,
            foregroundColor: AppColors.ink,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          iconSize: 32,
          tooltip: label,
          icon: Icon(icon),
          onPressed: onTap,
        ),
      );
}

class CopperBar extends StatelessWidget {
  const CopperBar({super.key, required this.parcel, required this.adding});

  final Parcel parcel;
  final double adding;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final limit = parcel.copperLimitKgHa;
    final used = parcel.copperUsedKgHa;
    final after = used + adding;
    final left = (limit - after).clamp(0.0, limit);
    final over = after > limit;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LabelValue(
          label: l.copperThisYear,
          value: l.copperOfLimit(l.num1(after), l.num1(limit)),
          labelStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          valueStyle:
              TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: over ? AppColors.highFg : AppColors.ink),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 14,
            child: LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth;
              final a = (used / limit).clamp(0.0, 1.0) * w;
              final b = (after / limit).clamp(0.0, 1.0) * w - a;
              return Stack(children: [
                Container(color: AppColors.chip),
                Container(width: a, color: AppColors.primary),
                Positioned(
                    left: a,
                    child: Container(width: b, height: 14, color: over ? AppColors.alarm : AppColors.primaryLight)),
              ]);
            }),
          ),
        ),
        const SizedBox(height: 10),
        Text(l.copperLeft(l.num1(left)),
            style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class InfoChip extends StatelessWidget {
  const InfoChip({super.key, required this.icon, required this.label, this.onTap, this.tooltip});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final chip = Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 20),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      if (onTap != null) ...[const SizedBox(width: 4), const Icon(Icons.arrow_drop_down_rounded, size: 26)],
    ]);
    if (onTap == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(999)),
        child: chip,
      );
    }
    // Može da se dodirne: istaknuto ivicom i dovoljno veliko za rukavice.
    return Tooltip(
      message: tooltip ?? label,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, kTouch),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.primary, width: 2),
        ),
        onPressed: onTap,
        child: chip,
      ),
    );
  }
}
