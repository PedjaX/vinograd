import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vinograd/data/models.dart';
import 'package:vinograd/data/remote_repository.dart';
import 'package:vinograd/data/repository.dart';

/// Odgovori u obliku koji vraća Go server (backend/internal/api).
Map<String, Object?> weatherJson() => {
      'now': '2026-12-01T21:20:00Z',
      'season_start': '2026-04-01',
      'days': [
        {
          'date': '2026-11-23',
          't_min': 1.3,
          't_max': 9.4,
          't_mean': 5,
          'rain_mm': 11.8,
          'leaf_wet_hours': 14,
          'sun_hours': null,
          'radiation_kwh': null,
          'wind_max_ms': 4.2,
          'humidity_mean': 88,
          'et0_mm': 0.6,
          'hours_measured': 24
        },
        {
          'date': '2026-12-01',
          't_min': -5.9,
          't_max': 0,
          't_mean': -3,
          'rain_mm': 0.2,
          'leaf_wet_hours': 0,
          'sun_hours': 2,
          'radiation_kwh': 0.4,
          'wind_max_ms': 2,
          'humidity_mean': 80,
          'et0_mm': 0.3,
          'hours_measured': 13
        },
      ],
      'hours': [
        {
          'time': '2026-12-01T20:00:00Z',
          'temp_c': -2.5,
          'humidity': 85,
          'dew_point_c': -4.7,
          'rain_mm': 0,
          'leaf_wet_min': null,
          'wind_ms': 1.1,
          'radiation_w': 0
        },
      ],
      'forecast': <Object>[],
      'station': {
        'id': '050171DA',
        'battery_v': null,
        'solar_v': 19.1,
        'last_data_minutes': 20,
        'gaps_30d': 1,
        'longest_gap_hours': 160
      },
    };

Map<String, Object?> todayJson(String lang) => {
      'date': '2026-12-01T21:20:00Z',
      'phase': 'mirovanje',
      'temperature_c': -2.5,
      'action_title': {
        'key': 'advice.action.none.title',
        'text': lang == 'en' ? 'No protection needed today' : 'Danas nije potrebna zaštita'
      },
      'action_reason': {'key': 'advice.action.none.dormant', 'text': 'Loza je u mirovanju.'},
      'why': [
        {'key': 'advice.why.out_of_season', 'text': 'Vinova loza miruje.'},
      ],
      'action_kind': 'rezidba',
      'action_product': '',
      'risks': [
        {'disease': 'downy_mildew', 'level': 'low', 'why': <Object>[]},
        {'disease': 'powdery_mildew', 'level': 'medium', 'why': <Object>[]},
        {'disease': 'grey_mould', 'level': 'high', 'why': <Object>[]},
      ],
      'rain_date': null,
      'rain_mm': 0,
      'leaf_wet_hours': 0,
      'protected_until': '2026-12-05',
    };

