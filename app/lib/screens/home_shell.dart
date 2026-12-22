import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/repository.dart';
import '../l10n/gen/app_localizations.dart';
import '../theme.dart';
import '../widgets/responsive.dart';
import 'journal_screen.dart';
import 'log_screen.dart';
import 'parcel_screen.dart';
import 'today_screen.dart';
import 'weather_screen.dart';

/// Glavni okvir sa četiri kartice na dnu.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // Povratak u aplikaciju (npr. dodirom na obaveštenje): odmah prikaži sveže podatke.
  late final AppLifecycleListener _lifecycle;
  DateTime _shown = DateTime.now();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () {
      // Dozvola je možda promenjena u podešavanjima telefona.
      AppScope.of(context).push.load(Localizations.localeOf(context).toLanguageTag());
      final now = DateTime.now();
      if (now.difference(_shown) < const Duration(minutes: 1)) return;
      _shown = now;
      AppScope.of(context).repository.reload(quiet: true);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final repo = app.repository;
    if (repo.status != RepoStatus.ready) return _LoadingScreen(repo: repo);
    final saveError = repo.takeSaveError();
    if (saveError != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.notSaved(saveError))));
        }
      });
    }
    final index = app.tab;
    const pages = [TodayScreen(), WeatherScreen(), LogScreen(), JournalScreen(), ParcelScreen()];
    final items = [
      (const Icon(Icons.home_outlined), const Icon(Icons.home_rounded), l.navToday),
      (const Icon(Icons.cloud_outlined), const Icon(Icons.cloud_rounded), l.navWeather),
      (const _AddIcon(), const _AddIcon(), l.navLog),
      (const Icon(Icons.menu_book_outlined), const Icon(Icons.menu_book_rounded), l.navJournal),
      (const Icon(Icons.place_outlined), const Icon(Icons.place_rounded), l.navParcel),
    ];
    void select(int i) => app.tab = i;
    final body = IndexedStack(index: index, children: pages);

    return LayoutBuilder(builder: (context, box) {
      // Telefon: meni na dnu.
      if (box.maxWidth < Breakpoints.rail) {
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: select,
            destinations: [
              for (final (icon, selected, label) in items)
                NavigationDestination(icon: icon, selectedIcon: selected, label: label),
            ],
          ),
        );
      }
      // Tablet i računar: meni sa strane.
      final extended = box.maxWidth >= Breakpoints.extendedRail;
      return Scaffold(
        body: Row(children: [
          SafeArea(
            right: false,
            child: NavigationRail(
              backgroundColor: AppColors.surface,
              extended: extended,
              minWidth: 96,
              minExtendedWidth: 220,
              groupAlignment: -0.85,
              indicatorColor: AppColors.primarySoft,
              labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
              selectedIndex: index,
              onDestinationSelected: select,
              selectedIconTheme: const IconThemeData(color: AppColors.primary, size: 28),
              unselectedIconTheme: const IconThemeData(color: AppColors.muted, size: 28),
              selectedLabelTextStyle: const TextStyle(
                  fontFamily: kFont, fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
              unselectedLabelTextStyle:
                  const TextStyle(fontFamily: kFont, fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.muted),
              destinations: [
                for (final (icon, selected, label) in items)
                  NavigationRailDestination(
                    icon: icon,
                    selectedIcon: selected,
                    label: Text(label),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                  ),
              ],
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1, color: AppColors.divider),
          Expanded(child: body),
        ]),
      );
    });
  }
}

/// Zeleno dugme „+" za upis, uvek istaknuto.
class _AddIcon extends StatelessWidget {
  const _AddIcon();

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 32,
        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
      );
}

/// Dok se podaci učitavaju, ili ako server nije dostupan.
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen({required this.repo});
  final VineyardRepository repo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final failed = repo.status == RepoStatus.error;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (failed)
                const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.muted)
              else
                const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(failed ? l.loadError : l.loading,
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
              if (failed) ...[
                const SizedBox(height: 8),
                Text(repo.error ?? '', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 20),
                FilledButton.icon(
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l.retry),
                  onPressed: repo.reload,
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
