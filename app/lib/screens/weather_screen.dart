import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/weather.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';
import 'phase_form_screen.dart';

/// Vreme u vinogradu: kiša po periodima, kiša od prskanja, fenofaze,
/// toplotna suma, prognoza i stanje stanice. Detalji su na dodir.
class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final w = repo.weather();
    final journal = repo.journal();
    final lastSpray = repo.lastOf(Kinds.protection);
    final phases = w.phases(journal);
    final text = Theme.of(context).textTheme;

    return ScreenScroll(
      header: [
        Text(l.weatherTitle, style: text.headlineMedium),
        const SizedBox(height: 2),
        Text(l.stationLine(w.station.id, w.station.lastDataMinutes),
            style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w700)),
        if (repo.isSample) ...[
          const SizedBox(height: 6),
          Text(l.sampleData, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        ],
        const SizedBox(height: 16),
      ],
      first: [
        _RainCard(w: w),
        const SizedBox(height: 16),
        _SinceSprayCard(w: w, lastSpray: lastSpray),
        const SizedBox(height: 20),
        _PhasesCard(w: w, phases: phases),
      ],
      second: [
        _GddCard(w: w, phases: phases),
        const SizedBox(height: 16),
        _ForecastCard(w: w),
        const SizedBox(height: 16),
        _SeasonCard(w: w),
        const SizedBox(height: 16),
        _StationCard(station: w.station),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          icon: const Icon(Icons.schedule_rounded),
          label: Text(l.hourlyDetails),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => HourlyScreen(w: w))),
        ),
      ],
    );
  }
}

const _small = TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w700);

class _RainCard extends StatelessWidget {
  const _RainCard({required this.w});
  final WeatherSummary w;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final last30 = w.lastDays(30);
    final tiles = [
      (l.days7, w.rainLast(7)),
      (l.days14, w.rainLast(14)),
      (l.days30, w.rainLast(30)),
      (l.sinceSeason(l.dayMonth(w.seasonStart)), w.rainSeason),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(l.rainSection),
      Panel(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            for (final (i, (label, mm)) in tiles.indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label,
                      style: const TextStyle(fontSize: 14, color: AppColors.muted, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: l.num0(mm), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                      const TextSpan(text: ' mm', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ])),
                  ),
                ]),
              ),
            ],
          ]),
          const SizedBox(height: 16),
          Text(l.rainChart, style: _small),
          const SizedBox(height: 8),
          RainBars(
            values: [for (final d in last30) d.rainMm],
            firstLabel: l.dayMonth(last30.first.date),
            lastLabel: l.today,
          ),
        ]),
      ),
    ]);
  }
}

class _SinceSprayCard extends StatelessWidget {
  const _SinceSprayCard({required this.w, required this.lastSpray});
  final WeatherSummary w;
  final JournalEntry? lastSpray;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = lastSpray;
    if (s == null) {
      return Panel(child: Text(l.noSprayYet, style: Theme.of(context).textTheme.bodyLarge));
    }
    final mm = w.rainSince(s.date);
    final (label, bg, fg) = mm >= kRainWashMm
        ? (l.sprayWashed, AppColors.highBg, AppColors.highFg)
        : mm >= kRainWarnMm
            ? (l.sprayWatch, AppColors.mediumBg, AppColors.mediumFg)
            : (l.sprayOk, AppColors.lowBg, AppColors.lowFg);
    final days = w.today.difference(DateTime(s.date.year, s.date.month, s.date.day)).inDays + 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(l.sinceSpray),
      Panel(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(entryTitle(l, s), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text(l.dayMonth(s.date), style: _small),
              ]),
            ),
            Text(l.millimeters(l.num0(mm)), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          Container(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
              child: Text(label, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 14),
          WashMeter(mm: mm, warnMm: kRainWarnMm, washMm: kRainWashMm),
          const SizedBox(height: 6),
          Text(l.sprayScaleHint, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
          const SizedBox(height: 12),
          RainBars(
            height: 70,
            values: [for (final d in w.lastDays(30)) d.rainMm],
            highlightFrom: 30 - days,
            firstLabel: l.dayMonth(w.lastDays(30).first.date),
            lastLabel: l.today,
          ),
        ]),
      ),
    ]);
  }
}

