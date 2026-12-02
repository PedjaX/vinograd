import 'package:flutter/material.dart';

import '../data/weather.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';

/// Jedno upozorenje: boja, ikona, naslov i objašnjenje.
class WarningCard extends StatelessWidget {
  const WarningCard(this.warning, {super.key});
  final WeatherWarning warning;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final w = warning;
    String n0(double? v) => l.num0(v ?? 0);
    String day(DateTime? d) => d == null ? '' : '${l.weekday(d)}, ${l.dayMonth(d)}';
    final (IconData icon, Color bg, Color fg, String title, String body) = switch (w.kind) {
      WarningKind.washedOff => (
          Icons.water_drop_rounded,
          AppColors.highBg,
          AppColors.highFg,
          l.warnWashedOff,
          l.warnWashedOffBody(l.dayMonth(w.date!), n0(w.value)),
        ),
      WarningKind.rainWatch => (
          Icons.water_drop_outlined,
          AppColors.mediumBg,
          AppColors.mediumFg,
          l.warnRainWatch,
          l.warnRainWatchBody(l.dayMonth(w.date!), n0(w.value)),
        ),
      WarningKind.heat => (
          Icons.local_fire_department_rounded,
          AppColors.highBg,
          AppColors.highFg,
          l.warnHeat(day(w.date)),
          l.warnHeatBody(n0(w.value)),
        ),
      WarningKind.frost => (
          Icons.ac_unit_rounded,
          const Color(0xFFDCE9F5),
          const Color(0xFF1F4E79),
          l.warnFrost(day(w.date)),
          switch (w.frost) {
            FrostStage.dormant => l.warnFrostBodyDormant(l.num1(w.value ?? 0)),
            FrostStage.swelling => l.warnFrostBodySwelling(l.num1(w.value ?? 0)),
            FrostStage.afterHarvest => l.warnFrostBodyAutumn(l.num1(w.value ?? 0)),
            _ => l.warnFrostBody(l.num1(w.value ?? 0)),
          },
        ),
      WarningKind.sprayDay => (
          Icons.check_circle_rounded,
          AppColors.lowBg,
          AppColors.lowFg,
          l.warnSprayDay,
          [
            l.warnSprayDayBody(l.num1(w.value ?? 0)),
            if ((w.value2 ?? 0) > kSulfurMaxC) l.warnSprayHot(n0(w.value2)),
          ].join(' '),
        ),
      WarningKind.noSprayDay => (
          Icons.do_not_disturb_on_outlined,
          AppColors.chip,
          AppColors.muted,
          l.warnNoSprayDay,
          l.warnNoSprayDayBody(l.num1(w.value ?? 0)),
        ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: fg, size: 26),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_cap(title), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: fg)),
            const SizedBox(height: 2),
            Text(body, style: const TextStyle(fontSize: 16, color: AppColors.ink, height: 1.3)),
          ]),
        ),
      ]),
    );
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
