import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/forms.dart';
import '../widgets/responsive.dart';

/// Ikona za vrstu preparata.
IconData categoryIcon(String c) => switch (c) {
      PrepCategories.disease => Icons.shield_outlined,
      PrepCategories.pest => Icons.bug_report_outlined,
      PrepCategories.foliar => Icons.water_drop_outlined,
      PrepCategories.homemade => Icons.eco_outlined,
      PrepCategories.fertilizer => Icons.compost_rounded,
      _ => Icons.science_outlined,
    };

/// Kratko o preparatu: bakar, doza ili koncentracija.
String preparationSummary(AppLocalizations l, Preparation p) => p.isFertilizer
    ? [
        for (final (sym, pct) in p.nutrients)
          if (pct > 0) '$sym ${l.numMax(pct)} %',
        if (p.omPct > 0) '${l.nutOM} ${l.numMax(p.omPct)} %',
      ].join(' · ')
    : [
        if (p.copperPct > 0) 'Cu ${l.numMax(p.copperPct, 1)} %',
        if (p.nPct > 0) 'N ${l.numMax(p.nPct)} %',
        if (p.doseHa > 0) '${l.numMax(p.doseHa)} ${p.unit}/ha',
        if (p.concentrationPct > 0) l.sprayConcentration(l.numMax(p.concentrationPct)),
        for (final t in p.targets) l.disease(t),
      ].join(' · ');

/// Spisak preparata koje korisnik koristi, po vrsti.
class PreparationsScreen extends StatelessWidget {
  const PreparationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final preps = AppScope.of(context).repository.preparations();
    void edit(Preparation? p) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => PreparationEditScreen(preparation: p)));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l.preparationsTitle),
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.preparationsIntro, style: const TextStyle(fontSize: 16, height: 1.35)),
                const SizedBox(height: 8),
                Text(l.organicOnly, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ]),
            ),
            const SizedBox(height: 16),
            for (final cat in PrepCategories.all)
              if (preps.any((p) => p.category == cat)) ...[
                SectionLabel(l.category(cat)),
                Panel(
                  padding: EdgeInsets.zero,
                  child: Column(children: [
                    for (final p in preps.where((p) => p.category == cat))
                      ListTile(
                        minTileHeight: 64,
                        leading: Icon(categoryIcon(cat), color: AppColors.primary, size: 28),
                        title: Text(p.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        subtitle: preparationSummary(l, p).isEmpty
                            ? null
                            : Text(preparationSummary(l, p),
                                style: const TextStyle(fontSize: 15, color: AppColors.muted)),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => edit(p),
                      ),
                  ]),
                ),
                const SizedBox(height: 16),
              ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: CenteredBox(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(68)),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.newPreparation),
              onPressed: () => edit(null),
            ),
          ),
        ),
      ),
    );
  }
}

/// Unos ili izmena jednog preparata.
/// Vraća naziv sačuvanog preparata (null ako nije sačuvan).
class PreparationEditScreen extends StatefulWidget {
  const PreparationEditScreen({super.key, this.preparation, this.category});

  /// null: novi preparat.
  final Preparation? preparation;

  /// Vrsta novog preparata (npr. đubrivo iz unosa đubrenja).
  final String? category;

  @override
  State<PreparationEditScreen> createState() => _PreparationEditScreenState();
}

