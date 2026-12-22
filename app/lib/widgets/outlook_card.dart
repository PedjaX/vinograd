import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import 'common.dart';

/// Rizik za naredne dane iz vremenske prognoze: upozorenje sa organskom merom
/// i pregled po danima. Današnji rizik je odvojen, iznad.
class OutlookPanel extends StatelessWidget {
  const OutlookPanel(this.outlook, {super.key});

  /// null: prognoza nije dostupna.
  final Outlook? outlook;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final o = outlook;
    Widget text(String s) => Text(s, style: Theme.of(context).textTheme.bodyMedium);
    if (o == null) return Panel(child: text(l.outlookUnavailable));
    if (o.note != null) return Panel(child: text(o.note!.display));
    final raised = o.days.any((d) => d.risks.any((r) => r.level != RiskLevel.low));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (o.warning != null) ...[_Warning(o.warning!, today: o.days.firstOrNull?.date), const SizedBox(height: 8)],
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (o.warning == null) ...[text(raised ? l.outlookSame : l.outlookCalm), const SizedBox(height: 12)],
          _Grid(o.days),
        ]),
      ),
    ]);
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.warning, {this.today});
  final OutlookWarning warning;

  /// Prvi dan prognoze, za „danas“ i „sutra“.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final w = warning;
    final (_, bg, fg) = w.protected ? riskLook(RiskLevel.low) : riskLook(w.level);
    String day(DateTime d) => '${l.weekday(d)}, ${l.dayMonth(d)}';
    const body = TextStyle(fontSize: 16, color: AppColors.ink, height: 1.3);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(w.protected ? Icons.shield_outlined : Icons.event_rounded, color: fg, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Text(l.outlookWarning, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: fg)),
          ),
        ]),
        const SizedBox(height: 8),
        Text('${l.disease(w.disease)}: ${day(w.date)}',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: fg)),
        const SizedBox(height: 4),
        for (final m in w.why) Text(m.display, style: body),
        const SizedBox(height: 10),
        Text(w.actionTitle.display, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.25)),
        const SizedBox(height: 4),
        Text(w.actionReason.display, style: body),
        if (w.window != null || w.windowNote != null) ...[
          const SizedBox(height: 12),
          SprayWindowBox(window: w.window, note: w.windowNote, today: today),
        ],
        if (!w.protected) ...[
          const SizedBox(height: 8),
          Text(l.outlookActBy(day(w.actBy)), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: fg)),
        ],
      ]),
    );
  }
}

/// Najbolji termin za prskanje, ili zašto ga nema.
class SprayWindowBox extends StatelessWidget {
  const SprayWindowBox({super.key, this.window, this.note, this.today});
  final SprayWindow? window;
  final Message? note;

  /// Današnji dan, za „danas“ i „sutra“.
  final DateTime? today;

  String _windowDay(AppLocalizations l, DateTime d) {
    final t = today;
    if (t != null && DateUtils.isSameDay(d, t)) return l.sprayWindowToday;
    if (t != null && DateUtils.isSameDay(d, DateUtils.addDaysToDate(t, 1))) return l.sprayWindowTomorrow;
    final s = '${l.weekday(d)}, ${l.dayMonth(d)}';
    return s[0].toUpperCase() + s.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final w = window;
    final text = (w?.conditions ?? note)?.display;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.schedule_rounded, size: 20, color: AppColors.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(l.sprayWindowTitle,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.muted)),
          ),
        ]),
        if (w != null) ...[
          const SizedBox(height: 4),
          Text(l.sprayWindowTime(_windowDay(l, w.from), w.from.hour, w.to.hour),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
        ],
        if (text != null) ...[
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 16, color: AppColors.ink, height: 1.3)),
        ],
      ]),
    );
  }
}

/// Bolesti po redovima, dani po kolonama; oblik i boja kao kod današnjeg rizika.
class _Grid extends StatelessWidget {
  const _Grid(this.days);
  final List<OutlookDay> days;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (days.isEmpty) return const SizedBox.shrink();
    const head = TextStyle(fontSize: 14, color: AppColors.muted, fontWeight: FontWeight.w700);
    return Table(
      columnWidths: const {0: FlexColumnWidth(2.6)},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(children: [
          const SizedBox.shrink(),
          for (final d in days) Text(l.weekdayShort(d.date), textAlign: TextAlign.center, maxLines: 1, style: head),
        ]),
        for (final (i, r) in days.first.risks.indexed)
          TableRow(children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(l.disease(r.disease), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            for (final d in days) _Mark(d.risks[i].level, '${l.weekday(d.date)}: ${l.risk(d.risks[i].level)}'),
          ]),
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark(this.level, this.label);
  final RiskLevel level;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = riskLook(level);
    return Center(
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: level == RiskLevel.low ? 10 : 18, color: fg, semanticLabel: label),
      ),
    );
  }
}
