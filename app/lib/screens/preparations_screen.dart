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
      _ => Icons.science_outlined,
    };

/// Kratko o preparatu: bakar, doza ili koncentracija.
String preparationSummary(AppLocalizations l, Preparation p) => [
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
class PreparationEditScreen extends StatefulWidget {
  const PreparationEditScreen({super.key, this.preparation});

  /// null: novi preparat.
  final Preparation? preparation;

  @override
  State<PreparationEditScreen> createState() => _PreparationEditScreenState();
}

class _PreparationEditScreenState extends State<PreparationEditScreen> {
  late final Preparation _p =
      widget.preparation ?? const Preparation(name: '', category: PrepCategories.homemade, unit: 'L');
  late final _name = TextEditingController(text: _p.name);
  late final _active = TextEditingController(text: _p.activeSubstance);
  late final _recipe = TextEditingController(text: _p.recipe);
  late String _category = _p.category;
  late String _unit = _p.unit;
  late final Set<String> _targets = {..._p.targets};
  TextEditingController? _copper, _n, _dose, _conc, _phi;
  bool _triedSave = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_copper != null) return;
    final l = AppLocalizations.of(context);
    _copper = TextEditingController(text: numberText(l, _p.copperPct));
    _n = TextEditingController(text: numberText(l, _p.nPct));
    _dose = TextEditingController(text: numberText(l, _p.doseHa));
    _conc = TextEditingController(text: numberText(l, _p.concentrationPct));
    _phi = TextEditingController(text: _p.phiDays == 0 ? '' : '${_p.phiDays}');
  }

  @override
  void dispose() {
    for (final c in [_name, _active, _recipe, _copper, _n, _dose, _conc, _phi]) {
      c?.dispose();
    }
    super.dispose();
  }

  bool get _numbersOk =>
      [_copper, _n, _dose, _conc].every((c) => parseNumber(c!.text) != null) &&
      parseCount(_phi!.text) != null &&
      (parseNumber(_copper!.text) ?? 0) <= 100 &&
      (parseNumber(_n!.text) ?? 0) <= 100 &&
      (parseNumber(_conc!.text) ?? 0) <= 100;

  Future<void> _save() async {
    setState(() => _triedSave = true);
    if (_name.text.trim().isEmpty || !_numbersOk) return;
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    final l = AppLocalizations.of(context);
    final nav = Navigator.of(context);
    await repo.savePreparation(Preparation(
      id: _p.id,
      code: _p.code,
      name: _name.text.trim(),
      category: _category,
      unit: _unit,
      activeSubstance: _active.text.trim(),
      copperPct: parseNumber(_copper!.text) ?? 0,
      nPct: parseNumber(_n!.text) ?? 0,
      doseHa: parseNumber(_dose!.text) ?? 0,
      concentrationPct: parseNumber(_conc!.text) ?? 0,
      phiDays: parseCount(_phi!.text) ?? 0,
      targets: [
        for (final t in Targets.all)
          if (_targets.contains(t)) t
      ],
      recipe: _recipe.text.trim(),
    ));
    final err = repo.takeSaveError();
    messenger.showSnackBar(SnackBar(content: Text(err == null ? l.prepSaved : l.notSaved(err))));
    if (err == null) nav.pop();
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.prepDeleteQuestion(_p.name)),
        content: Text(l.prepDeleteHint),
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
    final showCopper = _category == PrepCategories.disease || _category == PrepCategories.other || _p.copperPct > 0;
    final showN = _category != PrepCategories.disease && _category != PrepCategories.pest || _p.nPct > 0;
    const gap = SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(widget.preparation == null ? l.newPreparation : l.editPreparation),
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
                  hint: l.prepNameHint, error: _triedSave && _name.text.trim().isEmpty ? l.nameRequired : null),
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
                  onSelected: (_) => setState(() => _category = c),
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
              onSelectionChanged: (s) => setState(() => _unit = s.first),
            ),
            gap,
            TextField(
              controller: _active,
              style: const TextStyle(fontSize: 18),
              decoration: fieldDecoration(l.prepActive),
            ),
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
            NumberField(controller: _dose!, label: l.prepDose, suffix: '$_unit/ha', onChanged: (_) => setState(() {})),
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
                label: Text(l.prepDelete),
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
