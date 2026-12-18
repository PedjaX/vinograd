import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/models.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/main.dart';
import 'package:vinograd/screens/vineyard_edit_screen.dart';

/// Radovi i fenofaze po vinogradu i sorti: izbor u formularu, ispravka i
/// brisanje u podacima vinograda.
void main() {
  const sz = Place(1, 'Sremska zelenika'), pa = Place(1, 'Panonija'), dp = Place(2, 'Panonija');

  Future<AppState> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(repository: SampleRepository(demo: true));
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    return state;
  }

  Future<void> openSettings(WidgetTester tester, AppState state, int id) async {
    final v = state.repository.holding().vineyard(id)!;
    Navigator.of(tester.element(find.byType(Scaffold).first))
        .push(MaterialPageRoute(builder: (_) => VineyardEditScreen(vineyard: v)));
    await tester.pumpAndSettle();
  }

  testWidgets('upis rada bira sorte u vinogradima, površina se računa', (tester) async {
    final state = await start(tester);
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rezidba'));
    await tester.pumpAndSettle();
    expect(find.text('Gde je rađeno?'), findsOneWidget);
    expect(find.textContaining('Donji vinograd ('), findsOneWidget);
    await tester.tap(find.textContaining('Sremska zelenika ('));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final e = state.repository.journal().firstWhere((e) => e.kind == Kinds.pruning);
    expect(e.places, [pa, dp]);
  });

  testWidgets('novo đubrivo sa sastavom i 500 kg samo na jednom vinogradu', (tester) async {
    final state = await start(tester);
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đubrenje'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Novo đubrivo'));
    await tester.pumpAndSettle();
    expect(find.text('Organska materija'), findsOneWidget);
    expect(find.text('Karenca'), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'Naziv'), 'Kompostirani stajnjak');
    await tester.enterText(find.widgetWithText(TextField, 'Azot (N)'), '0,7');
    await tester.enterText(find.widgetWithText(TextField, 'Fosfor (P₂O₅)'), '0,4');
    await tester.enterText(find.widgetWithText(TextField, 'Kalijum (K₂O)'), '0,9');
    await tester.enterText(find.widgetWithText(TextField, 'Organska materija'), '25');
    await tester.enterText(find.widgetWithText(TextField, 'Uobičajena količina po hektaru'), '20');
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final p = state.repository.preparations().firstWhere((p) => p.name == 'Kompostirani stajnjak');
    expect(p.category, PrepCategories.fertilizer);
    expect(p.doseHa, 20000);
    expect(p.kPct, 0.9);

    // Nazad u đubrenju, novo đubrivo je izabrano. Samo Donji vinograd, 500 kg.
    expect(find.text('Koliko ste stavili ukupno?'), findsOneWidget);
    await tester.tap(find.textContaining('Gornji vinograd ('));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Količina'), '500');
    await tester.pumpAndSettle();
    if (find.text('kg').evaluate().isNotEmpty) await tester.tap(find.text('kg'));
    await tester.pumpAndSettle();
    expect(find.text('To je 1,23\u00A0t po hektaru, na 0,41 ha.'), findsOneWidget);
    expect(find.text('N\u00A08,6\u00A0kg · P₂O₅\u00A04,9\u00A0kg · K₂O\u00A011\u00A0kg'), findsOneWidget);
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();

    final e = state.repository.journal().firstWhere(
        (e) => e.kind == Kinds.fertilizing && e.items.isNotEmpty && e.items.first.name == 'Kompostirani stajnjak');
    expect(e.places, [dp]);
    expect(e.items.single.amount, 500);
    expect(e.items.single.omPct, 25);
    expect(e.areaHa, closeTo(0.408, 1e-9));
  });

  testWidgets('izbor celog vinograda i/ili pojedinih sorti', (tester) async {
    final state = await start(tester);
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rezidba'));
    await tester.pumpAndSettle();
    // Isključi ceo Gornji, pa uključi samo Panoniju u njemu.
    await tester.tap(find.textContaining('Gornji vinograd ('));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Panonija (').first);
    await tester.pumpAndSettle();
    // Isključi ceo Donji, pa ga ponovo uključi celog.
    await tester.tap(find.textContaining('Donji vinograd ('));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Donji vinograd ('));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final e = state.repository.journal().firstWhere((e) => e.kind == Kinds.pruning);
    expect(e.places, [pa, dp]);
  });

  testWidgets('prskanje samo u jednoj sorti; ispravka u podacima vinograda', (tester) async {
    final state = await start(tester);
    final repo = state.repository;
    final h = repo.holding();
    expect(h.areaOf([dp]), closeTo(16 * 85 * 3 / 10000, 1e-9));

    await openSettings(tester, state, 2);
    await tester.scrollUntilVisible(find.text('Radovi u ovom vinogradu'), 300,
        scrollable: find.byType(Scrollable).first);
    // Donji vinograd: prskanje pre 9 dana i rezidba.
    expect(find.byTooltip('Izmeni'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Izmeni').first);
    await tester.pumpAndSettle();
    expect(find.text('Gde ste prskali?'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'ispravljeno');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final spray = repo.journal().firstWhere((e) => e.kind == Kinds.protection);
    expect(spray.note, 'ispravljeno');
    expect(spray.places, [sz, pa, dp]);
    expect(repo.journal().where((e) => e.kind == Kinds.protection), hasLength(2));

    // Brisanje samo iz Donjeg vinograda: ostaje u Gornjem, manje vode.
    final water = spray.waterL!;
    await tester.tap(find.byTooltip('Obriši').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Samo iz vinograda „Donji vinograd“'));
    await tester.pumpAndSettle();
    final left = repo.journal().firstWhere((e) => e.id == spray.id);
    expect(left.places, [sz, pa]);
    expect(left.waterL, lessThan(water));
    expect(find.byTooltip('Izmeni'), findsOneWidget);

    // Rezidba je samo još ovde: briše se cela.
    await tester.tap(find.byTooltip('Obriši').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Svuda'));
    await tester.pumpAndSettle();
    expect(repo.journal().where((e) => e.kind == Kinds.pruning), isEmpty);
  });

  testWidgets('fenofaza iz Upiši samo za jednu sortu; u vinogradu samo izmena', (tester) async {
    final state = await start(tester);
    final repo = state.repository;
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fenofaza'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Šarak'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Sremska zelenika ('));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Donji vinograd ('));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final marks = repo.journal().where((e) => e.phase == Phases.veraison).toList();
    expect(marks, hasLength(2));
    expect(marks.expand((e) => e.places).toSet(), {sz, pa});
    // Sremska zelenika i dalje ima svoj (raniji) datum.
    expect(marks.firstWhere((e) => e.places.contains(sz)).date.day, 25);

    // U podacima vinograda prazna polja nisu za upis.
    await openSettings(tester, state, 1);
    await tester.scrollUntilVisible(find.text('Fenofaze po sortama, 2026'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('+ datum').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ datum').first);
    await tester.pumpAndSettle();
    expect(find.text('Danas'), findsNothing);
  });

  test('nova oznaka faze skida samo tu sortu sa ranije oznake', () {
    final j = [
      JournalEntry(
          id: '1', kind: Kinds.observation, date: DateTime(2026, 5, 1), phase: 'cvetanje', places: const [sz, pa])
    ];
    final out = trimPhaseMarks(j, 'cvetanje', 2026, const [pa], const [sz, pa, dp]);
    expect(out.single.places, [sz]);
    final old = [JournalEntry(id: '2', kind: Kinds.observation, date: DateTime(2026, 5, 1), phase: 'cvetanje')];
    expect(trimPhaseMarks(old, 'cvetanje', 2026, const [pa], const [sz, pa, dp]).single.places, [sz, dp]);
    expect(trimPhaseMarks(old, 'cvetanje', 2026, const [], const [sz, pa]), isEmpty);
  });
}
