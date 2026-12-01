import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/main.dart';
import 'package:vinograd/screens/entry_form_screen.dart';

void main() {
  AppState newState() => AppState(repository: VineyardRepository(now: DateTime(2026, 6, 11, 8)));

  testWidgets('početni ekran je na srpskom (latinica)', (tester) async {
    await tester.pumpWidget(VineyardApp(state: newState()));
    await tester.pumpAndSettle();
    expect(find.text('DANAS URADI'), findsOneWidget);
    expect(find.text('Plamenjača'), findsOneWidget);
    expect(find.text('Visok'), findsOneWidget);
    expect(find.textContaining('Četvrtak'), findsOneWidget);
  });

  testWidgets('promena jezika na engleski', (tester) async {
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    state.locale = const Locale('en');
    await tester.pumpAndSettle();
    expect(find.text('DO TODAY'), findsOneWidget);
    expect(find.text('Downy mildew'), findsOneWidget);
  });

  testWidgets('upis zaštite u tri dodira završava u dnevniku', (tester) async {
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    final before = state.repository.journal().length;

    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zaštita'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();

    expect(state.repository.journal().length, before + 1);
    expect(state.repository.journal().first.product, 'bakar');
    expect(find.text('Sačuvano u dnevnik'), findsOneWidget);
  });

  testWidgets('datum rada se bira u kalendaru, unazad', (tester) async {
    final state = newState()..locale = const Locale('en');
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pruning'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    final picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    expect(picker.lastDate, DateTime(2026, 6, 11));
    expect(picker.firstDate, DateTime(2025, 6, 11));

    await tester.tap(find.text('5'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('June 5, 2026'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final saved = state.repository.journal().firstWhere((e) => e.kind == 'rezidba');
    expect(saved.date, DateTime(2026, 6, 5));
  });

  testWidgets('đubrenje: vrsta, količina i azot', (tester) async {
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đubrenje'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kokošije, pelet'));
    await tester.pumpAndSettle();
    final form = find.descendant(of: find.byType(EntryFormScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Uneto azota: 60 kg N/ha'), 200, scrollable: form);
    expect(find.text('Uneto azota: 60 kg N/ha'), findsOneWidget);
    await tester.tap(find.byTooltip('Više').first, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Uneto azota: 80 kg N/ha'), findsOneWidget);

    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final e = state.repository.journal().firstWhere((x) => x.kind == 'djubrenje' && x.product == 'kokosije_pelet');
    expect(e.doseKgHa, 2000);
    expect(e.nitrogenKgHa, closeTo(80, 0.001));
  });

  testWidgets('na širokom ekranu meni je sa strane', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(VineyardApp(state: newState()));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Plamenjača'), findsOneWidget);
  });

  testWidgets('ekran Vreme: kiša po periodima, od prskanja i fenofaze', (tester) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(repository: VineyardRepository());
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vreme').first);
    await tester.pumpAndSettle();
    expect(find.text('Vreme u vinogradu'), findsOneWidget);
    expect(find.text('7 dana'), findsOneWidget);
    expect(find.text('Kiša od poslednjeg prskanja'), findsOneWidget);
    expect(find.text('Zaštita slabi'), findsOneWidget);
    expect(find.text('Šarak'), findsOneWidget);
    expect(find.text('SADA'), findsOneWidget);

    await tester.tap(find.text('Cvetanje'));
    await tester.pumpAndSettle();
    expect(find.text('Vreme u ovoj fazi'), findsOneWidget);
    expect(find.textContaining('rehuljav'), findsOneWidget);
  });

  test('vreme: kiša od prskanja, toplotna suma i fenofaze', () {
    final repo = VineyardRepository();
    final w = repo.weather();
    final spray = repo.lastOf('zastita')!;
    expect(w.rainSince(spray.date), closeTo(23.6, 0.01));
    expect(w.gddTotal, greaterThan(800));
    final phases = w.phases(repo.journal());
    expect(phases.map((p) => p.phase), ['pupanje', 'cvetanje', 'zametanje', 'sarak']);
    expect(phases.last.ongoing, isTrue);
    // Faze se nastavljaju jedna na drugu, bez rupa.
    for (var i = 1; i < phases.length; i++) {
      expect(phases[i].stats.from.difference(phases[i - 1].stats.to).inDays, 1);
    }
  });

  test('površina iz redova i razmaka', () {
    final p = VineyardRepository().parcel();
    expect(p.areaHa, closeTo(0.85, 0.001));
  });
}
