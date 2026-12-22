import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../theme.dart';
import '../widgets/journal_tools.dart';
import '../widgets/responsive.dart';
import 'accuracy_screen.dart';
import 'vineyard_edit_screen.dart';

/// Dnevnik radova iz svih vinograda, najnovije prvo. Uz svaki upis piše
/// vinograd i sorta; ispravke su u podacima vinograda.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  int? _vineyard;
  String? _variety;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final h = repo.holding();
    final vineyards = h.vineyards.where((v) => v.places.isNotEmpty).toList();
    final varieties = h.varieties;
    if (_vineyard != null && h.vineyard(_vineyard!) == null) _vineyard = null;
    if (_variety != null && !varieties.any((v) => v.toLowerCase() == _variety!.toLowerCase())) _variety = null;
    bool shown(JournalEntry e) {
      final ps = e.places.isEmpty ? h.places : e.places;
      return ps.any((p) =>
          (_vineyard == null || p.vineyardId == _vineyard) &&
          (_variety == null || p.variety.toLowerCase() == _variety!.toLowerCase()));
    }

    final report = repo.organicReportUri(Localizations.localeOf(context).languageCode);
    final entries = repo.journal().where(shown).toList();

    Widget chip(String label, bool on, VoidCallback onTap) => ChoiceChip(
          label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          selected: on,
          showCheckmark: false,
          onSelected: (_) => setState(onTap),
        );

    return ScreenScroll(
      maxWidth: 760,
      header: [
        Text(l.journalTitle, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        if (report != null) ...[
          _ReportButton(uri: report),
          const SizedBox(height: 16),
        ],
        if (vineyards.length > 1) ...[
          Wrap(spacing: 8, runSpacing: 8, children: [
            chip(l.allVineyards, _vineyard == null, () => _vineyard = null),
            for (final v in vineyards) chip(v.name, _vineyard == v.id, () => _vineyard = v.id),
          ]),
          const SizedBox(height: 8),
        ],
        if (varieties.length > 1) ...[
          Wrap(spacing: 8, runSpacing: 8, children: [
            chip(l.allVarieties, _variety == null, () => _variety = null),
            for (final v in varieties) chip(v, _variety == v, () => _variety = v),
          ]),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        // Tek kad ima šta da se poredi.
        if (repo.journal().any((e) => e.symptoms.isNotEmpty)) ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.fact_check_outlined),
            label: Text(l.accuracyTitle),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccuracyScreen())),
          ),
          const SizedBox(height: 16),
        ],
      ],
      first: [
        if (entries.isEmpty) Text(l.journalEmpty, style: Theme.of(context).textTheme.bodyLarge),
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: EntryTile(entry: e, onTap: () => _open(e, h)),
          ),
      ],
    );
  }

  /// Dodir na upis: ispravka je u podacima vinograda.
  void _open(JournalEntry e, Holding h) {
    final l = AppLocalizations.of(context);
    final id = _vineyard ?? (e.places.isNotEmpty ? e.places.first.vineyardId : null);
    final v = (id != null ? h.vineyard(id) : null) ?? h.vineyards.where((v) => v.main).firstOrNull;
    if (v == null) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            EntryTile(entry: e),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              icon: const Icon(Icons.edit_outlined),
              label: Text(l.fixInVineyard),
              onPressed: () {
                Navigator.of(sheet).pop();
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => VineyardEditScreen(vineyard: v)));
              },
            ),
          ]),
        ),
      ),
    );
  }
}

/// Otvara izveštaj za organsku kontrolu. Na webu u istom prozoru: tako važi
/// prijava i kad je aplikacija na početnom ekranu telefona.
class _ReportButton extends StatelessWidget {
  const _ReportButton({required this.uri});
  final Uri uri;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(68),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        alignment: Alignment.centerLeft,
      ),
      onPressed: () => launchUrl(uri, mode: LaunchMode.externalApplication, webOnlyWindowName: '_self'),
      child: Row(children: [
        const Icon(Icons.print_outlined, size: 28, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(l.organicReport, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text(l.organicReportHint,
                style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }
}