class _PreparationEditScreenState extends State<PreparationEditScreen> {
  late final Preparation _p = widget.preparation ??
      (widget.category == PrepCategories.fertilizer
          ? const Preparation(name: '', category: PrepCategories.fertilizer)
          : Preparation(name: '', category: widget.category ?? PrepCategories.homemade, unit: 'L'));
  late final _name = TextEditingController(text: _p.name);
  late final _active = TextEditingController(text: _p.activeSubstance);
  late final _recipe = TextEditingController(text: _p.recipe);
  late String _category = _p.category;
  late String _unit = _p.unit;
  late final Set<String> _targets = {..._p.targets};
  TextEditingController? _copper, _n, _dose, _conc, _phi;
  // Sastav đubriva, %.
  TextEditingController? _pp, _k, _ca, _mg, _s, _om;
  bool _triedSave = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_copper != null) return;
    final l = AppLocalizations.of(context);
    _copper = TextEditingController(text: numberText(l, _p.copperPct));
    _n = TextEditingController(text: numberText(l, _p.nPct));
    _dose = TextEditingController(text: numberText(l, _inTonnes ? _p.doseHa / 1000 : _p.doseHa));
    _pp = TextEditingController(text: numberText(l, _p.pPct));
    _k = TextEditingController(text: numberText(l, _p.kPct));
    _ca = TextEditingController(text: numberText(l, _p.caPct));
    _mg = TextEditingController(text: numberText(l, _p.mgPct));
    _s = TextEditingController(text: numberText(l, _p.sPct));
    _om = TextEditingController(text: numberText(l, _p.omPct));
    _conc = TextEditingController(text: numberText(l, _p.concentrationPct));
    _phi = TextEditingController(text: _p.phiDays == 0 ? '' : '${_p.phiDays}');
  }

  @override
  void dispose() {
    for (final c in [_name, _active, _recipe, _copper, _n, _dose, _conc, _phi, _pp, _k, _ca, _mg, _s, _om]) {
      c?.dispose();
    }
    super.dispose();
  }

  bool get _fert => _category == PrepCategories.fertilizer;

  /// Đubrivo u kg: uobičajena količina se upisuje u tonama po hektaru.
  bool get _inTonnes => _fert && _unit == 'kg';

  List<TextEditingController> get _percents => [_copper!, _n!, _conc!, _pp!, _k!, _ca!, _mg!, _s!, _om!];

  bool get _numbersOk =>
      [..._percents, _dose!].every((c) => parseNumber(c.text) != null) &&
      parseCount(_phi!.text) != null &&
      _percents.every((c) => (parseNumber(c.text) ?? 0) <= 100);

  /// Promena vrste ili jedinice: uobičajena količina ostaje ista (t ↔ kg).
  void _setKind({String? category, String? unit}) {
    final before = _inTonnes;
    setState(() {
      _category = category ?? _category;
      _unit = unit ?? _unit;
    });
    if (before == _inTonnes) return;
    final v = parseNumber(_dose!.text);
    if (v == null || v == 0) return;
    _dose!.text = numberText(AppLocalizations.of(context), _inTonnes ? v / 1000 : v * 1000);
  }

  Future<void> _save() async {
    setState(() => _triedSave = true);
    if (_name.text.trim().isEmpty || !_numbersOk) return;
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    final l = AppLocalizations.of(context);
    final nav = Navigator.of(context);
    final fert = _fert;
    double pct(TextEditingController? c) => fert ? parseNumber(c!.text) ?? 0 : 0;
    final dose = parseNumber(_dose!.text) ?? 0;
    final name = _name.text.trim();
    await repo.savePreparation(Preparation(
      id: _p.id,
      code: _p.code,
      name: name,
      category: _category,
      unit: _unit,
      activeSubstance: fert ? '' : _active.text.trim(),
      copperPct: fert ? 0 : parseNumber(_copper!.text) ?? 0,
      nPct: parseNumber(_n!.text) ?? 0,
      doseHa: _inTonnes ? dose * 1000 : dose,
      concentrationPct: fert ? 0 : parseNumber(_conc!.text) ?? 0,
      phiDays: fert ? 0 : parseCount(_phi!.text) ?? 0,
      targets: [
        if (!fert)
          for (final t in Targets.all)
            if (_targets.contains(t)) t
      ],
      recipe: _recipe.text.trim(),
      pPct: pct(_pp),
      kPct: pct(_k),
      caPct: pct(_ca),
      mgPct: pct(_mg),
      sPct: pct(_s),
      omPct: pct(_om),
    ));
    final err = repo.takeSaveError();
    messenger.showSnackBar(SnackBar(content: Text(err != null ? l.notSaved(err) : (fert ? l.fertSaved : l.prepSaved))));
    if (err == null) nav.pop(name);
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.prepDeleteQuestion(_p.name)),
        content: Text(_fert ? l.fertDeleteHint : l.prepDeleteHint),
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
    await repo.deletePreparation(_p.id!);
    final err = repo.takeSaveError();
    messenger.showSnackBar(SnackBar(content: Text(err == null ? l.prepDeleted : l.notSaved(err))));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fert = _fert;
    final showCopper =
        !fert && (_category == PrepCategories.disease || _category == PrepCategories.other || _p.copperPct > 0);
    final showN = !fert && (_category != PrepCategories.disease && _category != PrepCategories.pest || _p.nPct > 0);
    Widget pctField(TextEditingController c, String label) =>
        NumberField(controller: c, label: label, suffix: '%', onChanged: (_) => setState(() {}));
    const gap = SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(fert
            ? (widget.preparation == null ? l.newFertilizer : l.editFertilizer)
            : (widget.preparation == null ? l.newPreparation : l.editPreparation)),
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextField(
              controller: _name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              textCapitalization: TextCapitalization.sentences,
              decoration: fieldDecoration(l.prepName,
                  hint: fert ? l.fertNameHint : l.prepNameHint,
                  error: _triedSave && _name.text.trim().isEmpty ? l.nameRequired : null),
              onChanged: (_) => setState(() {}),
            ),
            gap,
            SectionLabel(l.prepCategory),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in PrepCategories.all)
                ChoiceChip(
                  avatar: Icon(categoryIcon(c), size: 20),
                  label: Text(l.category(c), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  selected: _category == c,
                  onSelected: (_) => _setKind(category: c),
                ),
            ]),
            gap,
            SectionLabel(l.prepUnit),
            SegmentedButton<String>(
              style: SegmentedButton.styleFrom(
                minimumSize: const Size(0, kTouch),
                textStyle: const TextStyle(fontFamily: kFont, fontSize: 17, fontWeight: FontWeight.w700),
              ),
              segments: [
                ButtonSegment(value: 'kg', label: Text(l.unitKg)),
                ButtonSegment(value: 'L', label: Text(l.unitL)),
              ],
              selected: {_unit},
              onSelectionChanged: (s) => _setKind(unit: s.first),
            ),
            if (fert) ...[
              gap,
              SectionLabel(l.fertComposition),
              // Na uskom telefonu jedno ispod drugog, da se nazivi ne skraćuju.
              LayoutBuilder(builder: (context, c) {
                final fields = [
                  pctField(_n!, l.nutN),
                  pctField(_pp!, l.nutP),
                  pctField(_k!, l.nutK),
                  pctField(_ca!, l.nutCa),
                  pctField(_mg!, l.nutMg),
                  pctField(_s!, l.nutS),
                ];
                if (c.maxWidth < 440) {
                  return Column(children: [
                    for (final f in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: f),
                  ]);
                }
                return Column(children: [
                  for (var i = 0; i < fields.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: fields[i]),
                        const SizedBox(width: 10),
                        Expanded(child: fields[i + 1]),
                      ]),
                    ),
                ]);
              }),
              pctField(_om!, l.nutOM),
              const SizedBox(height: 6),
              Text(l.fertCompositionHelp, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
            ] else ...[
              gap,
              TextField(
                controller: _active,
                style: const TextStyle(fontSize: 18),
                decoration: fieldDecoration(l.prepActive),
              ),
            ],
            if (showCopper) ...[
              gap,
              NumberField(
                  controller: _copper!,
                  label: l.prepCopper,
                  suffix: '%',
                  helper: l.prepCopperHelp,
                  onChanged: (_) => setState(() {})),
            ],
            if (showN) ...[
              gap,
              NumberField(controller: _n!, label: l.prepN, suffix: '%', onChanged: (_) => setState(() {})),
            ],
            gap,
            NumberField(
                controller: _dose!,
                label: fert ? l.fertUsualDose : l.prepDose,
                suffix: _inTonnes ? '${l.unitTonnes}/ha' : '$_unit/ha',
                onChanged: (_) => setState(() {})),
            if (!fert) ...[
              gap,
              NumberField(
                  controller: _conc!,
                  label: l.prepConc,
                  suffix: '%',
                  helper: l.prepConcHelp,
                  onChanged: (_) => setState(() {})),
              gap,
              NumberField(
                  controller: _phi!,
                  label: l.prepPhi,
                  suffix: l.daysUnit,
                  integer: true,
                  onChanged: (_) => setState(() {})),
              gap,
              SectionLabel(l.prepTargets),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in Targets.all)
                  FilterChip(
                    label: Text(l.disease(t), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    selected: _targets.contains(t),
                    onSelected: (on) => setState(() => on ? _targets.add(t) : _targets.remove(t)),
                  ),
              ]),
              const SizedBox(height: 6),
              Text(l.prepTargetsHelp, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
            ],
            gap,
            TextField(
              controller: _recipe,
              minLines: 3,
              maxLines: 10,
              style: const TextStyle(fontSize: 17),
              textCapitalization: TextCapitalization.sentences,
              decoration: fieldDecoration(l.prepRecipe, hint: l.prepRecipeHint),
            ),
            if (widget.preparation?.id != null) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(kTouch),
                  foregroundColor: AppColors.highFg,
                  side: const BorderSide(color: AppColors.highFg, width: 2),
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(fert ? l.fertDelete : l.prepDelete),
                onPressed: _delete,
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SaveBar(label: l.save, onPressed: _save),
    );
  }
}
