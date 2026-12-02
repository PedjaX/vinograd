import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/coordinates.dart';
import 'package:vinograd/data/models.dart';
import 'package:vinograd/data/remote_repository.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/main.dart';
import 'package:vinograd/screens/vineyard_edit_screen.dart';
import 'package:vinograd/widgets/forms.dart';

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

  test('dužina iz čokota, širina i površina prema parcelama', () {
    const v = Vineyard(
      name: 'V',
      rowSpacingM: 2.5,
      vineSpacingM: 1.25,
      cadastral: [CadastralParcel(areaM2: 6000), CadastralParcel(areaM2: 3200)],
      rows: [
        VineRow(vines: 80), // 100 m
        VineRow(lengthM: 100), // 80 čokota
        VineRow(lengthM: 90, vines: 70),
      ],
    );
    expect(v.rows[0].lengthFor(1.25), 100);
    expect(v.rows[1].vinesFor(1.25), 80);
    expect(v.vines, 230);
    expect(v.widthM, 7.5);
    expect(v.avgRowLengthM, closeTo(96.67, 0.01));
    expect(v.areaHa, closeTo(290 * 2.5 / 10000, 1e-9));
    expect(v.cadastralAreaHa, closeTo(0.92, 1e-9));
  });

  test('uzastopni redovi sa istim podacima su jedna grupa', () {
    const a = VineRow(variety: 'Panonija', vines: 80);
    const b = VineRow(variety: 'Tamjanika', vines: 80);
    final g = groupRows([a, a, a, b, a]);
    expect([for (final x in g) '${x.from}-${x.to}'], ['1-3', '4-4', '5-5']);
  });

  test('vinograd u JSON i nazad', () {
    final j = vineyardToJson(const Vineyard(
      id: 1,
      name: 'V',
      rowSpacingM: 2.5,
      cadastral: [CadastralParcel(number: '12/3', areaM2: 500, lat: 45, lon: 19)],
      rows: [VineRow(variety: 'Panonija', lengthM: 10, orientation: 'ns', elevStartM: 100)],
    ));
    final h = holdingFromJson({
      'name': 'P',
      'parcels': [
        {...j, 'id': 1, 'main': true},
      ],
    });
    final v = h.vineyards.single;
    expect(v.cadastral.single.number, '12/3');
    expect(v.cadastral.single.lat, 45);
    expect(v.rows.single.orientation, 'ns');
    expect(v.rows.single.elevStartM, 100);
    expect(v.rows.single.vines, isNull);
  });

  AppState newState() => AppState(repository: VineyardRepository(now: DateTime(2026, 6, 11, 8)));

  Future<void> openVineyard(WidgetTester tester, AppState state) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vinograd'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vinograd kod kuće'));
    await tester.pumpAndSettle();
  }

  testWidgets('dodavanje redova: broj čokota daje dužinu', (tester) async {
    final state = newState();
    await openVineyard(tester, state);
    expect(find.text('Redovi 1–20 · Sremska zelenika'), findsOneWidget);
    await tester.tap(find.text('Dodaj redove'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Koliko redova'), '3');
    await tester.enterText(find.widgetWithText(TextField, 'Sorta u ovim redovima'), 'Tamjanika');
    await tester.enterText(find.widgetWithText(TextField, 'Broj čokota u redu'), '60');
    await tester.enterText(find.widgetWithText(TextField, 'Dužina jednog reda'), '');
    await tester.pumpAndSettle();
    expect(find.text('Dužina reda: 75,0 m'), findsOneWidget);
    await tester.tap(find.text('istok–zapad'));
    await tester.tap(find.text('Dodaj').last);
    await tester.pumpAndSettle();
    expect(find.text('Redovi 35–37 · Tamjanika'), findsOneWidget);
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();

    final v = state.repository.holding().vineyards.single;
    expect(v.rows, hasLength(37));
    expect(v.rows.last.lengthFor(v.vineSpacingM), 75);
    expect(v.rows.last.orientation, 'ew');
    expect(v.allVarieties, contains('Tamjanika'));
    expect(find.text('Vinograd je sačuvan'), findsOneWidget);
  });

  testWidgets('izmena jednog reda iz grupe deli grupu', (tester) async {
    final state = newState();
    await openVineyard(tester, state);
    await tester.tap(find.text('Redovi 1–20 · Sremska zelenika'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Od reda'), '5');
    await tester.enterText(find.widgetWithText(TextField, 'Do reda'), '5');
    await tester.enterText(find.widgetWithText(TextField, 'Broj čokota u redu'), '70');
    await tester.tap(find.text('Primeni'));
    await tester.pumpAndSettle();
    expect(find.text('Redovi 1–4 · Sremska zelenika'), findsOneWidget);
    expect(find.text('Red 5 · Sremska zelenika'), findsOneWidget);
    expect(find.text('Redovi 6–20 · Sremska zelenika'), findsOneWidget);
  });

  testWidgets('katastarska parcela: pogrešne koordinate se ne prihvataju', (tester) async {
    final state = newState();
    await openVineyard(tester, state);
    await tester.tap(find.text('Dodaj katastarsku parcelu'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Broj katastarske parcele'), '99/1');
    await tester.enterText(find.widgetWithText(TextField, 'Koordinate sa Google mapa'), 'negde u Sremu');
    await tester.tap(find.text('Primeni'));
    await tester.pumpAndSettle();
    expect(find.text('Proverite polja označena crveno.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Koordinate sa Google mapa'), '45.2, 19.9');
    await tester.enterText(find.widgetWithText(TextField, 'Površina parcele'), '1500');
    await tester.tap(find.text('Primeni'));
    await tester.pumpAndSettle();
    expect(find.text('99/1'), findsOneWidget);
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final v = state.repository.holding().vineyards.single;
    expect(v.cadastral, hasLength(3));
    expect(v.cadastral.last.lat, 45.2);
    expect(v.cadastralAreaHa, closeTo(1.07, 1e-9));
  });

  testWidgets('novi vinograd se dodaje u posed', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vinograd'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dodaj vinograd'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    expect(find.text('Upišite naziv.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Naziv vinograda'), 'Donji');
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    expect(state.repository.holding().vineyards.map((v) => v.name), ['Vinograd kod kuće', 'Donji']);
    expect(find.text('Donji'), findsOneWidget);
  });

  testWidgets('fenofaza se označava sa datumom i briše', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vinograd'));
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
