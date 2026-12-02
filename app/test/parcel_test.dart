import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/coordinates.dart';
import 'package:vinograd/data/models.dart';
import 'package:vinograd/data/remote_repository.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/main.dart';
import 'package:vinograd/screens/parcel_edit_screen.dart';

void main() {
  group('koordinate sa Google mapa', () {
    test('decimalni brojevi', () {
      expect(parseLatLon('45.17950, 19.93060'), (45.17950, 19.93060));
      expect(parseLatLon(' 45.1795,19.9306 '), (45.1795, 19.9306));
    });
    test('stepeni, minuti, sekunde', () {
      final p = parseLatLon('45°10\'46.2"N 19°55\'50.2"E')!;
      expect(p.$1, closeTo(45.17950, 1e-4));
      expect(p.$2, closeTo(19.93061, 1e-4));
    });
    test('link', () {
      expect(parseLatLon('https://www.google.com/maps/@45.1795,19.9306,17z'), (45.1795, 19.9306));
      expect(parseLatLon('https://maps.google.com/?q=45.1795,19.9306'), (45.1795, 19.9306));
    });
    test('pogrešno', () {
      expect(parseLatLon('Sremski Karlovci'), isNull);
      expect(parseLatLon('95.0, 19.0'), isNull);
      expect(parseLatLon(''), isNull);
    });
  });

  test('broj iz polja prihvata zarez', () {
    expect(parseNumber('2,5'), 2.5);
    expect(parseNumber('100'), 100);
    expect(parseNumber(''), 0);
    expect(parseNumber('abc'), isNull);
    expect(parseNumber('-1'), isNull);
  });

  test('površina i broj čokota', () {
    const p = Parcel(
        name: 'P',
        rows: 34,
        rowLengthM: 100,
        rowSpacingM: 2.5,
        vineSpacingM: 0.8,
        varieties: [],
        stationOnline: true,
        lastDataMinutes: 0,
        copperUsedKgHa: 0,
        copperLimitKgHa: 4);
    expect(p.areaHa, closeTo(0.85, 1e-9));
    expect(p.vines, 34 * 125);
  });

  test('parcela u JSON i nazad', () {
    final j = parcelToJson(const Parcel(
        name: 'P',
        rows: 3,
        rowLengthM: 10,
        rowSpacingM: 2,
        varieties: ['Panonija'],
        cadastralNumber: '12/3',
        lat: 45,
        lon: 19,
        stationOnline: true,
        lastDataMinutes: 0,
        copperUsedKgHa: 0,
        copperLimitKgHa: 4));
    final p = parcelFromJson({...j, 'last_data_minutes': 5, 'copper_used_kg_ha': 0, 'copper_limit_kg_ha': 4});
    expect(p.cadastralNumber, '12/3');
    expect(p.lat, 45);
    expect(p.varieties, ['Panonija']);
  });

  AppState newState() => AppState(repository: VineyardRepository(now: DateTime(2026, 6, 11, 8)));

  testWidgets('izmena parcele: redovi, sorta i koordinate', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parcela'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Izmeni parcelu'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Broj redova'), '40');
    await tester.enterText(find.widgetWithText(TextField, 'Nova sorta'), 'Tamjanika');
    await tester.tap(find.text('Dodaj'));
    await tester.enterText(find.widgetWithText(TextField, 'Koordinate sa Google mapa'), '45.2, 19.9');
    await tester.pumpAndSettle();
    expect(find.textContaining('Površina 1,00 ha'), findsOneWidget);
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();

    final p = state.repository.parcel();
    expect(p.rows, 40);
    expect(p.varieties, contains('Tamjanika'));
    expect(p.lat, 45.2);
    expect(find.text('Parcela je sačuvana'), findsOneWidget);
  });

  testWidgets('pogrešne koordinate se ne čuvaju', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parcela'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Izmeni parcelu'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Koordinate sa Google mapa'), 'negde u Sremu');
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    expect(find.text('Proverite polja označena crveno.'), findsOneWidget);
    expect(state.repository.parcel().lat, 45.1795);
  });

  testWidgets('fenofaza se označava sa datumom i briše', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parcela'));
    await tester.pumpAndSettle();

    expect(find.text('Lastari 10 cm'), findsOneWidget);
    await tester.tap(find.text('Lastari 10 cm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Juče'));
    await tester.pumpAndSettle();
    final marked = state.repository.journal().where((e) => e.phase == Phases.shoots).toList();
    expect(marked.single.date, DateTime(2026, 6, 10));

    await tester.tap(find.text('Lastari 10 cm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obriši oznaku'));
    await tester.pumpAndSettle();
    expect(state.repository.journal().where((e) => e.phase == Phases.shoots), isEmpty);
  });
}
