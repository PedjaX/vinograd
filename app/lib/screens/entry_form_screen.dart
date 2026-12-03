import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/place_picker.dart';
import '../widgets/responsive.dart';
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
  Fertilizer _fert = Fertilizer.manure;
  double _tonnes = Fertilizer.manure.defaultTHa;
  double _nPercent = Fertilizer.manure.nPercent;
  final _note = TextEditingController();
  Set<Place> _places = {};
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final all = AppScope.of(context).repository.holding().places;
    _places = {...all};
    final e = widget.entry;
    if (e == null) return;
    _date = e.date;
    _note.text = e.note ?? '';
    if (e.places.isNotEmpty) _places = {...e.places.where(all.contains)};
    final f = Fertilizer.all.where((f) => f.code == e.product).firstOrNull;
    if (f != null) {
      _fert = f;
      if (e.doseKgHa != null) _tonnes = e.doseKgHa! / 1000;
      if (e.nShare != null) _nPercent = e.nShare! * 100;
    }
  }

  /// Površina izabranih sorti (bez sorti: ceo posed).
  double get _area {
    final repo = AppScope.of(context).repository;
    final h = repo.holding();
    return h.places.isEmpty ? repo.parcel().areaHa : h.areaOf(_places);
  }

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
    super.dispose();
  }

  void _save() {
    final repo = AppScope.of(context).repository;
    final note = _note.text.trim();
    final old = widget.entry;
    final e = JournalEntry(
      id: old?.id,
      kind: widget.kind,
      date: _date,
      product: _isFertilizing ? _fert.code : old?.product,
      doseKgHa: _isFertilizing ? _tonnes * 1000 : old?.doseKgHa,
      nShare: _isFertilizing ? _nPercent / 100 : old?.nShare,
      note: note.isEmpty ? null : note,
      phase: old?.phase,
      places: orderedPlaces(repo.holding(), _places),
    );
    old == null ? repo.add(e) : repo.update(e);
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.saved)));
    Navigator.of(context).pop();
  }

  /// Đubrenje: vrsta organskog đubriva, količina u t/ha i azot (N).
  List<Widget> _fertilizerSection(AppLocalizations l, Parcel parcel) {
    const muted = TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600);
    final nKgHa = _tonnes * 1000 * _nPercent / 100;
    return [
      SectionLabel(l.fertWhich),
      TileGrid(
        spacing: 10,
        minHeight: 56,
        children: [
          for (final f in Fertilizer.all)
            ChoiceButton(
              label: l.product(f.code),
              selected: _fert == f,
              onTap: () => setState(() {
                _fert = f;
                _tonnes = f.defaultTHa;
                _nPercent = f.nPercent;
              }),
            ),
        ],
      ),
      const SizedBox(height: 20),
      SectionLabel(l.howMuchTonnes),
      ValueStepper(
        value: l.num1(_tonnes),
        unit: l.tPerHa,
        onLess: _tonnes > _fert.stepTHa ? () => setState(() => _tonnes -= _fert.stepTHa) : null,
        onMore: () => setState(() => _tonnes += _fert.stepTHa),
      ),
      const SizedBox(height: 8),
      Text(l.totalForParcelTonnes(l.num2(_area), l.num1(_area * _tonnes)), style: muted),
      const SizedBox(height: 20),
      SectionLabel(l.nitrogenShare),
      ValueStepper(
        big: false,
        value: '${l.num1(_nPercent)} %',
        unit: 'N',
        onLess:
            _nPercent >= 0.1 ? () => setState(() => _nPercent = ((_nPercent - 0.1) * 10).roundToDouble() / 10) : null,
        onMore: () => setState(() => _nPercent = ((_nPercent + 0.1) * 10).roundToDouble() / 10),
      ),
      const SizedBox(height: 8),
      Text(l.nitrogenHint, style: muted),
      const SizedBox(height: 12),
      Panel(
        child: Text(l.nitrogenAdded(l.num0(nKgHa)), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      ),
      const SizedBox(height: 20),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.kind == Kinds.protection) return SprayFormScreen(product: widget.product, entry: widget.entry);
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final parcel = repo.parcel();
    final pick = repo.holding().places.length > 1;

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
            if (_isFertilizing) ..._fertilizerSection(l, parcel),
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
              PlacePicker(title: l.whereDone, selected: _places, onChanged: (p) => setState(() => _places = p)),
            ],
            const SizedBox(height: 16),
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
              onPressed: _places.isEmpty && pick ? null : _save,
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
