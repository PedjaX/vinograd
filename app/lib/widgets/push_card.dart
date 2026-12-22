import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/push.dart';
import '../l10n/gen/app_localizations.dart';
import '../theme.dart';
import 'common.dart';

/// Ponuda na vrhu ekrana Danas, dok obaveštenja nisu uključena na ovom uređaju.
class PushOffer extends StatelessWidget {
  const PushOffer({super.key});

  @override
  Widget build(BuildContext context) {
    final push = AppScope.of(context).push;
    return ListenableBuilder(
      listenable: push,
      builder: (context, _) => push.offer
          ? Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Panel(padding: const EdgeInsets.all(16), child: _Enable(push, onHide: push.hide)),
            )
          : const SizedBox.shrink(),
    );
  }
}

/// Mali red na dnu ekrana Danas: stanje obaveštenja, dodir otvara podešavanje.
class PushLine extends StatelessWidget {
  const PushLine({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final push = AppScope.of(context).push;
    return ListenableBuilder(
      listenable: push,
      builder: (context, _) {
        if (push.state == PushState.unsupported || push.offer) return const SizedBox.shrink();
        final on = push.state == PushState.on;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _open(context, push),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Row(children: [
              Icon(on ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
                  size: 22, color: on ? AppColors.lowFg : AppColors.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(on ? l.pushOn : l.pushOff,
                    style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w700)),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
        );
      },
    );
  }

  void _open(BuildContext context, PushController push) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: ListenableBuilder(
            listenable: push,
            builder: (context, _) => push.state == PushState.on ? _Settings(push) : _Enable(push),
          ),
        ),
      ),
    );
  }
}

/// Greška mora da se vidi i iznad otvorenog lista, zato dijalog.
void _showError(BuildContext context, String error) {
  final l = AppLocalizations.of(context);
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.pushFailed),
      content: Text(error),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.pushOk))],
    ),
  );
}

class _Enable extends StatelessWidget {
  const _Enable(this.push, {this.onHide});
  final PushController push;
  final VoidCallback? onHide;

  Future<void> _enable(BuildContext context) async {
    final lang = Localizations.localeOf(context).toLanguageTag();
    // Kartica nestaje čim se obaveštenja uključe; grešku tada prikazuje ceo ekran.
    final screen = Navigator.of(context).context;
    var error = await push.enable(lang);
    // Probno obaveštenje odmah pokaže da sve radi.
    if (error == null && push.state == PushState.on) error = await push.test();
    if (error != null && screen.mounted) _showError(screen, error);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Icon(Icons.notifications_outlined, color: AppColors.primary, size: 26),
        const SizedBox(width: 10),
        Expanded(child: Text(l.pushTitle, style: Theme.of(context).textTheme.titleMedium)),
      ]),
      const SizedBox(height: 8),
      Text(
        switch (push.state) {
          PushState.install => l.pushInstall,
          PushState.denied => l.pushDenied,
          _ => l.pushOfferBody,
        },
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 12),
      if (push.state == PushState.off)
        FilledButton(onPressed: push.busy ? null : () => _enable(context), child: Text(l.pushEnable)),
      if (onHide != null) TextButton(onPressed: onHide, child: Text(l.pushHide)),
    ]);
  }
}

class _Settings extends StatelessWidget {
  const _Settings(this.push);
  final PushController push;

  Future<void> _run(BuildContext context, Future<String?> Function() f) async {
    final error = await f();
    if (error != null && context.mounted) _showError(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.pushTitle, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Text(l.pushOnBody, style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 12),
      Text(l.pushHelp, style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 16),
      OutlinedButton(onPressed: push.busy ? null : () => _run(context, push.test), child: Text(l.pushTest)),
      const SizedBox(height: 10),
      OutlinedButton(
        onPressed: push.busy
            ? null
            : () => _run(context, () async {
                  final error = await push.disable();
                  // Ne nudi ponovo na vrhu ekrana ono što je upravo isključeno.
                  if (error == null) push.hide();
                  return error;
                }),
        child: Text(l.pushDisable),
      ),
    ]);
  }
}
