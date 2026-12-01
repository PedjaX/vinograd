import 'package:flutter/material.dart';

import '../app_state.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Parcela: površina, sorte, stanica, poslednji radovi i jezik.
class ParcelScreen extends StatelessWidget {
  const ParcelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final p = app.repository.parcel();
    final recent = app.repository.journal().take(3).toList();
    final text = Theme.of(context).textTheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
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
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.comingSoon))),
            ),
          ]),
          const SizedBox(height: 14),
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: AppColors.mapFill,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mapBorder, width: 2),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.map_outlined, size: 36, color: AppColors.primary),
              const SizedBox(height: 6),
              Text(l.mapPlaceholder,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ]),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: StatTile(
                  label: l.area,
                  value: '${l.num2(p.areaHa)} ha',
                  sub: l.rowsTimesLength(p.rows, l.num0(p.rowLengthM)),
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
          SectionLabel(l.varieties),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final v in p.varieties)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
                child: Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
          ]),
          const SizedBox(height: 20),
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
                    Expanded(child: Text(entryTitle(l, e), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                    Text(l.dayMonth(e.date),
                        style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600)),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 20),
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
      ),
    );
  }
}
