import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/weather.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/outlook_card.dart';
import '../widgets/push_card.dart';
import '../widgets/responsive.dart';
import '../widgets/warning_card.dart';
import 'entry_form_screen.dart';

/// Početni ekran: šta danas uraditi i kakav je rizik.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final repo = app.repository;
    final t = repo.today(l.localeName.split('_').first);
    final parcel = repo.parcel();
    final text = Theme.of(context).textTheme;
    final w = repo.weather();
    final lastSpray = repo.lastOf(Kinds.protection);
    final warnings = w.warnings(lastSpray, frost: w.frostStage(repo.journal()));

    return ScreenScroll(
      header: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.fullDate(t.date),
                  style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(parcel.name, style: text.headlineMedium),
            ]),
          ),
          Builder(builder: (_) {
            final (icon, color) = skyIcon(t.sky, night: t.night);
            return Icon(icon, size: 30, color: color);
          }),
          const SizedBox(width: 6),
          Text(t.temperatureC == null ? '–' : '${l.num0(t.temperatureC!)}°', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        ]),
        if (repo.isSample) ...[
          const SizedBox(height: 8),
          Text(l.sampleData, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        ],
        const SizedBox(height: 16),
      ],
      first: [
        if (t.backup != null) ...[_BackupCard(t.backup!), const SizedBox(height: 16)],
        _ActionCard(status: t),
        const PushOffer(),
        const SizedBox(height: 20),
        SectionLabel(l.diseaseRisk),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final (i, r) in t.risks.indexed)
              Container(
                constraints: const BoxConstraints(minHeight: kTouch),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: i < t.risks.length - 1 ? const Border(bottom: BorderSide(color: AppColors.divider)) : null,
                ),
                child: Row(children: [
                  Expanded(child: Text(l.disease(r.disease), style: text.titleMedium)),
                  RiskBadge(r.level),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 20),
        SectionLabel(l.outlookTitle),
        OutlookPanel(t.outlook),
        if (t.places.length > 1) ...[
          const SizedBox(height: 20),
          SectionLabel(l.adviceByVariety),
          for (final p in t.places) ...[
            _PlaceCard(advice: p, showVineyard: repo.holding().vineyards.length > 1),
            const SizedBox(height: 8)
          ],
        ],
      ],
      second: [
        _WeatherNow(onMore: () => app.tab = 1),
        const SizedBox(height: 16),
        if (warnings.isNotEmpty) ...[
          SectionLabel(l.warnings),
          for (final x in warnings) ...[WarningCard(x), const SizedBox(height: 8)],
          const SizedBox(height: 16),
        ],
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: t.rainDate == null
                  ? StatTile(label: l.noForecast, value: '–')
                  : StatTile(label: l.rainOn(l.weekday(t.rainDate!)), value: l.millimeters(l.num0(t.rainMm))),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: l.sinceSprayShort,
                value: lastSpray == null ? '–' : l.millimeters(l.num0(w.rainSince(lastSpray.date))),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: l.protectionValid,
                value: t.protectedUntil == null ? l.protectionExpired : l.untilDate(l.dayMonth(t.protectedUntil!)),
                valueColor: t.protectedUntil == null ? AppColors.highFg : null,
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        _StationLine(station: w.station, onTap: () => app.tab = 1),
        const PushLine(),
      ],
    );
  }
}

/// Savet za jednu sortu: njena faza, šta uraditi, najveći rizik i do kada je zaštićena.
class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.advice, required this.showVineyard});
  final PlaceAdvice advice;
  final bool showVineyard;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = advice;
    final top =
        a.risks.isEmpty ? RiskLevel.low : a.risks.map((r) => r.level).reduce((x, y) => x.index >= y.index ? x : y);
    final name = a.place.variety.isEmpty ? a.vineyardName : a.place.variety;
    final sub = [
      if (showVineyard && a.place.variety.isNotEmpty) a.vineyardName,
      if (a.phase.isNotEmpty) l.phase(a.phase),
      a.protectedUntil == null ? l.protectionExpired : l.protectedUntilShort(l.dayMonth(a.protectedUntil!)),
    ].join(' · ');
    return Panel(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: Theme.of(context).textTheme.titleMedium),
            Text(sub, style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(a.actionTitle.display, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            if (a.outlook?.warning case final w?) ...[
              const SizedBox(height: 4),
              Text(
                w.protected
                    ? l.outlookPlaceProtected(l.disease(w.disease), l.weekday(w.date))
                    : l.outlookPlace(l.disease(w.disease), l.weekday(w.date)),
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: w.protected ? AppColors.muted : AppColors.mediumFg),
              ),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        RiskBadge(top),
      ]),
    );
  }
}

