import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/main.dart';

void main() {
  AppState newState() => AppState(repository: VineyardRepository(now: DateTime(2026, 6, 11, 8)));

  testWidgets('početni ekran je na srpskom (latinica)', (tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(VineyardApp(state: newState()));
    await tester.pumpAndSettle();
    expect(find.text('DANAS URADI'), findsOneWidget);
    expect(find.text('Plamenjača'), findsOneWidget);
    expect(find.text('Visok'), findsOneWidget);
    expect(find.textContaining('Četvrtak'), findsOneWidget);
  });

  testWidgets('promena jezika na engleski', (tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    state.locale = const Locale('en');
    await tester.pumpAndSettle();
    expect(find.text('DO TODAY'), findsOneWidget);
    expect(find.text('Downy mildew'), findsOneWidget);
  });

  testWidgets('termin za prskanje: na kartici „Danas uradi“ i u upozorenju iz prognoze', (tester) async {
    tester.view.physicalSize = const Size(400, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(VineyardApp(state: newState()));
    await tester.pumpAndSettle();
    expect(find.text('Sutra od 6 do 9 h'), findsNWidgets(2));
  });

  testWidgets('prskanje: voda, više preparata, doza i bakar po hektaru', (tester) async {
    tester.view.physicalSize = const Size(500, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    final before = state.repository.journal().length;

    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prskanje'));
    await tester.pumpAndSettle();
    // Voda kao prošli put (300 L na 0,85 ha).
    expect(find.text('300'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '300'), '200');
    await tester.pumpAndSettle();

    Future<void> add(String name) async {
      await tester.tap(find.text('Dodaj preparat'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(name), 100, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    await add('Bakar-hidroksid');
    await add('Kopriva, macerat');
    // Predlog: bakar 1,5 kg/ha × 0,85 ha; kopriva 5 % od 200 L.
    final copper = state.repository.preparations().firstWhere((p) => p.code == 'bakar');
    expect(copper.suggestAmount(waterL: 200, areaHa: 0.85), closeTo(1.275, 1e-9));
    await tester.enterText(find.widgetWithText(TextField, 'Koliko ste stavili').first, '1');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();

    final e = state.repository.journal().first;
    expect(state.repository.journal().length, before + 1);
    expect(e.waterL, 200);
    expect(e.items.map((i) => i.name), ['Bakar-hidroksid', 'Kopriva, macerat']);
    expect(e.items.first.amount, 1);
    expect(e.items.first.concentrationPct, closeTo(0.5, 1e-9));
    final ha = state.repository.parcel().areaHa;
    expect(e.items.first.copperKgHa, closeTo(0.5 / ha, 1e-9));
    expect(e.copperKgHa, closeTo(0.5 / ha, 1e-9));
    expect(e.items.last.amount, 10);
    expect(find.text('Sačuvano u dnevnik'), findsOneWidget);
  });

  testWidgets('novi domaći preparat u spisku preparata', (tester) async {
    tester.view.physicalSize = const Size(500, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preparati'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Novi preparat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Naziv'), 'Čaj od kamilice');
    await tester.enterText(find.widgetWithText(TextField, 'Recept ili napomena'), '100 g na 10 L');
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final p = state.repository.preparations().firstWhere((p) => p.name == 'Čaj od kamilice');
    expect(p.category, 'domaci');
    expect(p.unit, 'L');
    expect(p.recipe, '100 g na 10 L');
    expect(find.text('Čaj od kamilice'), findsOneWidget);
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

  testWidgets('đubrenje: đubrivo iz spiska, količina ukupno i hraniva po hektaru', (tester) async {
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đubrenje'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kokošiji pelet'));
    await tester.pumpAndSettle();
    final area = state.repository.parcel().areaHa;
    await tester.enterText(find.widgetWithText(TextField, 'Količina'), '300');
    await tester.tap(find.text('kg'));
    await tester.pumpAndSettle();
    expect(find.textContaining('N\u00A0${(300 / area * 0.04).toStringAsFixed(0)}\u00A0kg'), findsOneWidget);

    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final e = state.repository.journal().firstWhere((x) => x.kind == 'djubrenje' && x.items.isNotEmpty);
    final i = e.items.single;
    expect(i.name, 'Kokošiji pelet');
    expect(i.amount, 300);
    expect(i.doseHa, closeTo(300 / area, 1e-9));
    expect(i.nitrogenKgHa, closeTo(300 / area * 0.04, 1e-9));
    expect(i.pPct, 3);
  });

  testWidgets('na širokom ekranu meni je sa strane', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(VineyardApp(state: newState()));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Plamenjača'), findsNWidgets(2)); // danas i naredni dani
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
    expect(p.areaHa, closeTo(0.85, 0.02));
  });
}
