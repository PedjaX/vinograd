import 'package:flutter/material.dart';

import '../app_state.dart';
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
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
