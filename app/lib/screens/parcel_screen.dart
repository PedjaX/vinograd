import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/forms.dart';
import '../widgets/journal_tools.dart';
import '../widgets/responsive.dart';
import '../widgets/sat_map.dart';
import '../widgets/vineyard_plan.dart';
import 'new_vineyard_screen.dart';
import 'vineyard_edit_screen.dart';
import 'vineyard_screen.dart';

/// Posed: vinogradi (redovi, katastarske parcele), površina, fenofaze ove sezone,
/// stanica, poslednji radovi i jezik.
class ParcelScreen extends StatelessWidget {
  const ParcelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final p = app.repository.parcel();
    final holding = app.repository.holding();
    final recent = app.repository.journal().take(3).toList();
    final text = Theme.of(context).textTheme;

    return ScreenScroll(
      header: [
        Row(children: [
          Expanded(child: Text(p.name, style: text.headlineMedium)),
          IconButton.outlined(
            iconSize: 26,
            constraints: const BoxConstraints(minWidth: kTouch, minHeight: kTouch),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.outline, width: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            tooltip: l.renameHolding,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _rename(context, p.name),
          ),
        ]),
        const SizedBox(height: 14),
      ],
      first: [
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: StatTile(
                label: l.planted,
                value: '${l.num2(p.areaHa)} ha',
                sub: p.cadastralAreaHa > 0
                    ? l.ofCadastral(l.num2(p.cadastralAreaHa), l.num0(p.areaHa / p.cadastralAreaHa * 100))
                    : p.rowCount > 0
                        ? '${l.rowsCount(p.rowCount)}\n${l.vinesCount(p.vines)}'
                        : l.areaNotEntered,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatTile(
                label: l.station,
                value: p.stationOnline ? l.stationOk : l.stationOffline,
                valueColor: p.stationOnline ? AppColors.lowFg : AppColors.highFg,
                sub: l.lastData(p.lastDataMinutes),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        SectionLabel(l.vineyardsSection),
        _HoldingMap(holding: holding, station: p.position),
        const SizedBox(height: 10),
        for (final v in holding.vineyards) ...[
          _VineyardCard(v: v),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          icon: const Icon(Icons.add_rounded, color: AppColors.primary),
          label: Text(l.addVineyard),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewVineyardScreen())),
        ),
      ],
      second: [
        SectionLabel(l.phasesThisSeason('${app.repository.now.year}')),
        // Pregled po vinogradu i sorti; dodir na datum ga menja. Upis je u „Upiši“.
        for (final v in holding.vineyards.where((v) => v.places.isNotEmpty)) ...[
          if (holding.vineyards.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Text(v.name,
                  style: const TextStyle(fontSize: 17, color: AppColors.muted, fontWeight: FontWeight.w800)),
            ),
          PhaseTable(vineyard: v),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        Text(l.phasesWhy, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        const SizedBox(height: 20),
        if (recent.isNotEmpty) ...[
          SectionLabel(l.recentWork),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (final (i, e) in recent.indexed)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    border: i < recent.length - 1 ? const Border(bottom: BorderSide(color: AppColors.divider)) : null,
                  ),
                  child: Row(children: [
                    Expanded(
                        child:
                            Text(entryTitle(l, e), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                    Text(l.dayMonth(e.date),
                        style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600)),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 20),
        ],
        SectionLabel(l.language),
        SegmentedButton<String>(
          style: SegmentedButton.styleFrom(
            minimumSize: const Size(0, kTouch),
            textStyle: const TextStyle(fontFamily: kFont, fontSize: 17, fontWeight: FontWeight.w700),
          ),
          segments: const [
            ButtonSegment(value: 'sr', label: Text('Srpski')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {app.locale.languageCode},
          onSelectionChanged: (s) => app.locale = kAppLocales.firstWhere((x) => x.languageCode == s.first),
        ),
      ],
    );
  }

  Future<void> _rename(BuildContext context, String current) async {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final c = TextEditingController(text: current);
    final name = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.renameHolding),
        content: TextField(
          controller: c,
          autofocus: true,
          style: const TextStyle(fontSize: 18),
          textCapitalization: TextCapitalization.sentences,
          decoration: fieldDecoration(l.holdingName),
          onSubmitted: (v) => Navigator.of(d).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.of(d).pop(c.text), child: Text(l.save)),
        ],
      ),
    );
    c.dispose();
    final n = name?.trim() ?? '';
    if (n.isEmpty || n == current) return;
    await repo.renameHolding(n);
  }
}