/// Vreme sada i danas, krupno; dodir vodi na ekran „Vreme".
class _WeatherNow extends StatelessWidget {
  const _WeatherNow({required this.onMore});
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final w = AppScope.of(context).repository.weather();
    final d = w.todayWeather;
    final tiles = [
      (l.nowLabel, l.degrees(l.num0(w.current.tempC))),
      (l.minMax, l.degreesPair(l.num0(d.tMin), l.num0(w.todayMaxC))),
      (l.rain24h, l.millimeters(l.num0(w.rain24h))),
      (l.leafWet24h, l.hoursD(l.num0(w.leafWet24h))),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(l.weatherToday),
      Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onMore,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final pair in [tiles.sublist(0, 2), tiles.sublist(2)])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    for (final (label, value) in pair)
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(label,
                              style:
                                  const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                          ),
                        ]),
                      ),
                  ]),
                ),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(l.moreWeather,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
                const Icon(Icons.chevron_right_rounded, color: AppColors.primary, size: 26),
              ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}

/// Kratko stanje stanice na dnu.
class _StationLine extends StatelessWidget {
  const _StationLine({required this.station, required this.onTap});
  final StationHealth station;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ok = station.online && station.batteryOk;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.error_rounded,
              size: 22, color: ok ? AppColors.lowFg : AppColors.highFg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${l.station}: ${station.online ? l.stationOk : l.stationOffline} · '
              '${l.battery} ${(station.batteryOk ? l.batteryGood : l.batteryLow).toLowerCase()} · '
              '${l.ago(station.lastDataMinutes)}',
              style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w700),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.status});
  final TodayStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Crveno samo kad treba prskati; inače mirna, zelena kartica.
    final urgent = status.actionKind == Kinds.protection;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration:
          BoxDecoration(color: urgent ? AppColors.alarm : AppColors.primary, borderRadius: BorderRadius.circular(22)),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(urgent ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                color: Colors.white, size: 28),
            const SizedBox(width: 10),
            Text(l.todayDo.toUpperCase(),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1)),
          ]),
          const SizedBox(height: 12),
          Text(status.actionTitle.display,
              style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, height: 1.15)),
          const SizedBox(height: 10),
          Text(status.actionReason.display, style: const TextStyle(fontSize: 17, height: 1.35)),
          if (status.window != null || status.windowNote != null) ...[
            const SizedBox(height: 14),
            SprayWindowBox(window: status.window, note: status.windowNote, today: status.date),
          ],
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.ink),
                icon: const Icon(Icons.check_rounded, size: 26, color: AppColors.primary),
                label: Text(l.done),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => EntryFormScreen(kind: status.actionKind, product: status.actionProduct),
                )),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 110,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 64),
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70, width: 2),
                ),
                onPressed: () => _showWhy(context, status),
                child: Text(l.why),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  void _showWhy(BuildContext context, TodayStatus status) {
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.why, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            for (final w in status.why)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(w.display, style: Theme.of(context).textTheme.bodyLarge),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Upozorenje da noćna rezervna kopija baze ili slanje na Google Drive nije uspelo.
class _BackupCard extends StatelessWidget {
  const _BackupCard(this.problem);
  final BackupProblem problem;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.highBg, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.cloud_off_rounded, color: AppColors.highFg),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(problem.title.display,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.highFg)),
            const SizedBox(height: 4),
            Text(problem.text.display, style: const TextStyle(fontSize: 15, color: AppColors.highFg)),
          ]),
        ),
      ]),
    );
  }
}
