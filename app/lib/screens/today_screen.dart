import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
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

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.fullDate(t.date),
                    style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(parcel.name, style: text.headlineMedium),
              ]),
            ),
            const Icon(Icons.wb_sunny_outlined, size: 30, color: Color(0xFFB8860B)),
            const SizedBox(width: 6),
            Text('${l.num0(t.temperatureC)}°', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ]),
          if (repo.isSample) ...[
            const SizedBox(height: 8),
            Text(l.sampleData, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
          ],
          const SizedBox(height: 16),
          _ActionCard(status: t),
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
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: StatTile(label: l.rainOn(l.weekday(t.rainDate)), value: l.millimeters(l.num0(t.rainMm)))),
              const SizedBox(width: 8),
              Expanded(child: StatTile(label: l.leafWet, value: l.hours(t.leafWetHours))),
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
        ],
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.alarm, borderRadius: BorderRadius.circular(22)),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28),
            const SizedBox(width: 10),
            Text(l.todayDo.toUpperCase(),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1)),
          ]),
          const SizedBox(height: 12),
          Text(status.actionTitle.display,
              style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, height: 1.15)),
          const SizedBox(height: 10),
          Text(status.actionReason.display, style: const TextStyle(fontSize: 17, height: 1.35)),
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
