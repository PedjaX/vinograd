import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/models.dart';
import 'package:vinograd/data/remote_repository.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/main.dart';

/// Viđeni simptomi u zapažanju i poređenje sa predviđenim rizikom.
void main() {
  Future<AppState> start(WidgetTester tester, {bool demo = true}) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(repository: SampleRepository(demo: demo));
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    return state;
  }

  testWidgets('zapažanje čuva šta je viđeno, ponovni dodir poništava', (tester) async {
    final state = await start(tester);
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zapažanje'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('downy_mildew-many')));
    await tester.tap(find.byKey(const ValueKey('powdery_mildew-none')));
    await tester.tap(find.byKey(const ValueKey('grey_mould-few')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grey_mould-few')));
    await tester.pumpAndSettle();
    expect(find.text('Gde ste gledali? Ostavite samo te sorte.'), findsOneWidget);
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final e = state.repository.journal().first;
    expect(e.kind, Kinds.observation);
    expect([for (final s in e.symptoms) '${s.disease}:${s.amount}'], ['downy_mildew:many', 'powdery_mildew:none']);
  });

  testWidgets('drugi radovi ne pitaju za bolesti', (tester) async {
    await start(tester);
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rezidba'));
    await tester.pumpAndSettle();
    expect(find.text('Ima li bolesti?'), findsNothing);
  });

  testWidgets('tačnost se otvara iz dnevnika kad ima pregleda', (tester) async {
    await start(tester);
    await tester.tap(find.text('Dnevnik'));
    await tester.pumpAndSettle();
    expect(find.text('Plamenjača: malo · Pepelnica: nema'), findsOneWidget);
    await tester.tap(find.text('Tačnost predviđanja'));
    await tester.pumpAndSettle();
    expect(find.text('Pogođeno\u00A01 · Propušteno\u00A00 · Lažna\u00A0uzbuna\u00A00'), findsOneWidget);
    expect(find.text('Gornji vinograd: Panonija'), findsOneWidget);
    expect(find.textContaining('Pogođeno: najviši rizik je bio visok'), findsOneWidget);
  });

  testWidgets('bez pregleda nema dugmeta', (tester) async {
    await start(tester, demo: false);
    await tester.tap(find.text('Dnevnik'));
    await tester.pumpAndSettle();
    expect(find.text('Tačnost predviđanja'), findsNothing);
  });

  test('upis i izveštaj prolaze kroz JSON', () {
    final e = JournalEntry(
        kind: Kinds.observation, date: DateTime(2026, 6, 9), symptoms: const [Symptom(Targets.grey, Amounts.few)]);
    final back = entryFromJson(entryToJson(e));
    expect(back.symptoms.single.disease, Targets.grey);
    expect(back.symptoms.single.amount, Amounts.few);

    final r = accuracyFromJson({
      'year': 2026,
      'diseases': [
        {'disease': 'downy_mildew', 'hits': 1, 'missed': 2, 'false_alarms': 0, 'hint': 'strict'}
      ],
      'places': [
        {
          'vineyard': 1,
          'vineyard_name': 'Gornji',
          'variety': 'Panonija',
          'diseases': [],
          'checks': [
            {
              'entry_id': '4',
              'date': '2026-06-09',
              'disease': 'downy_mildew',
              'amount': 'none',
              'verdict': 'too_early',
              'level': 'medium',
              'risk_from': '2026-05-29',
              'risk_to': '2026-05-31',
              'recheck_on': '2026-06-12'
            }
          ]
        }
      ]
    });
    expect(r.diseases.single.hint, 'strict');
    expect(r.places.single.checks.single.recheckOn, DateTime(2026, 6, 12));
  });
}
