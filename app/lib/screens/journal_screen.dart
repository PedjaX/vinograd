import 'package:flutter/material.dart';

import '../app_state.dart';
import '../l10n/gen/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Dnevnik radova, najnovije prvo.
class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final entries = AppScope.of(context).repository.journal();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Text(l.journalTitle, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          if (entries.isEmpty) Text(l.journalEmpty, style: Theme.of(context).textTheme.bodyLarge),
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                child: Row(children: [
                  Icon(kindIcon(e.kind), size: 30, color: AppColors.primary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(entryTitle(l, e), style: Theme.of(context).textTheme.titleMedium),
                      if (e.note != null)
                        Text(e.note!, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
                    ]),
                  ),
                  Text(l.dayMonth(e.date),
                      style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
