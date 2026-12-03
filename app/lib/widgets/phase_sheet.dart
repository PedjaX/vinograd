import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import 'common.dart';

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
                  final ok = await confirmDelete(sheet, l.phaseRemoveQuestion(title));
                  if (!ok) return;
                  if (sheet.mounted) Navigator.of(sheet).pop();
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
