import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';

/// Oznaka fenofaze ove sezone: datum početka ili null. Za jednu sortu
/// ([place]) ili, bez nje, najraniji početak u posedu (sorta koja je
/// najdalje odmakla).
DateTime? phaseStart(List<JournalEntry> journal, String phase, int year, {Place? place}) {
  DateTime? first;
  for (final e in journal) {
    if (e.phase != phase || e.date.year != year) continue;
    if (place != null && !e.covers(place)) continue;
    if (first == null || e.date.isBefore(first)) first = e.date;
  }
  return first;
}

/// Lista svih fenofaza ove sezone sa datumom početka; dodir otvara izbor datuma.
class PhaseList extends StatelessWidget {
  const PhaseList({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final year = repo.now.year;
    final journal = repo.journal();
    final starts = {for (final p in Phases.all) p: phaseStart(journal, p, year)};
    // Trenutna faza: poslednja označena.
    String? current;
    for (final p in Phases.all) {
      if (starts[p] != null) current = p;
    }
    return Container(
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        for (final (i, p) in Phases.all.indexed)
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: i == 0 ? const Radius.circular(18) : Radius.zero,
              bottom: i == Phases.all.length - 1 ? const Radius.circular(18) : Radius.zero,
            ),
            onTap: () => showPhaseMarkSheet(context, p),
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              decoration: BoxDecoration(
                color: p == current && p != Phases.harvest ? AppColors.primarySoft : null,
                borderRadius: BorderRadius.vertical(
                  top: i == 0 ? const Radius.circular(18) : Radius.zero,
                  bottom: i == Phases.all.length - 1 ? const Radius.circular(18) : Radius.zero,
                ),
                border: i < Phases.all.length - 1 ? const Border(bottom: BorderSide(color: AppColors.divider)) : null,
              ),
              child: Row(children: [
                Icon(starts[p] != null ? Icons.flag_rounded : Icons.outlined_flag_rounded,
                    size: 26, color: starts[p] != null ? AppColors.primary : AppColors.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(l.phase(p), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                ),
                Text(
                  starts[p] != null ? l.dayMonth(starts[p]!) : l.phaseNotMarked,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: starts[p] != null ? AppColors.ink : AppColors.muted,
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 28, color: AppColors.muted),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Izbor faze (sa ekrana Vreme): posle izbora pita za datum.
void showPhasePicker(BuildContext context) {
  final l = AppLocalizations.of(context);
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(l.markPhaseHint, style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final ph in Phases.all)
            ListTile(
              minTileHeight: 60,
              leading: const Icon(Icons.flag_outlined, size: 28, color: AppColors.primary),
              title: Text(l.phase(ph), style: Theme.of(context).textTheme.titleMedium),
              onTap: () {
                Navigator.of(sheet).pop();
                showPhaseMarkSheet(context, ph);
              },
            ),
          const SizedBox(height: 8),
        ]),
      ),
    ),
  );
}

/// Kada je faza počela: danas, juče ili drugi dan; može i da se obriše.
void showPhaseMarkSheet(BuildContext context, String phase, {Place? place}) {
  final l = AppLocalizations.of(context);
  final repo = AppScope.of(context).repository;
  final messenger = ScaffoldMessenger.of(context);
  final now = repo.now;
  final today = DateTime(now.year, now.month, now.day);
  final current = phaseStart(repo.journal(), phase, today.year, place: place);
  final vineyard = place == null ? null : repo.holding().vineyard(place.vineyardId);
  final title = place == null
      ? l.phase(phase)
      : l.varietyPhase(place.variety.isEmpty ? (vineyard?.name ?? '') : place.variety, l.phase(phase));

  Future<void> save(DateTime d) async {
    await repo.markPhase(phase, d, places: place == null ? null : [place]);
    final err = repo.takeSaveError();
    messenger.showSnackBar(
        SnackBar(content: Text(err == null ? l.phaseMarkedOn(l.phase(phase), l.dayMonth(d)) : l.notSaved(err))));
  }

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (sheet) {
      Widget choice(IconData icon, String label, VoidCallback onTap) => ListTile(
            minTileHeight: 60,
            leading: Icon(icon, size: 28, color: AppColors.primary),
            title: Text(label, style: Theme.of(sheet).textTheme.titleMedium),
            onTap: onTap,
          );
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(title, style: Theme.of(sheet).textTheme.headlineSmall),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                current != null ? l.phaseStartedOn(l.dayMonth(current)) : l.phaseWhenStarted,
                style: const TextStyle(fontSize: 17, color: AppColors.muted, fontWeight: FontWeight.w700),
              ),
            ),
            if (phase == Phases.shoots)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(l.shootsHint, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
              ),
            choice(Icons.today_rounded, l.today, () {
              Navigator.of(sheet).pop();
              save(today);
            }),
            choice(Icons.history_rounded, l.yesterday, () {
              Navigator.of(sheet).pop();
              save(today.subtract(const Duration(days: 1)));
            }),
            choice(Icons.calendar_month_rounded, l.otherDay, () async {
              final picked = await showDatePicker(
                context: sheet,
                initialDate: current ?? today,
                firstDate: DateTime(today.year, 1, 1),
                lastDate: today,
                helpText: l.pickDate,
              );
              if (picked == null) return;
              if (sheet.mounted) Navigator.of(sheet).pop();
              save(picked);
            }),
            if (current != null)
              ListTile(
                minTileHeight: 60,
                leading: const Icon(Icons.delete_outline_rounded, size: 28, color: AppColors.highFg),
                title: Text(l.phaseRemove,
                    style: Theme.of(sheet).textTheme.titleMedium?.copyWith(color: AppColors.highFg)),
                onTap: () async {
                  Navigator.of(sheet).pop();
                  await repo.clearPhase(phase, today.year, place: place);
                  final err = repo.takeSaveError();
                  messenger.showSnackBar(
                      SnackBar(content: Text(err == null ? l.phaseRemoved(l.phase(phase)) : l.notSaved(err))));
                },
              ),
            const SizedBox(height: 8),
          ]),
        ),
      );
    },
  );
}
