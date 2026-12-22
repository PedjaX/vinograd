import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';

/// Bela kartica sa zaobljenim uglovima.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.radius = 18});

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(radius)),
        child: child,
      );
}

/// Siv naslov iznad grupe.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge),
      );
}

/// Oblik, pozadina i boja za nivo rizika.
(IconData, Color, Color) riskLook(RiskLevel level) => switch (level) {
      RiskLevel.high => (Icons.warning_rounded, AppColors.highBg, AppColors.highFg),
      RiskLevel.medium => (Icons.square_rounded, AppColors.mediumBg, AppColors.mediumFg),
      RiskLevel.low => (Icons.circle, AppColors.lowBg, AppColors.lowFg),
    };

/// Oznaka rizika: boja, oblik i reč, da se razlikuje i bez boja.
class RiskBadge extends StatelessWidget {
  const RiskBadge(this.level, {super.key});
  final RiskLevel level;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (shape, bg, fg) = riskLook(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(shape, size: 16, color: fg),
        const SizedBox(width: 8),
        Text(l.risk(level), style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

/// Mali podatak: naslov i vrednost.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.sub, this.valueColor});

  final String label;
  final String value;
  final String? sub;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.all(12),
        radius: 16,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.muted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          // Na uskom ekranu vrednost se smanji da stane, umesto da se odseče sa „…".
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: valueColor ?? AppColors.ink),
                maxLines: 1),
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!, style: const TextStyle(fontSize: 14, color: AppColors.muted, fontWeight: FontWeight.w600)),
          ],
        ]),
      );
}

/// Ikona za vrstu rada.
IconData kindIcon(String kind) => switch (kind) {
      Kinds.protection => Icons.shield_outlined,
      Kinds.pruning => Icons.content_cut_rounded,
      Kinds.greenPruning => Icons.eco_outlined,
      Kinds.fertilizing => Icons.inventory_2_outlined,
      Kinds.harvest => Icons.local_florist_outlined,
      Kinds.observation => Icons.visibility_outlined,
      Kinds.tying => Icons.link_rounded,
      Kinds.soilWork => Icons.agriculture_outlined,
      Kinds.mowing => Icons.grass_rounded,
      Kinds.irrigation => Icons.water_drop_outlined,
      _ => Icons.more_horiz_rounded,
    };

/// Kratak opis upisa za liste: „Sumpor, 3,0 kg/ha" ili „Zelena rezidba".
String entryTitle(AppLocalizations l, JournalEntry e) {
  if (e.phase != null) return l.phaseStarted(l.phase(e.phase!));
  if (e.items.length == 1 && e.items.first.code != null && e.items.first.doseHa > 0) {
    return l.doseWithUnit(l.itemName(e.items.first), l.num1(e.items.first.doseHa));
  }
  if (e.items.length == 1 && e.items.first.isFertilizer && e.items.first.amount > 0) {
    final i = e.items.first;
    return '${i.name}, ${l.fertAmountText(i.amount, i.unit)}';
  }
  if (e.items.isNotEmpty) {
    final names = e.items.map(l.itemName).toList();
    return names.length <= 3 ? names.join(' + ') : l.andMore(names.take(2).join(' + '), '${names.length - 2}');
  }
  if (e.product != null && e.doseKgHa != null && Fertilizer.isFertilizer(e.product)) {
    return l.doseTonnes(l.product(e.product!), l.num1(e.doseKgHa! / 1000));
  }
  if (e.product != null && e.doseKgHa != null) {
    return l.doseWithUnit(l.product(e.product!), l.num1(e.doseKgHa!));
  }
  return l.kind(e.kind);
}

