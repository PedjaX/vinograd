import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';

/// Da li je aplikacija predvidela ono što je viđeno u vinogradu: zbir po
/// bolesti, pa svaki pregled po vinogradu i sorti. Samo prikaz.
class AccuracyScreen extends StatefulWidget {
  const AccuracyScreen({super.key});

  @override
  State<AccuracyScreen> createState() => _AccuracyScreenState();
}

class _AccuracyScreenState extends State<AccuracyScreen> {
  Future<AccuracyReport>? _report;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report ??= AppScope.of(context).repository.accuracy();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          iconSize: 30,
          tooltip: l.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l.accuracyTitle),
      ),
      body: FutureBuilder<AccuracyReport>(
        future: _report,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return _Failed(onRetry: _retry);
          return CenteredBox(child: _Report(snap.data!));
        },
      ),
    );
  }

  void _retry() => setState(() => _report = AppScope.of(context).repository.accuracy());
}

class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(l.loadError, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          FilledButton.icon(icon: const Icon(Icons.refresh_rounded), label: Text(l.retry), onPressed: onRetry),
        ]),
      ),
    );
  }
}

const _muted = TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w600);

class _Report extends StatelessWidget {
  const _Report(this.report);
  final AccuracyReport report;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = report;
    final many = AppScope.of(context).repository.holding().vineyards.length > 1;
    final title = Theme.of(context).textTheme.titleMedium;
    if (r.places.isEmpty) {
      return ListView(padding: const EdgeInsets.all(16), children: [Text(l.accuracyEmpty, style: _muted)]);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(l.accuracyIntro, style: _muted),
        const SizedBox(height: 16),
        SectionLabel(l.accuracySeason('${r.year}')),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, s) in r.diseases.indexed) ...[
              if (i > 0) const Divider(height: 24, color: AppColors.divider),
              Text(l.disease(s.disease), style: title),
              const SizedBox(height: 2),
              Text(_score(l, s), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              if (s.hint.isNotEmpty) Text(_hint(l, s.hint), style: _muted),
            ],
          ]),
        ),
        const SizedBox(height: 10),
        Text(l.accuracyManual, style: _muted),
        for (final p in r.places) ...[
          const SizedBox(height: 20),
          SectionLabel(_name(p, many)),
          for (final c in p.checks) ...[_CheckTile(c), const SizedBox(height: 8)],
        ],
      ],
    );
  }

  static String _name(PlaceAccuracy p, bool many) => p.place.variety.isEmpty
      ? p.vineyardName
      : many
          ? '${p.vineyardName}: ${p.place.variety}'
          : p.place.variety;

  static String _score(AppLocalizations l, AccuracyScore s) =>
      l.accuracyScore('${s.hits}', '${s.missed}', '${s.falseAlarms}');

  static String _hint(AppLocalizations l, String code) => switch (code) {
        'ok' => l.hintOk,
        'strict' => l.hintStrict,
        'loose' => l.hintLoose,
        _ => l.hintFew,
      };
}

class _CheckTile extends StatelessWidget {
  const _CheckTile(this.check);
  final AccuracyCheck check;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = check;
    final level = l.risk(c.level).toLowerCase();
    final from = c.riskFrom == null ? '' : l.dayMonth(c.riskFrom!);
    final (icon, color, text) = switch (c.verdict) {
      'hit' => (Icons.check_circle_rounded, AppColors.lowFg, l.verdictHit(level, from)),
      'quiet' => (Icons.check_circle_rounded, AppColors.lowFg, l.verdictQuiet),
      'missed' => (Icons.error_rounded, AppColors.highFg, l.verdictMissed),
      'false_alarm' => (Icons.notifications_off_rounded, AppColors.mediumFg, l.verdictFalseAlarm(level, from)),
      'protected' => (Icons.shield_outlined, AppColors.muted, l.verdictProtected),
      'too_early' => (
          Icons.schedule_rounded,
          AppColors.muted,
          l.verdictTooEarly(c.recheckOn == null ? '' : l.dayMonth(c.recheckOn!))
        ),
      'ongoing' => (Icons.more_horiz_rounded, AppColors.muted, l.verdictOngoing),
      _ => (Icons.help_outline_rounded, AppColors.muted, l.verdictNoData),
    };
    return Panel(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 26, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.dayMonth(c.date), style: _muted),
            Text(l.symptom(c.symptom), style: Theme.of(context).textTheme.titleMedium),
            Text(text, style: TextStyle(fontSize: 16, color: color, fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
    );
  }
}
