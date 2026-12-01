import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/main.dart';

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

  test('površina iz redova i razmaka', () {
    final p = VineyardRepository().parcel();
    expect(p.areaHa, closeTo(0.85, 0.001));
  });
}
