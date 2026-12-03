import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/phase_sheet.dart';
import '../widgets/place_picker.dart';
import '../widgets/responsive.dart';
import 'entry_form_screen.dart';

/// Upis fenofaze iz „Upiši“: koja faza, kada je počela i u kojim
/// vinogradima i sortama. Ranija oznaka iste faze za te sorte se zamenjuje.
class PhaseFormScreen extends StatefulWidget {
  const PhaseFormScreen({super.key});

  @override
  State<PhaseFormScreen> createState() => _PhaseFormScreenState();
}

class _PhaseFormScreenState extends State<PhaseFormScreen> {
  String? _phase;
  late DateTime _date;
  Set<Place> _places = {};
  bool _ready = false;

  DateTime get _today {
    final n = AppScope.of(context).repository.now;
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final repo = AppScope.of(context).repository;
    _date = _today;
    _places = {...repo.holding().places};
    // Predlog: prva faza posle poslednje označene.
    final journal = repo.journal();
    var next = 0;
    for (final (i, p) in Phases.all.indexed) {
      if (phaseStart(journal, p, _date.year) != null) next = i + 1;
    }
    _phase = Phases.all[next.clamp(0, Phases.all.length - 1)];
  }

  Future<void> _pickDate() async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year, 1, 1),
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

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    final h = repo.holding();
    final phase = _phase!;
    final pick = h.places.length > 1;
    Navigator.of(context).pop();
    await repo.markPhase(phase, _date, places: pick ? orderedPlaces(h, _places) : null);
    final err = repo.takeSaveError();
    messenger.showSnackBar(
        SnackBar(content: Text(err == null ? l.phaseMarkedOn(l.phase(phase), l.dayMonth(_date)) : l.notSaved(err))));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final h = repo.holding();
    final pick = h.places.length > 1;
    final journal = repo.journal();
    const muted = TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600);

    // Sorte kojima se menja ranije upisan datum ove faze.
    final replaced = <String>[];
    if (_phase != null) {
      for (final p in orderedPlaces(h, _places)) {
        final d = phaseStart(journal, _phase!, _date.year, place: p);
        if (d == null || d == _date) continue;
        final v = h.vineyard(p.vineyardId);
        final name = p.variety.isEmpty ? (v?.name ?? '') : p.variety;
        replaced.add(
            h.vineyards.length > 1 && v != null ? '${v.name}, $name: ${l.dayMonth(d)}' : '$name: ${l.dayMonth(d)}');
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l.phaseEntry),
      ),
      body: CenteredBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            SectionLabel(l.whichPhaseStarted),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final ph in Phases.all)
                ChoiceChip(
                  label: Text(l.phase(ph), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  selected: _phase == ph,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _phase = ph),
                ),
            ]),
            if (_phase == Phases.shoots) ...[
              const SizedBox(height: 8),
              Text(l.shootsHint, style: muted),
            ],
            const SizedBox(height: 16),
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
              PlacePicker(title: l.phaseWhere, selected: _places, onChanged: (p) => setState(() => _places = p)),
            ],
            if (replaced.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(l.phaseReplaces(replaced.join(' · ')), style: muted),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: CenteredBox(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(68)),
              onPressed: _phase == null || (_places.isEmpty && pick) ? null : _save,
              child: Text(l.save),
            ),
          ),
        ),
      ),
    );
  }
}
