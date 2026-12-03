import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';
import 'entry_form_screen.dart';
import 'phase_form_screen.dart';
import 'preparations_screen.dart';

/// Upis rada: velike pločice za najčešće radove.
class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final last = repo.lastOf(Kinds.protection);

    void open(String kind) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => EntryFormScreen(kind: kind)));

    return ScreenScroll(
      header: [
        Text(l.fullDate(repo.now),
            style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(l.whatWasDone, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
      ],
      first: [
        TileGrid(
          spacing: 12,
          minHeight: 110,
          children: [
            for (final k in Kinds.main) _KindTile(kind: k, highlighted: k == Kinds.protection, onTap: () => open(k)),
          ],
        ),
      ],
      second: [
        OutlinedButton.icon(
          icon: const Icon(Icons.flag_outlined),
          label: Text(l.phaseEntry),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PhaseFormScreen())),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          icon: const Icon(Icons.more_horiz_rounded),
          label: Text(l.otherWork),
          onPressed: () => _showOther(context, open),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          icon: const Icon(Icons.science_outlined),
          label: Text(l.preparationsTitle),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PreparationsScreen())),
        ),
        if (last != null) ...[
          const SizedBox(height: 20),
          SectionLabel(l.repeatLast),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(72),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.centerLeft,
            ),
            onPressed: () {
              repo.add(last.copyWith(date: repo.now));
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.saved)));
            },
            child: Row(children: [
              const Icon(Icons.replay_rounded, size: 28, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(entryTitle(l, last), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  Text(l.lastTime(l.dayMonth(last.date)),
                      style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
          ),
        ],
      ],
    );
  }

  void _showOther(BuildContext context, void Function(String) open) {
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final k in Kinds.rest)
            ListTile(
              minTileHeight: 64,
              leading: Icon(kindIcon(k), size: 28, color: AppColors.primary),
              title: Text(l.kind(k), style: Theme.of(context).textTheme.titleMedium),
              onTap: () {
                Navigator.of(sheet).pop();
                open(k);
              },
            ),
        ]),
      ),
    );
  }
}

class _KindTile extends StatelessWidget {
  const _KindTile({required this.kind, required this.highlighted, required this.onTap});

  final String kind;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fg = highlighted ? Colors.white : AppColors.ink;
    return Material(
      color: highlighted ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(kindIcon(kind), size: 40, color: highlighted ? Colors.white : AppColors.primary),
                const SizedBox(height: 10),
                Text(l.kind(kind), style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: fg, height: 1.1)),
              ]),
        ),
      ),
    );
  }
}
