import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import 'common.dart';

/// Izbor gde je rad urađen: ceo vinograd i/ili pojedine sorte u njemu. Prikazuje se samo kad
/// posed ima više od jedne sorte ili vinograda.
class PlacePicker extends StatelessWidget {
  const PlacePicker({super.key, required this.title, required this.selected, required this.onChanged});

  final String title;
  final Set<Place> selected;
  final ValueChanged<Set<Place>> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final h = AppScope.of(context).repository.holding();
    if (h.places.length <= 1) return const SizedBox.shrink();
    final vineyards = h.vineyards.where((v) => v.places.isNotEmpty).toList();
    const label = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(title),
      for (final v in vineyards) ...[
        // Ceo vinograd: uključi ili isključi sve njegove sorte.
        Align(
          alignment: Alignment.centerLeft,
          child: FilterChip(
            label: Text('${v.name} (${l.num2(v.areaHa)} ha)',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            selected: v.places.every(selected.contains),
            onSelected: (on) =>
                onChanged(on ? {...selected, ...v.places} : ({...selected}..removeWhere((p) => p.vineyardId == v.id))),
          ),
        ),
        // Pojedine sorte u tom vinogradu.
        if (v.allVarieties.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 20, top: 8),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in v.places)
                FilterChip(
                  label: Text('${p.variety} (${l.num2(v.varietyAreaHa(p.variety))} ha)', style: label),
                  selected: selected.contains(p),
                  onSelected: (on) => onChanged(on ? {...selected, p} : ({...selected}..remove(p))),
                ),
            ]),
          ),
        const SizedBox(height: 10),
      ],
      if (selected.isEmpty)
        Text(l.placesNone, style: const TextStyle(fontSize: 16, color: AppColors.highFg, fontWeight: FontWeight.w700)),
    ]);
  }
}

/// Mesta upisa po redu iz poseda (da se uvek prikazuju istim redom).
List<Place> orderedPlaces(Holding h, Set<Place> selected) => [
      for (final p in h.places)
        if (selected.contains(p)) p,
    ];

/// Kratak opis gde je rad urađen: „Gornji: Sremska zelenika, Panonija“.
String placesText(AppLocalizations l, Holding h, List<Place> places) {
  if (places.isEmpty) return l.wholeHolding;
  final many = h.vineyards.length > 1;
  final parts = <String>[];
  for (final v in h.vineyards) {
    final here = places.where((p) => p.vineyardId == v.id).toList();
    if (here.isEmpty) continue;
    final names = here.map((p) => p.variety.isEmpty ? v.name : p.variety).join(', ');
    parts.add(many && here.any((p) => p.variety.isNotEmpty) ? '${v.name}: $names' : names);
  }
  return parts.isEmpty ? l.wholeHolding : parts.join(' · ');
}