void _open(BuildContext context, Vineyard v) => Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => v.id == null ? VineyardEditScreen(vineyard: v) : VineyardScreen(id: v.id!)));

/// Svi vinogradi poseda na satelitskom snimku; dodir na vinograd ga otvara.
class _HoldingMap extends StatelessWidget {
  const _HoldingMap({required this.holding, required this.station});
  final Holding holding;
  final GeoPoint? station;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final drawn = holding.vineyards.where((v) => v.boundary.length >= 3).toList();
    if (drawn.isEmpty && station == null) return const SizedBox.shrink();
    final fit = [for (final v in drawn) ...v.boundary, if (station != null && drawn.isEmpty) station!];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SatMap(
        height: 260,
        fit: fit,
        fallbackCenter: station,
        onTap: (p) {
          for (final v in drawn) {
            if (insidePolygon(p, v.boundary)) {
              _open(context, v);
              return;
            }
          }
        },
        layers: [
          for (final v in drawn) ...vineyardLayers(v, (r) => varietyColor(v, r.variety)),
          MarkerLayer(markers: [
            for (final v in drawn)
              Marker(
                point: ll(GeoPoint(v.boundary.map((p) => p.lat).reduce((a, b) => a > b ? a : b),
                    v.boundary.map((p) => p.lon).reduce((a, b) => a + b) / v.boundary.length)),
                width: 160,
                height: 40,
                alignment: Alignment.topCenter,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xDDFFFFFF), borderRadius: BorderRadius.circular(8)),
                    child: Text(v.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  ),
                ),
              ),
            if (station != null)
              Marker(
                point: ll(station!),
                width: 22,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 3),
                  ),
                  child: const Icon(Icons.sensors_rounded, size: 12, color: AppColors.primary),
                ),
              ),
          ]),
        ],
      ),
      if (drawn.length < holding.vineyards.length)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(l.mapHint, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        ),
    ]);
  }
}

/// Jedan vinograd: redovi, površina, sorte i parcele; dodir otvara izmenu.
class _VineyardCard extends StatelessWidget {
  const _VineyardCard({required this.v});
  final Vineyard v;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final muted = const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600);
    final facts = [
      l.rowsCount(v.rows.length),
      if (v.vines > 0) l.vinesCount(v.vines),
      if (v.areaHa > 0) '${l.num2(v.areaHa)} ha',
    ].join(' · ');
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _open(context, v),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(children: [
            if (v.rows.isNotEmpty) ...[
              Container(
                width: 76,
                decoration: BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(12)),
                child: VineyardPlan(vineyard: v, labels: false, height: 76),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(v.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(facts, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                if (v.rows.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 8,
                      child: Row(children: [
                        for (final name in [...v.allVarieties, ''])
                          if (v.rows.any((r) => r.variety == name))
                            Expanded(
                              flex: v.rows.where((r) => r.variety == name).length,
                              child: ColoredBox(color: varietyColor(v, name)),
                            ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    v.rows.any((r) => r.variety.isNotEmpty)
                        ? [
                            for (final name in v.allVarieties)
                              if (v.rows.any((r) => r.variety == name))
                                l.varietyShare(
                                    name, l.num0(v.rows.where((r) => r.variety == name).length / v.rows.length * 100)),
                          ].join(' · ')
                        : l.varietiesNotEntered,
                    style: muted,
                  ),
                ] else if (v.allVarieties.isNotEmpty)
                  Text(v.allVarieties.join(', '), style: muted),
                if (v.cadastral.isNotEmpty)
                  Text(v.cadastral.map((c) => cadastralTitle(l, c)).join('; '), style: muted)
                else
                  Text(l.noCadastralShort, style: muted),
                if (v.cadastralAreaHa > 0 && v.areaHa > 0)
                  Text(l.ofCadastral(l.num2(v.cadastralAreaHa), l.num0(v.areaHa / v.cadastralAreaHa * 100)),
                      style: muted),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, size: 28, color: AppColors.muted),
          ]),
        ),
      ),
    );
  }
}
