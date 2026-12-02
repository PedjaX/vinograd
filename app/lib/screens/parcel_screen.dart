import 'package:flutter/material.dart';

import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../data/coordinates.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/phase_sheet.dart';
import '../widgets/responsive.dart';
import 'parcel_edit_screen.dart';

/// Parcela: položaj, površina, sorte, fenofaze ove sezone, stanica, poslednji radovi i jezik.
class ParcelScreen extends StatelessWidget {
  const ParcelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final p = app.repository.parcel();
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
            tooltip: l.editParcel,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(context, p),
          ),
        ]),
        const SizedBox(height: 14),
      ],
      first: [
        _LocationCard(parcel: p, onEdit: () => _edit(context, p)),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: StatTile(
                label: l.area,
                value: '${l.num2(p.areaHa)} ha',
                sub: p.areaHa > 0
                    ? [
                        l.rowsTimesLength(p.rows, l.num0(p.rowLengthM)),
                        if (p.vines > 0) l.vinesAbout(p.vines),
                      ].join('\n')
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
      ],
      second: [
        SectionLabel(l.phasesThisSeason('${app.repository.now.year}')),
        const PhaseList(),
        const SizedBox(height: 6),
        Text(l.phasesWhy, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        const SizedBox(height: 20),
        SectionLabel(l.varieties),
        if (p.varieties.isEmpty) Text(l.noVarieties, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final v in p.varieties)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
              child: Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
        ]),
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
}

void _edit(BuildContext context, Parcel p) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ParcelEditScreen(parcel: p)));

/// Gde je parcela: katastar i koordinate, sa dugmetom za Google mape.
class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.parcel, required this.onEdit});
  final Parcel parcel;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = parcel;
    final cadastre = [
      if (p.cadastralMunicipality.isNotEmpty) l.cadastralMunicipalityShort(p.cadastralMunicipality),
      if (p.cadastralNumber.isNotEmpty) l.cadastralNumberShort(p.cadastralNumber),
    ].join(', ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.mapFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.mapBorder, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.place_outlined, size: 30, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                cadastre.isNotEmpty ? cadastre : (p.hasLocation ? l.locationSection : l.locationMissing),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              if (p.hasLocation)
                Text(formatLatLon(p.lat!, p.lon!),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.muted)),
              if (!p.hasLocation)
                Text(l.locationMissingHint, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        if (p.hasLocation)
          OutlinedButton.icon(
            icon: const Icon(Icons.map_outlined, color: AppColors.primary),
            label: Text(l.openInMaps),
            onPressed: () => launchUrl(googleMapsUri(p.lat!, p.lon!), mode: LaunchMode.externalApplication),
          )
        else
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_location_alt_outlined, color: AppColors.primary),
            label: Text(l.enterLocation),
            onPressed: onEdit,
          ),
      ]),
    );
  }
}