/// Redovi ispod naslova prskanja: voda i svaki preparat sa dozom.
List<String> sprayLines(AppLocalizations l, JournalEntry e) {
  if (e.items.isEmpty || e.items.first.code != null) return const [];
  final out = <String>[];
  final area = e.areaHa ?? 0;
  if ((e.waterL ?? 0) > 0 && area > 0) {
    out.add(l.sprayWaterLine(l.numMax(e.waterL!, 0), l.numMax(e.waterL! / area, 0), l.num2(area)));
  }
  for (final i in e.items) {
    if (i.isFertilizer) {
      // Đubrivo: količina je već u naslovu; ovde po hektaru i hraniva.
      final parts = <String>[
        if (i.doseHa > 0) '${l.fertAmountText(i.doseHa, i.unit)}/ha',
        if (i.doseHa > 0 && l.nutrientsPerHa(i, i.doseHa).isNotEmpty) l.nutrientsPerHa(i, i.doseHa, suffix: '/ha'),
      ];
      if (parts.isNotEmpty) out.add(parts.join(' · '));
      continue;
    }
    final parts = <String>[
      if (i.amount > 0) l.amount(i.amount, i.unit),
      if (i.doseHa > 0) '${l.numMax(i.doseHa)} ${i.unit}/ha',
      if (i.concentrationPct > 0) l.sprayConcentration(l.numMax(i.concentrationPct)),
      if (i.copperKgHa > 0) l.sprayCopper(l.numMax(i.copperKgHa)),
    ];
    out.add('${i.name}: ${parts.join(' · ')}');
  }
  return out;
}

/// Mreža pločica bez fiksne visine: svaki red je visok koliko njegov najviši
/// sadržaj, pa duži tekst na uskom telefonu ne ispada iz pločice.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.children, this.columns = 2, this.spacing = 8, this.minHeight = 0});

  final List<Widget> children;
  final int columns;
  final double spacing;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
      rows.add(IntrinsicHeight(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var j = 0; j < columns; j++) ...[
              if (j > 0) SizedBox(width: spacing),
              Expanded(child: i + j < children.length ? children[i + j] : const SizedBox.shrink()),
            ],
          ]),
        ),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

/// Red „naziv ... vrednost". Kada oba ne staju u jedan red (uzak telefon, dug
/// tekst), vrednost prelazi ispod naziva umesto da gura naziv slovo po slovo.
class LabelValue extends StatelessWidget {
  const LabelValue({super.key, required this.label, required this.value, this.labelStyle, this.valueStyle});

  final String label;
  final String value;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 2,
        children: [
          Text(label, style: labelStyle),
          Text(value, style: valueStyle),
        ],
      );
}

/// Obavezna potvrda pre svakog brisanja. Vraća true samo ako je korisnik potvrdio.
Future<bool> confirmDelete(BuildContext context, String question, {String? detail, String? action}) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(question),
      content: detail == null ? null : Text(detail, style: const TextStyle(fontSize: 17)),
      actions: [
        TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(l.cancel)),
        TextButton(
          onPressed: () => Navigator.of(d).pop(true),
          child: Text(action ?? l.delete, style: const TextStyle(color: AppColors.highFg)),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Ikonica vremena za stanje neba sa servera (clear, partly, cloudy, fog, rain,
/// snow, storm). Nepoznato stanje: termometar, nikad izmišljeno sunce.
(IconData, Color) skyIcon(String sky, {bool night = false}) {
  const sun = Color(0xFFB8860B), moon = Color(0xFF5A6B8C), cloud = Color(0xFF7A8794), rain = Color(0xFF2F6FA8);
  return switch (sky) {
    'clear' => night ? (Icons.nightlight_round, moon) : (Icons.wb_sunny_rounded, sun),
    'partly' => night ? (Icons.nights_stay_rounded, moon) : (Icons.wb_cloudy_rounded, cloud),
    'cloudy' => (Icons.cloud_rounded, cloud),
    'fog' => (Icons.foggy, cloud),
    'rain' => (Icons.water_drop_rounded, rain),
    'snow' => (Icons.ac_unit_rounded, rain),
    'storm' => (Icons.thunderstorm_rounded, rain),
    _ => (Icons.thermostat_rounded, AppColors.muted),
  };
}
