import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../screens/entry_form_screen.dart';
import '../theme.dart';
import 'common.dart';
import 'phase_sheet.dart';
import 'place_picker.dart';

/// Otvori formular upisa sa podacima iz upisa, za ispravku.
void openEntryEdit(BuildContext context, JournalEntry e) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => EntryFormScreen(kind: e.kind, product: e.product, entry: e)));

/// Obriši upis iz vinograda [vineyardId]. Ako je upis i u drugim
/// vinogradima, pita da li samo odavde ili svuda.
Future<void> deleteEntryFrom(BuildContext context, JournalEntry e, Vineyard here) async {
  final l = AppLocalizations.of(context);
  final repo = AppScope.of(context).repository;
  final messenger = ScaffoldMessenger.of(context);
  final h = repo.holding();
  final places = e.places.isEmpty ? h.places : e.places;
  final others = places.where((p) => p.vineyardId != here.id).toList();
  final choice = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.deleteEntryQuestion, style: Theme.of(sheet).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('${entryTitle(l, e)}, ${l.dayMonth(e.date)}',
              style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          if (others.isNotEmpty) ...[
            ListTile(
              minTileHeight: 64,
              shape: RoundedRectangleBorder(
                  side: const BorderSide(color: AppColors.outline, width: 1.5),
                  borderRadius: BorderRadius.circular(16)),
              title: Text(l.deleteOnlyHere(here.name), style: Theme.of(sheet).textTheme.titleMedium),
              subtitle: Text(l.deleteOnlyHereHint),
              onTap: () => Navigator.of(sheet).pop(false),
            ),
            const SizedBox(height: 8),
            ListTile(
              minTileHeight: 64,
              shape: RoundedRectangleBorder(
                  side: const BorderSide(color: AppColors.outline, width: 1.5),
                  borderRadius: BorderRadius.circular(16)),
              title: Text(l.deleteEverywhere,
                  style: Theme.of(sheet).textTheme.titleMedium?.copyWith(color: AppColors.highFg)),
              subtitle: Text(l.deleteEverywhereHint),
              onTap: () => Navigator.of(sheet).pop(true),
            ),
          ] else
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.highFg, minimumSize: const Size.fromHeight(56)),
              onPressed: () => Navigator.of(sheet).pop(true),
              child: Text(l.delete),
            ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => Navigator.of(sheet).pop(), child: Text(l.cancel)),
        ]),
      ),
    ),
  );
  if (choice == null) return;
  if (choice) {
    await repo.delete(e);
  } else {
    // Ostaje u drugim vinogradima: količine se smanje srazmerno površini.
    final oldArea = h.areaOf(places);
    final newArea = h.areaOf(others);
    final k = oldArea > 0 && newArea > 0 ? newArea / oldArea : 1.0;
    final area = e.areaHa == null ? null : e.areaHa! * k;
    final water = e.waterL == null ? null : e.waterL! * k;
    await repo.update(e.withPlaces(others, areaHa: area, waterL: water, items: [
      for (final i in e.items)
        SprayItem(
          productId: i.productId,
          code: i.code,
          name: i.name,
          category: i.category,
          unit: i.unit,
          amount: i.amount * k,
          doseHa: i.doseHa,
          concentrationPct: i.concentrationPct,
          copperPct: i.copperPct,
          nPct: i.nPct,
          phiDays: i.phiDays,
          targets: i.targets,
          activeSubstance: i.activeSubstance,
        ),
    ]));
  }
  final err = repo.takeSaveError();
  messenger.showSnackBar(SnackBar(content: Text(err == null ? l.entryDeleted : l.notSaved(err))));
}

/// Jedan upis u spisku: ikona, naziv, preparati, napomena, gde i datum.
class EntryTile extends StatelessWidget {
  const EntryTile({super.key, required this.entry, this.onTap, this.trailing});

  final JournalEntry entry;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = entry;
    final h = AppScope.of(context).repository.holding();
    final showPlaces = h.places.length > 1;
    final content = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(kindIcon(e.kind), size: 30, color: AppColors.primary),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.dayMonth(e.date),
              style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w700)),
          Text(entryTitle(l, e), style: Theme.of(context).textTheme.titleMedium),
          for (final line in sprayLines(l, e))
            Text(line, style: const TextStyle(fontSize: 15, color: AppColors.ink, fontWeight: FontWeight.w600)),
          if (e.note != null) Text(e.note!, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
          if (showPlaces) ...[
            const SizedBox(height: 4),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.place_outlined, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(placesText(l, h, e.places),
                    style: const TextStyle(fontSize: 15, color: AppColors.primary, fontWeight: FontWeight.w700)),
              ),
            ]),
          ],
        ]),
      ),
      if (trailing != null) trailing!,
    ]);
    return Panel(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: content),
      ),
    );
  }
}

/// Fenofaze ove sezone za svaku sortu vinograda: dodir upisuje, ispravlja ili briše datum.
class PhaseTable extends StatelessWidget {
  const PhaseTable({super.key, required this.vineyard});
  final Vineyard vineyard;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final year = repo.now.year;
    final journal = repo.journal();
    final places = vineyard.places;
    final many = places.length > 1;
    Widget cell(Place p, String phase) {
      final d = phaseStart(journal, phase, year, place: p);
      // Ovde samo pregled i izmena datuma; nova faza se upisuje u „Upiši“.
      return InkWell(
        onTap: d == null ? null : () => showPhaseMarkSheet(context, phase, place: p),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(d != null ? l.dayMonth(d) : l.phaseNotMarkedShort,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: d != null ? AppColors.ink : AppColors.muted)),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: {
          0: const FlexColumnWidth(1.25),
          for (var i = 1; i <= places.length; i++) i: const FlexColumnWidth()
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          if (many)
            TableRow(
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.divider))),
              children: [
                const SizedBox(),
                for (final p in places)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                    child: Text(p.variety,
                        style: const TextStyle(fontSize: 14, color: AppColors.muted, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          for (final (i, ph) in Phases.all.indexed)
            TableRow(
              decoration: i < Phases.all.length - 1
                  ? const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.divider)))
                  : null,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
                  child: Text(l.phase(ph), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
                for (final p in places) cell(p, ph),
              ],
            ),
        ],
      ),
    );
  }
}
