import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/coordinates.dart';
import 'package:vinograd/data/models.dart';
import 'package:vinograd/data/remote_repository.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/main.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:vinograd/widgets/vineyard_plan.dart';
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

  test('vinograd u JSON i nazad', () {
    final j = vineyardToJson(const Vineyard(
      id: 1,
      name: 'V',
      plantedYear: 2015,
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
    expect(v.plantedYear, 2015);
  });

  test('godina sadnje nije obavezna, ali mora biti prava godina', () {
    expect(parsePlantedYear('').year, isNull);
    expect(parsePlantedYear(' 2015 ').year, 2015);
    expect(parsePlantedYear('15').ok, isFalse);
    expect(parsePlantedYear('${DateTime.now().year + 2}').ok, isFalse);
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
    await tester.tap(find.text('Vinograd kod kuće').last);
    await tester.pumpAndSettle();
  }

  Vineyard home(AppState state) => state.repository.holding().vineyards.first;

  testWidgets('šema: dodir na red, prazna mesta smanjuju broj čokota', (tester) async {
    final state = newState();
    await openVineyard(tester, state);
    expect(find.byType(VineyardPlan), findsOneWidget);
    final before = home(state);
    await tester.tapAt(tester.getRect(find.byType(VineyardPlan)).center);
    await tester.pumpAndSettle();
    final title = tester.widget<Text>(find.textContaining(RegExp(r'^Red \d+ od \d+$'))).data!;
    final i = int.parse(RegExp(r'\d+').firstMatch(title)!.group(0)!) - 1;
    expect(find.text('Visina se uzima sama iz karte terena.'), findsOneWidget);
    // Prvi „+“: prazna mesta; drugi: broj sadnica u redu.
    await tester.tap(find.byTooltip('+').first);
    await tester.pump();
    await tester.tap(find.byTooltip('+').first);
    await tester.pump();
    final places = before.rows[i].placesFor(before.vineSpacingM);
    await tester.ensureVisible(find.byTooltip('+').last);
    await tester.tap(find.byTooltip('+').last);
    await tester.pump();
    expect(find.text('Broj sadnica je upisan ručno. Prazna mesta se oduzimaju od tog broja.'), findsOneWidget);
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final after = home(state);
    expect(after.rows[i].missing, before.rows[i].missing + 2);
    expect(after.rows[i].vines, places + 1);
    expect(after.rows[i].lengthM, closeTo(before.rows[i].lengthFor(before.vineSpacingM), 1e-9));
    expect(after.rows[i].vinesFor(after.vineSpacingM), places + 1 - after.rows[i].missing);
    expect(after.rows[i].lengthM, before.rows[i].lengthM);
    expect(after.vines, before.vines - 2 + 1);
  });

  testWidgets('više redova odjednom dobija sortu', (tester) async {
    final state = newState();
    await openVineyard(tester, state);
    final plan = tester.getRect(find.byType(VineyardPlan));
    await tester.tap(find.text('Označi više'));
    await tester.pumpAndSettle();
    expect(find.text('Dodirni prvi red koji označavaš.'), findsOneWidget);
    await tester.tapAt(plan.center - const Offset(60, 0));
    await tester.pumpAndSettle();
    await tester.tapAt(plan.center + const Offset(60, 0));
    await tester.pumpAndSettle();
    final title = tester.widget<Text>(find.textContaining(RegExp(r'^Redovi \d+–\d+$'))).data!;
    final m = RegExp(r'(\d+)–(\d+)').firstMatch(title)!;
    final from = int.parse(m.group(1)!) - 1, to = int.parse(m.group(2)!) - 1;
    expect(to, greaterThan(from));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Panonija'));
    await tester.pump();
    await tester.tap(find.text('Primeni'));
    await tester.pumpAndSettle();
    final rows = home(state).rows;
    expect(rows.sublist(from, to + 1).every((r) => r.variety == 'Panonija'), isTrue);
  });

  testWidgets('prolaz deli redove na dva dela', (tester) async {
    final state = newState();
    await openVineyard(tester, state);
    await tester.tap(find.text('Prolaz'));
    await tester.pumpAndSettle();
    final v = home(state);
    expect(v.hasPassage, isTrue);
    expect(v.rows.where((r) => r.line.length == 2), isNotEmpty);
    expect(v.rows.first.variety, 'Sremska zelenika');
    expect(find.text('Ukloni prolaz'), findsOneWidget);
  });

  testWidgets('novi vinograd bez mape: broj redova, prvi i poslednji red', (tester) async {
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
    expect(find.text('Stani kod prvog čokota prvog reda i dodirni „Ovde sam“.'), findsOneWidget);
    await tester.tap(find.text('Napravi vinograd'));
    await tester.pumpAndSettle();
    expect(find.text('Upišite naziv.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Naziv vinograda'), 'Donji');
    await tester.tap(find.text('Bez mape'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Broj redova'), '10');
    await tester.enterText(find.widgetWithText(TextField, 'Prvi red'), '50');
    await tester.enterText(find.widgetWithText(TextField, 'Poslednji red'), '70');
    await tester.pumpAndSettle();
    expect(find.textContaining('Staje 10 redova, od 50 do 70 m'), findsOneWidget);
    await tester.tap(find.text('Napravi vinograd'));
    await tester.pumpAndSettle();
    final v = state.repository.holding().vineyards.last;
    expect(v.name, 'Donji');
    expect(v.boundaryMode, BoundaryModes.manual);
    expect([v.rows.first.lengthM, v.rows.last.lengthM], [50, 70]);
    expect(v.rows, hasLength(10));
    // Otvara se šema novog vinograda, odmah za dodelu sorti.
    expect(find.text('Dodirni prvi red koji označavaš.'), findsOneWidget);
  });

  testWidgets('novi vinograd na satelitu: tačke na mapi daju redove', (tester) async {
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
    await tester.tap(find.text('Satelit'));
    await tester.pumpAndSettle();
    final map = tester.getRect(find.byType(FlutterMap));
    for (final o in const [Offset(-120, -100), Offset(120, -100), Offset(120, 100), Offset(-120, 100)]) {
      await tester.tapAt(map.center + o);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    expect(find.textContaining('4 tačke, površina'), findsOneWidget);
    expect(find.textContaining('Staje '), findsOneWidget);
  });

  testWidgets('satelit na telefonu: duži dodir i malo pomeren prst postavljaju tačku', (tester) async {
    tester.view.physicalSize = const Size(393, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vinograd'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dodaj vinograd'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Satelit'));
    await tester.pumpAndSettle();
    final map = tester.getRect(find.byType(FlutterMap));
    // Prst zadržan skoro sekund.
    var g = await tester.startGesture(map.center + const Offset(-80, -60), kind: PointerDeviceKind.touch);
    await tester.pump(const Duration(milliseconds: 900));
    await g.up();
    await tester.pumpAndSettle();
    // Prst se malo pomerio.
    g = await tester.startGesture(map.center + const Offset(80, -60), kind: PointerDeviceKind.touch);
    await g.moveBy(const Offset(6, 5));
    await g.moveBy(const Offset(6, 5));
    await g.up();
    await tester.pumpAndSettle();
    // Prevlačenje pomera mapu, ne postavlja tačku.
    g = await tester.startGesture(map.center + const Offset(0, 60), kind: PointerDeviceKind.touch);
    for (var i = 0; i < 5; i++) {
      await g.moveBy(const Offset(15, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(find.textContaining('2 tačke'), findsOneWidget);
  });

  testWidgets('katastarska parcela: pogrešne koordinate se ne prihvataju', (tester) async {
    final state = newState();
    await openVineyard(tester, state);
    await tester.tap(find.byTooltip('Podešavanja vinograda'));
    await tester.pumpAndSettle();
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

  testWidgets('fenofaza se upisuje u Upiši, u vinogradu se menja i briše uz potvrdu', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = newState();
    await tester.pumpWidget(VineyardApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upiši'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fenofaza'));
    await tester.pumpAndSettle();
    expect(find.text('Koja faza je počela?'), findsOneWidget);
    await tester.tap(find.text('Lastari 10 cm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sačuvaj'));
    await tester.pumpAndSettle();
    final marked = state.repository.journal().where((e) => e.phase == Phases.shoots).toList();
    expect(marked.single.date, DateTime(2026, 6, 11));

    // U vinogradu: prazna polja se ne upisuju, datum se menja dodirom.
    await tester.tap(find.text('Vinograd'));
    await tester.pumpAndSettle();
    final cell = find.text('11. jun').first;
    await tester.ensureVisible(cell);
    await tester.pumpAndSettle();
    await tester.tap(cell);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Juče'));
    await tester.pumpAndSettle();
    // Menja se samo ta sorta.
    expect(state.repository.journal().where((e) => e.phase == Phases.shoots).map((e) => e.date).toSet(),
        {DateTime(2026, 6, 10), DateTime(2026, 6, 11)});

    // Brisanje traži potvrdu: „Otkaži“ ne briše.
    await tester.tap(find.text('10. jun').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obriši oznaku'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Odustani'));
    await tester.pumpAndSettle();
    expect(state.repository.journal().where((e) => e.phase == Phases.shoots), isNotEmpty);
    await tester.tap(find.text('Obriši oznaku'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obriši'));
    await tester.pumpAndSettle();
    expect(state.repository.journal().where((e) => e.phase == Phases.shoots).map((e) => e.date).toSet(),
        {DateTime(2026, 6, 11)});
  });
}