void main() {
  test('učitava podatke sa servera i upisuje u dnevnik', () async {
    final journal = <Map<String, Object?>>[
      {'id': '1', 'kind': 'rezidba', 'date': '2026-11-20', 'note': 'kratka rezidba'},
    ];
    final posted = <Map<String, dynamic>>[];
    Map<String, dynamic>? savedVineyard;
    Map<String, Object?> vineyard(List rows) => {
          'name': 'Moj vinograd',
          'parcels': [
            {
              'id': 1,
              'name': 'Kod kuće',
              'main': true,
              'row_spacing_m': 2.5,
              'vine_spacing_m': 1.25,
              'varieties': ['Panonija'],
              'rows': rows,
              'cadastral': [
                {'municipality': 'Irig', 'number': '512/3', 'area_m2': 6000, 'lat': 45.1, 'lon': 19.8},
              ],
            },
          ],
        };
    final products = <Map<String, dynamic>>[
      {
        'id': 1,
        'code': 'sumpor',
        'name': 'Sumpor',
        'category': 'bolesti',
        'unit': 'kg',
        'concentration_pct': 0.4,
        'targets': ['powdery_mildew'],
        'recipe': ''
      },
    ];
    final client = MockClient((req) async {
      final body = switch (req.url.path) {
        '/api/weather' => weatherJson(),
        '/api/parcels/1' when req.method == 'PUT' => () {
            savedVineyard = jsonDecode(req.body) as Map<String, dynamic>;
            return vineyard(savedVineyard!['rows'] as List);
          }(),
        '/api/vineyard' => vineyard(savedVineyard?['rows'] as List? ?? const []),
        '/api/parcel' => {
            'name': 'Moj vinograd',
            'area_ha': 0.85,
            'rows': 34,
            'varieties': ['Sremska zelenika', 'Panonija'],
            'station_id': '050171DA',
            'last_data_minutes': 20,
            'copper_used_kg_ha': 0,
            'copper_limit_kg_ha': 4,
            'copper_7y_kg_ha': 0,
          },
        '/api/journal' when req.method == 'POST' => () {
            final e = jsonDecode(req.body) as Map<String, dynamic>;
            posted.add(e);
            final saved = {...e, 'id': '${journal.length + 1}'};
            journal.insert(0, saved);
            return saved;
          }(),
        '/api/journal' => journal,
        '/api/products' when req.method == 'POST' => () {
            final p = jsonDecode(req.body) as Map<String, dynamic>;
            products.add({...p, 'id': products.length + 1});
            return products;
          }(),
        '/api/products' => products,
        '/api/today' => todayJson(req.url.queryParameters['lang']!),
        _ => null,
      };
      if (body == null) return http.Response('{"error":"not found"}', 404);
      return http.Response(jsonEncode(body), req.method == 'POST' && req.url.path == '/api/journal' ? 201 : 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });

    final repo = RemoteRepository(Uri.parse('http://server/'), client: client);
    expect(repo.status, RepoStatus.loading);
    await repo.reload();
    expect(repo.status, RepoStatus.ready, reason: repo.error);

    final w = repo.weather();
    expect(w.days, hasLength(2));
    expect(w.station.batteryV, isNull);
    expect(w.station.batteryOk, isTrue);
    expect(w.forecast, isEmpty);
    expect(w.todayMaxC, 0); // bez prognoze: izmereni maksimum
    expect(w.lastDays(10), hasLength(10)); // dani bez podataka popunjeni nulom
    expect(w.rainLast(10), closeTo(12.0, 1e-9));

    final t = repo.today('sr');
    expect(t.actionTitle.display, 'Danas nije potrebna zaštita');
    expect(t.risks.map((r) => r.level), [RiskLevel.low, RiskLevel.medium, RiskLevel.high]);
    expect(t.rainDate, isNull);
    expect(t.protectedUntil, DateTime(2026, 12, 5));
    expect(repo.parcel().varieties, contains('Panonija'));
    expect(repo.parcel().areaHa, 0.85);
    final v = repo.holding().vineyards.single;
    expect(v.cadastral.single.number, '512/3');
    expect(v.main, isTrue);

    await repo.saveVineyard(v.copyWith(rows: const [VineRow(variety: 'Panonija', vines: 80, orientation: 'ns')]));
    expect(repo.takeSaveError(), isNull);
    expect((savedVineyard!['rows'] as List).single, {
      'variety': 'Panonija',
      'length_m': 0.0,
      'vines': 80,
      'orientation': 'ns',
      'elev_start_m': null,
      'elev_end_m': null,
      'missing': 0,
      'line': null,
    });
    expect(repo.holding().vineyards.single.rows.single.lengthFor(1.25), 100);
    expect(repo.lastOf(Kinds.pruning)?.note, 'kratka rezidba');

    await repo.add(
        JournalEntry(kind: Kinds.protection, date: DateTime(2026, 12, 1), product: Products.copper, doseKgHa: 1.5));
    expect(repo.takeSaveError(), isNull);
    expect(
        posted.single, {'kind': 'zastita', 'date': '2026-12-01', 'product': 'bakar', 'dose_kg_ha': 1.5, 'places': []});
    expect(repo.journal().first.id, '2');

    // Prskanje: 1 kg sumpora i alge u 200 L vode na 0,5 ha.
    final sulfur = repo.preparations().single;
    expect(sulfur.suggestAmount(waterL: 200, areaHa: 0.5), closeTo(0.8, 1e-9));
    await repo.savePreparation(
        const Preparation(name: 'Alge', category: PrepCategories.foliar, unit: 'L', doseHa: 2, nPct: 1));
    expect(repo.takeSaveError(), isNull);
    final algae = repo.preparations().last;
    expect(algae.id, 2);
    await repo.add(JournalEntry(kind: Kinds.protection, date: DateTime(2026, 12, 2), areaHa: 0.5, waterL: 200, items: [
      SprayItem.of(sulfur, amount: 1, areaHa: 0.5, waterL: 200),
      SprayItem.of(algae, amount: 1, areaHa: 0.5, waterL: 200),
    ]));
    final spray = posted.last;
    expect(spray['water_l'], 200);
    expect(spray['area_ha'], 0.5);
    expect((spray['products'] as List).first, {
      'product_id': 1,
      'name': 'Sumpor',
      'category': 'bolesti',
      'unit': 'kg',
      'amount': 1.0,
      'copper_pct': 0.0,
      'n_pct': 0.0,
      'phi_days': 0,
      'targets': ['powdery_mildew'],
      'active_substance': '',
    });
    final back = repo.journal().firstWhere((e) => e.items.length == 2);
    expect(back.items.last.name, 'Alge');
    expect(back.waterL, 200);

    // Promena jezika: Danas se učita na engleskom.
    repo.today('en');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(repo.today('en').actionTitle.display, 'No protection needed today');
  });

  test('server nedostupan: greška i ponovni pokušaj', () async {
    final repo = RemoteRepository(Uri.parse('http://server/'),
        client: MockClient((_) async => http.Response('{"error":"još nema podataka sa stanice"}', 503)));
    await repo.reload();
    expect(repo.status, RepoStatus.error);
    expect(repo.error, contains('još nema podataka'));
  });

  test('neuspelo čuvanje se vraća iz liste i javlja', () async {
    var fail = false;
    final repo = RemoteRepository(Uri.parse('http://server/'), client: MockClient((req) async {
      if (req.method == 'POST' && fail) return http.Response('{"error":"journal: invalid"}', 400);
      final body = switch (req.url.path) {
        '/api/weather' => weatherJson(),
        '/api/vineyard' => {'name': 'P', 'parcels': <Object>[]},
        '/api/parcel' => {
            'name': 'P',
            'area_ha': 0,
            'varieties': <String>[],
            'last_data_minutes': -1,
            'copper_used_kg_ha': 0,
            'copper_limit_kg_ha': 4
          },
        '/api/journal' => <Object>[],
        '/api/products' => <Object>[],
        _ => todayJson('sr'),
      };
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    await repo.reload();
    expect(repo.status, RepoStatus.ready, reason: repo.error);
    expect(repo.parcel().stationOnline, isFalse);
    fail = true;
    await repo.add(JournalEntry(kind: Kinds.mowing, date: DateTime(2026, 12, 1)));
    expect(repo.journal(), isEmpty);
    expect(repo.takeSaveError(), 'journal: invalid');
    expect(repo.takeSaveError(), isNull);
  });
}