class _PhasesCard extends StatelessWidget {
  const _PhasesCard({required this.w, required this.phases});
  final WeatherSummary w;
  final List<PhaseSpan> phases;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(l.phasesSection),
      if (phases.isEmpty) Panel(child: Text(l.noPhasesYet, style: Theme.of(context).textTheme.bodyLarge)),
      if (phases.isNotEmpty)
        Panel(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final (i, p) in phases.reversed.indexed)
              InkWell(
                onTap: () => showPhaseSheet(context, p),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 72),
                  padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                  decoration: BoxDecoration(
                    color: p.ongoing ? AppColors.primarySoft : null,
                    borderRadius: i == 0 ? const BorderRadius.vertical(top: Radius.circular(18)) : null,
                    border: i < phases.length - 1 ? const Border(bottom: BorderSide(color: AppColors.divider)) : null,
                  ),
                  child: LayoutBuilder(builder: (context, box) {
                    // Na uskom telefonu kiša i temperatura idu ispod datuma, da naziv faze ne puca.
                    final narrow = box.maxWidth < 420;
                    final rain = l.millimeters(l.num0(p.stats.rainMm));
                    final temp = l.degrees(l.num0(p.stats.tMean));
                    return Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Flexible(
                              child: Text(l.phase(p.phase),
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                            ),
                            if (p.ongoing) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration:
                                    BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(999)),
                                child: Text(l.phaseNow,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1)),
                              ),
                            ],
                          ]),
                          Text(_range(l, p), style: _small),
                          if (narrow) ...[
                            const SizedBox(height: 4),
                            Row(children: [
                              _InlineStat(icon: Icons.water_drop_outlined, value: rain),
                              const SizedBox(width: 16),
                              _InlineStat(icon: Icons.thermostat_rounded, value: temp),
                            ]),
                          ],
                        ]),
                      ),
                      if (!narrow) ...[
                        _MiniStat(icon: Icons.water_drop_outlined, value: rain),
                        const SizedBox(width: 10),
                        _MiniStat(icon: Icons.thermostat_rounded, value: temp),
                      ],
                      const Icon(Icons.chevron_right_rounded, size: 28, color: AppColors.muted),
                    ]);
                  }),
                ),
              ),
          ]),
        ),
      const SizedBox(height: 8),
      Text(l.phasesHint, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        icon: const Icon(Icons.flag_outlined, color: AppColors.primary),
        label: Text(l.markPhase),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PhaseFormScreen())),
      ),
    ]);
  }
}

String _range(AppLocalizations l, PhaseSpan p) {
  final from = l.dayMonth(p.stats.from);
  final days = l.daysCount(p.stats.days);
  if (p.ongoing) return '${l.phaseOngoing(from)} · $days';
  return '${l.phaseRange(from, l.dayMonth(p.stats.to))} · $days';
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({required this.icon, required this.value});
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18, color: AppColors.muted),
        const SizedBox(width: 4),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      ]);
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.value});
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 62,
        child: Column(children: [
          Icon(icon, size: 20, color: AppColors.muted),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800), maxLines: 1),
        ]),
      );
}

/// Vreme tokom jedne fenofaze.
void showPhaseSheet(BuildContext context, PhaseSpan p) {
  final l = AppLocalizations.of(context);
  final s = p.stats;
  final rows = [
    (Icons.water_drop_outlined, l.statRain, l.millimeters(l.num0(s.rainMm))),
    (Icons.event_repeat_rounded, l.statRainDays, '${s.rainDays}'),
    (Icons.thermostat_rounded, l.statTempMean, l.degrees(l.num1(s.tMean))),
    (Icons.swap_vert_rounded, l.minMax, l.degreesPair(l.num0(s.tMin), l.num0(s.tMax))),
    (Icons.eco_outlined, l.statLeafWet, l.hoursD(l.num0(s.leafWetHours))),
    (Icons.wb_sunny_outlined, l.statSun, l.hoursD(l.num0(s.sunHours))),
    (Icons.solar_power_outlined, l.statRadiation, l.kwh(l.num0(s.radiationKWh))),
    (Icons.local_fire_department_outlined, l.statGdd, l.gddValue(l.num0(s.gdd))),
    if (s.hotDays > 0) (Icons.warning_amber_rounded, l.statHotDays, '${s.hotDays}'),
    (Icons.air_rounded, l.statEt0, l.millimeters(l.num0(s.et0Mm))),
  ];
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
          Text(l.phase(p.phase), style: Theme.of(context).textTheme.headlineMedium),
          Text(_range(l, p), style: _small),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.mediumBg, borderRadius: BorderRadius.circular(14)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.lightbulb_outline_rounded, color: AppColors.mediumFg),
              const SizedBox(width: 10),
              Expanded(
                child: Text(l.phaseTip(p.phase),
                    style: const TextStyle(fontSize: 17, color: AppColors.mediumFg, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Text(l.weatherInPhase, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          for (final (i, (icon, label, value)) in rows.indexed)
            Container(
              constraints: const BoxConstraints(minHeight: 52),
              decoration: BoxDecoration(
                border: i < rows.length - 1 ? const Border(bottom: BorderSide(color: AppColors.divider)) : null,
              ),
              child: Row(children: [
                Icon(icon, size: 24, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: LabelValue(
                    label: label,
                    value: value,
                    labelStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    valueStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    ),
  );
}

class _GddCard extends StatelessWidget {
  const _GddCard({required this.w, required this.phases});
  final WeatherSummary w;
  final List<PhaseSpan> phases;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final values = w.gddCumulative;
    final marks = [
      for (final p in phases)
        if (p.phase != Phases.budbreak)
          (p.stats.from.difference(w.seasonStart).inDays, l.phase(p.phase).split(' ').first),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(l.gddSection),
      Panel(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Flexible(
              child: Text(l.gddValue(NumberFormat('#,##0', l.localeName).format(w.gddTotal)),
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1)),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(l.gddTodayAdd(l.num0(w.todayWeather.gdd)), style: _small),
            ),
          ]),
          const SizedBox(height: 4),
          Text(l.sinceSeason(l.dayMonth(w.seasonStart)), style: _small),
          const SizedBox(height: 12),
          GddLine(values: values, marks: marks),
          const SizedBox(height: 8),
          Text(l.gddExplain, style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.35)),
        ]),
      ),
    ]);
  }
}

class _ForecastCard extends StatelessWidget {
  const _ForecastCard({required this.w});
  final WeatherSummary w;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fit = w.forecastFit;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(l.forecastSection),
      if (w.forecast.isEmpty)
        Panel(child: Text(l.forecastMissing, style: const TextStyle(fontSize: 16, color: AppColors.muted)))
      else
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Row(children: [
            for (final f in w.forecast)
              Expanded(
                child: Column(children: [
                  Text(f.date == w.today ? l.today : DateFormat('EEE', l.localeName).format(f.date).replaceAll('.', ''),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.muted)),
                  const SizedBox(height: 6),
                  Builder(builder: (_) {
                    // Kiša i grmljavina pre svega, pa vrućina (upozorenje), pa nebo.
                    final sky = f.rainMm >= 1 && f.sky != 'storm' && f.sky != 'snow' ? 'rain' : f.sky;
                    final (icon, color) = f.tMax > kHeatC && sky != 'rain' && sky != 'storm'
                        ? (Icons.local_fire_department_rounded, AppColors.alarm)
                        : skyIcon(sky);
                    return Icon(icon, size: 28, color: color);
                  }),
                  const SizedBox(height: 6),
                  Text(l.degrees(l.num0(f.tMax)),
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: f.tMax > kHeatC ? AppColors.highFg : AppColors.ink)),
                  Text(l.degrees(l.num0(f.tMin)), style: _small),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(rainText(l, f.rainMm),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF2F6FA8))),
                    ),
                  ),
                ]),
              ),
          ]),
        ),
      if (w.forecast.isNotEmpty && fit != null) ...[
        const SizedBox(height: 8),
        Text(_fitText(l, fit), style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.35)),
      ],
    ]);
  }
}

/// Kiša u prognozi: slaba kiša (ispod 1 mm) se ne prikazuje kao da je nema.
String rainText(AppLocalizations l, double mm) => mm >= 1
    ? l.millimeters(l.num0(mm))
    : mm > 0
        ? l.millimeters('< 1')
        : '–';

String _fitText(AppLocalizations l, ForecastFit f) {
  final raw = f.tempErr;
  if (raw == null) return l.forecastLearning(f.days, f.minDays);
  if (f.temp) return l.forecastCorrected(l.num1(f.tempErrCorrected ?? raw), l.num1(raw));
  if (f.humidity) return l.forecastCorrectedHumidity;
  return l.forecastNoCorrection(l.num1(raw));
}

class _SeasonCard extends StatelessWidget {
  const _SeasonCard({required this.w});
  final WeatherSummary w;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = w.season;
    final frost = w.frostDays;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(l.seasonSection),
      TileGrid(
        children: [
          StatTile(
            label: l.frostDays,
            value: '${frost.length}',
            sub: frost.isEmpty ? null : l.frostLast(l.dayMonth(frost.last.date), l.num1(frost.last.tMin)),
          ),
          StatTile(label: l.statHotDays, value: '${s.hotDays}'),
          StatTile(label: l.statLeafWet, value: l.hoursD(l.num0(s.leafWetHours))),
          StatTile(label: l.statSun, value: l.hoursD(l.num0(s.sunHours))),
        ],
      ),
    ]);
  }
}

class _StationCard extends StatelessWidget {
  const _StationCard({required this.station});
  final StationHealth station;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = [
      (
        Icons.battery_full_rounded,
        l.battery,
        station.batteryV == null
            ? '–'
            : '${station.batteryOk ? l.batteryGood : l.batteryLow} · ${l.volts(l.num1(station.batteryV!))}',
        station.batteryOk
      ),
      (
        Icons.solar_power_outlined,
        l.solarPanel,
        station.solarV == null
            ? '–'
            : '${station.solarV! >= 1 ? l.solarCharging : l.solarIdle} · ${l.volts(l.num1(station.solarV!))}',
        true
      ),
      (Icons.sensors_rounded, l.lastDataLabel, l.ago(station.lastDataMinutes), station.online),
      (
        Icons.signal_cellular_alt_rounded,
        l.gaps30,
        station.gaps30d == 0 ? l.noGaps : l.gapsValue(station.gaps30d, l.num0(station.longestGapHours)),
        station.gaps30d == 0
      ),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(l.stationSection),
      Panel(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (final (i, (icon, label, value, ok)) in rows.indexed)
            Container(
              constraints: const BoxConstraints(minHeight: kTouch),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                border: i < rows.length - 1 ? const Border(bottom: BorderSide(color: AppColors.divider)) : null,
              ),
              child: Row(children: [
                Icon(icon, size: 24, color: ok ? AppColors.lowFg : AppColors.mediumFg),
                const SizedBox(width: 12),
                Expanded(
                  child: LabelValue(
                    label: label,
                    value: value,
                    labelStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    valueStyle: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800, color: ok ? AppColors.ink : AppColors.mediumFg),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

/// Poslednja 24 sata, po satu: sve vrednosti sa stanice.
class HourlyScreen extends StatelessWidget {
  const HourlyScreen({super.key, required this.w});
  final WeatherSummary w;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cols = [l.colHour, l.colTemp, l.colHumidity, l.colDew, l.colRain, l.colLeaf, l.colWind, l.colSun];
    const head = TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.muted);
    const cell = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    Widget c(String s, {TextStyle style = cell}) =>
        Expanded(child: Text(s, textAlign: TextAlign.right, style: style, maxLines: 1));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.hourlyTitle)),
      ),
      body: CenteredBox(
        maxWidth: 760,
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          Text(l.hourlyLegend, style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.35)),
          const SizedBox(height: 12),
          // Osam kolona ne staje na uzak telefon: tada se tabela pomera levo-desno.
          LayoutBuilder(builder: (context, box) {
            const minWidth = 500.0;
            final table = Panel(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    SizedBox(width: 44, child: Text(cols.first, style: head)),
                    for (final h in cols.skip(1)) c(h, style: head),
                  ]),
                ),
                for (final h in w.hours.reversed)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.divider))),
                    child: Row(children: [
                      SizedBox(
                          width: 44,
                          child: Text(DateFormat('HH', l.localeName).format(h.time),
                              style: cell.copyWith(fontWeight: FontWeight.w800))),
                      c('${l.num0(h.tempC)}°'),
                      c(l.num0(h.humidity)),
                      c('${l.num0(h.dewPointC)}°'),
                      c(h.rainMm > 0 ? l.num1(h.rainMm) : '–'),
                      c(h.leafWetMin > 0 ? '${h.leafWetMin}' : '–'),
                      c(l.num1(h.windMs)),
                      c(l.num0(h.radiationW)),
                    ]),
                  ),
              ]),
            );
            if (box.maxWidth >= minWidth) return table;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.swipe_rounded, size: 20, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(l.hourlySwipe,
                      style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: minWidth, child: table),
              ),
            ]);
          }),
        ]),
      ),
    );
  }
}
