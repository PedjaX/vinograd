import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';
import 'repository.dart';
import 'weather.dart';

/// Podaci sa Go servera (backend/internal/api).
class RemoteRepository extends VineyardRepository {
  RemoteRepository(this.base, {http.Client? client, String lang = 'sr'})
      : _client = client ?? http.Client(),
        _lang = lang,
        super.base();

  /// Adresa servera, npr. http://localhost:8080/
  final Uri base;
  final http.Client _client;

  RepoStatus _status = RepoStatus.loading;
  String? _error;
  String? _saveError;
  String _lang;

  WeatherSummary? _weather;
  Parcel? _parcel;
  Holding? _holding;
  List<JournalEntry> _journal = const [];
  List<Preparation> _preps = const [];
  TodayStatus? _today;
  String? _todayLang;
  bool _todayLoading = false;

  @override
  DateTime get now => DateTime.now();

  @override
  bool get isSample => false;

  @override
  RepoStatus get status => _status;

  @override
  String? get error => _error;

  @override
  String? takeSaveError() {
    final e = _saveError;
    _saveError = null;
    return e;
  }

  static String _serverLang(String lang) => lang == 'en' ? 'en' : 'sr-Latn';

  @override
  Uri? organicReportUri(String lang) => base.resolve('api/report/organic?lang=${_serverLang(lang)}');

  Future<dynamic> _get(String path) async {
    final r = await _client.get(base.resolve(path)).timeout(const Duration(seconds: 30));
    if (r.statusCode != 200) throw ApiException.from(r);
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  Timer? _timer;

  /// Učitaj odmah, pa osvežavaj na 15 minuta (koliko često stižu podaci sa stanice).
  void startAutoRefresh({Duration every = const Duration(minutes: 15)}) {
    reload();
    _timer?.cancel();
    _timer = Timer.periodic(every, (_) {
      if (_status != RepoStatus.loading) reload(quiet: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// [quiet]: osveži u pozadini; ako ne uspe, ostaju stari podaci.
  @override
  Future<void> reload({bool quiet = false}) async {
    if (quiet && _status == RepoStatus.ready) {
      try {
        await _loadAll();
        notifyListeners();
      } catch (_) {}
      return;
    }
    _status = RepoStatus.loading;
    _error = null;
    notifyListeners();
    try {
      await _loadAll();
      _status = RepoStatus.ready;
    } catch (e) {
      _status = RepoStatus.error;
      _error = e.toString();
    }
    notifyListeners();
  }

  Future<void> _loadAll() async {
    final res = await Future.wait([
      _get('api/weather'),
      _get('api/parcel'),
      _get('api/journal'),
      _get('api/today?lang=${_serverLang(_lang)}'),
      _get('api/vineyard'),
      _get('api/products'),
    ]);
    _weather = weatherFromJson(res[0] as Map<String, dynamic>);
    _parcel = parcelFromJson(res[1] as Map<String, dynamic>);
    _journal = [for (final e in res[2] as List) entryFromJson(e as Map<String, dynamic>)];
    _today = todayFromJson(res[3] as Map<String, dynamic>);
    _holding = holdingFromJson(res[4] as Map<String, dynamic>);
    _preps = [for (final p in res[5] as List) preparationFromJson(p as Map<String, dynamic>)];
    _todayLang = _lang;
  }

  /// Osveži ono što se menja posle upisa u dnevnik.
  Future<void> _refreshAfterWrite() async {
    final res = await Future.wait([
      _get('api/journal'),
      _get('api/parcel'),
      _get('api/today?lang=${_serverLang(_lang)}'),
    ]);
    _journal = [for (final e in res[0] as List) entryFromJson(e as Map<String, dynamic>)];
    _parcel = parcelFromJson(res[1] as Map<String, dynamic>);
    _today = todayFromJson(res[2] as Map<String, dynamic>);
    _todayLang = _lang;
  }

  @override
  WeatherSummary weather() => _weather!;

  @override
  Parcel parcel() => _parcel!;

  @override
  List<JournalEntry> journal() => _journal;

  @override
  Future<AccuracyReport> accuracy() async => accuracyFromJson(await _get('api/accuracy') as Map<String, dynamic>);

  @override
  Future<void> add(JournalEntry e) async {
    // Odmah u listu, da korisnik vidi upis; server potvrđuje.
    _journal = [e, ..._journal]..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    try {
      final r = await _client
          .post(base.resolve('api/journal'),
              headers: {'Content-Type': 'application/json'}, body: jsonEncode(entryToJson(e)))
          .timeout(const Duration(seconds: 30));
      if (r.statusCode != 201) throw ApiException.from(r);
      await _refreshAfterWrite();
    } catch (err) {
      _journal = _journal.where((x) => !identical(x, e)).toList();
      _saveError = err.toString();
    }
    notifyListeners();
  }

  /// Pošalji jedan zahtev za dnevnik i osveži; na grešku ponovo učitaj sve.
  Future<void> _write(Future<http.Response> Function() send, int ok) async {
    try {
      final r = await send().timeout(const Duration(seconds: 30));
      if (r.statusCode != ok) throw ApiException.from(r);
      await _refreshAfterWrite();
    } catch (err) {
      _saveError = err.toString();
      await reload(quiet: true);
    }
    notifyListeners();
  }

  Future<http.Response> _put(JournalEntry e) => _client.put(base.resolve('api/journal/${e.id}'),
      headers: {'Content-Type': 'application/json'}, body: jsonEncode(entryToJson(e)));

  @override
  Future<void> update(JournalEntry e) async {
    if (e.id == null) return;
    _journal = [
      for (final x in _journal) x.id == e.id ? e : x,
    ]..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    await _write(() => _put(e), 200);
  }

  @override
  Future<void> delete(JournalEntry e) async {
    if (e.id == null) return;
    _journal = _journal.where((x) => x.id != e.id).toList();
    notifyListeners();
    await _write(() => _client.delete(base.resolve('api/journal/${e.id}')), 204);
  }

  @override
  Future<void> markPhase(String phase, DateTime date, {List<Place>? places}) async {
    final all = holding().places;
    final ps = places ?? all;
    _journal = trimPhaseMarks(_journal, phase, date.year, ps, all);
    await add(JournalEntry(kind: Kinds.observation, date: date, phase: phase, places: ps));
  }

  @override
  Future<void> clearPhase(String phase, int year, {Place? place}) async {
    final all = holding().places;
    final before = _journal.where((e) => e.phase == phase && e.date.year == year).toList();
    if (before.isEmpty) return;
    _journal = trimPhaseMarks(_journal, phase, year, place == null ? const [] : [place], all);
    notifyListeners();
    try {
      for (final e in before) {
        if (e.id == null) continue;
        final now = _journal.where((x) => x.id == e.id).firstOrNull;
        if (identical(now, e)) continue;
        final r = now == null
            ? await _client.delete(base.resolve('api/journal/${e.id}')).timeout(const Duration(seconds: 30))
            : await _put(now).timeout(const Duration(seconds: 30));
        if (r.statusCode != (now == null ? 204 : 200)) throw ApiException.from(r);
      }
      await _refreshAfterWrite();
    } catch (err) {
      _saveError = err.toString();
      await reload(quiet: true);
    }
    notifyListeners();
  }

  @override
  Holding holding() => _holding ?? const Holding(name: '', vineyards: []);

  /// Pošalji izmenu poseda; server vraća ceo posed. Posle toga osveži sažetak,
  /// a položaj može da promeni i prognozu.
  Future<void> _writeHolding(Future<http.Response> Function() send) async {
    try {
      final r = await send().timeout(const Duration(seconds: 30));
      if (r.statusCode != 200) throw ApiException.from(r);
      _holding = holdingFromJson(jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>);
    } catch (err) {
      _saveError = err.toString();
      notifyListeners();
      return;
    }
    notifyListeners();
    await reload(quiet: true);
  }

  @override
  Future<void> saveVineyard(Vineyard v) => _writeHolding(() {
        final body = jsonEncode(vineyardToJson(v));
        const h = {'Content-Type': 'application/json'};
        return v.id == null
            ? _client.post(base.resolve('api/parcels'), headers: h, body: body)
            : _client.put(base.resolve('api/parcels/${v.id}'), headers: h, body: body);
      });

  @override
  Future<void> deleteVineyard(int id) => _writeHolding(() => _client.delete(base.resolve('api/parcels/$id')));

  @override
  Future<void> renameHolding(String name) => _writeHolding(() => _client.put(base.resolve('api/vineyard'),
      headers: {'Content-Type': 'application/json'}, body: jsonEncode({'name': name})));

  @override
  List<Preparation> preparations() => _preps;

  Future<void> _writePreps(Future<http.Response> Function() send) async {
    try {
      final r = await send().timeout(const Duration(seconds: 30));
      if (r.statusCode != 200) throw ApiException.from(r);
      _preps = [
        for (final p in jsonDecode(utf8.decode(r.bodyBytes)) as List) preparationFromJson(p as Map<String, dynamic>)
      ];
    } catch (err) {
      _saveError = err.toString();
    }
    notifyListeners();
  }

  @override
  Future<void> savePreparation(Preparation p) => _writePreps(() {
        final body = jsonEncode(preparationToJson(p));
        const h = {'Content-Type': 'application/json'};
        return p.id == null
            ? _client.post(base.resolve('api/products'), headers: h, body: body)
            : _client.put(base.resolve('api/products/${p.id}'), headers: h, body: body);
      });

  @override
  Future<void> deletePreparation(int id) => _writePreps(() => _client.delete(base.resolve('api/products/$id')));

  @override
  TodayStatus today(String lang) {
    if (lang != _todayLang && !_todayLoading) {
      _lang = lang;
      _todayLoading = true;
      _get('api/today?lang=${_serverLang(lang)}').then((j) {
        _today = todayFromJson(j as Map<String, dynamic>);
        _todayLang = lang;
      }).catchError((Object _) {
        _todayLang = lang; // ne pokušavaj u krug; ostaje prethodni jezik
      }).whenComplete(() {
        _todayLoading = false;
        notifyListeners();
      });
    }
    return _today!;
  }
}

class ApiException implements Exception {
  ApiException(this.status, this.message);
  factory ApiException.from(http.Response r) {
    var msg = r.reasonPhrase ?? '';
    try {
      msg = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['error'] as String? ?? msg;
    } catch (_) {}
    return ApiException(r.statusCode, msg);
  }
  final int status;
  final String message;
  @override
  String toString() => message.isEmpty ? 'HTTP $status' : message;
}

// ---------------------------------------------------------------------------
// JSON (isti oblik kao backend/internal/api)

double _d(Object? v) => v == null ? 0 : (v as num).toDouble();
DateTime _date(String s) => DateTime.parse(s); // YYYY-MM-DD: ponoć po lokalnom vremenu

Message _msg(Object? j) {
  final m = j as Map<String, dynamic>;
  return Message(m['key'] as String, m['text'] as String);
}

RiskLevel _level(String s) => switch (s) { 'high' => RiskLevel.high, 'medium' => RiskLevel.medium, _ => RiskLevel.low };

List<DiseaseRisk> _risks(Object? j) => [
      for (final r in j as List) DiseaseRisk(r['disease'] as String, _level(r['level'] as String)),
    ];

SprayWindow? _window(Object? j) => j is Map<String, dynamic>
    ? SprayWindow(DateTime.parse(j['from'] as String), DateTime.parse(j['to'] as String), _msg(j['conditions']))
    : null;

Outlook? _outlook(Object? j) {
  if (j is! Map<String, dynamic>) return null;
  final w = j['warning'] as Map<String, dynamic>?;
  return Outlook(
    days: [for (final d in j['days'] as List) OutlookDay(_date(d['date'] as String), _risks(d['risks']))],
    note: j['note'] == null ? null : _msg(j['note']),
    warning: w == null
        ? null
        : OutlookWarning(
            date: _date(w['date'] as String),
            actBy: _date(w['act_by'] as String),
            disease: w['disease'] as String,
            level: _level(w['level'] as String),
            actionKind: w['action_kind'] as String,
            actionTitle: _msg(w['action_title']),
            actionReason: _msg(w['action_reason']),
            why: [for (final m in w['why'] as List) _msg(m)],
            window: _window(w['window']),
            windowNote: w['window_note'] == null ? null : _msg(w['window_note']),
          ),
  );
}

TodayStatus todayFromJson(Map<String, dynamic> j) => TodayStatus(
      date: DateTime.parse(j['date'] as String).toLocal(),
      temperatureC: (j['temperature_c'] as num?)?.toDouble(),
      sky: j['sky'] as String? ?? '',
      night: j['night'] as bool? ?? false,
      actionTitle: _msg(j['action_title']),
      actionReason: _msg(j['action_reason']),
      why: [for (final m in j['why'] as List) _msg(m)],
      actionKind: j['action_kind'] as String,
      actionProduct: (j['action_product'] as String?)?.isEmpty ?? true ? null : j['action_product'] as String,
      risks: _risks(j['risks']),
      rainDate: j['rain_date'] == null ? null : _date(j['rain_date'] as String),
      rainMm: _d(j['rain_mm']),
      leafWetHours: (j['leaf_wet_hours'] as num).toInt(),
      protectedUntil: j['protected_until'] == null ? null : _date(j['protected_until'] as String),
      places: [for (final p in (j['places'] as List?) ?? const []) _placeAdvice(p as Map<String, dynamic>)],
      outlook: _outlook(j['outlook']),
      window: _window(j['window']),
      windowNote: j['window_note'] == null ? null : _msg(j['window_note']),
      backup: j['backup'] == null
          ? null
          : BackupProblem(_msg((j['backup'] as Map)['title']), _msg((j['backup'] as Map)['text'])),
    );

PlaceAdvice _placeAdvice(Map<String, dynamic> j) => PlaceAdvice(
      place: Place((j['vineyard'] as num).toInt(), j['variety'] as String? ?? ''),
      vineyardName: j['vineyard_name'] as String? ?? '',
      phase: j['phase'] as String? ?? '',
      actionTitle: _msg(j['action_title']),
      actionReason: _msg(j['action_reason']),
      actionKind: j['action_kind'] as String,
      actionProduct: (j['action_product'] as String?)?.isEmpty ?? true ? null : j['action_product'] as String,
      risks: _risks(j['risks']),
      protectedUntil: j['protected_until'] == null ? null : _date(j['protected_until'] as String),
      outlook: _outlook(j['outlook']),
    );

List<Place> _places(Object? j) => [
      for (final p in (j as List?) ?? const [])
        Place(((p as Map<String, dynamic>)['vineyard'] as num).toInt(), p['variety'] as String? ?? ''),
    ];

List<String> _strings(Object? j) => [for (final v in (j as List?) ?? const []) v as String];

Preparation preparationFromJson(Map<String, dynamic> j) => Preparation(
      id: (j['id'] as num?)?.toInt(),
      code: j['code'] as String? ?? '',
      name: j['name'] as String,
      category: j['category'] as String? ?? PrepCategories.other,
      unit: j['unit'] as String? ?? 'kg',
      activeSubstance: j['active_substance'] as String? ?? '',
      copperPct: _d(j['copper_pct']),
      nPct: _d(j['n_pct']),
      doseHa: _d(j['dose_ha']),
      concentrationPct: _d(j['concentration_pct']),
      phiDays: (j['phi_days'] as num? ?? 0).toInt(),
      targets: _strings(j['targets']),
      recipe: j['recipe'] as String? ?? '',
      pPct: _d(j['p_pct']),
      kPct: _d(j['k_pct']),
      caPct: _d(j['ca_pct']),
      mgPct: _d(j['mg_pct']),
      sPct: _d(j['s_pct']),
      omPct: _d(j['om_pct']),
    );

Map<String, dynamic> preparationToJson(Preparation p) => {
      'name': p.name,
      'category': p.category,
      'unit': p.unit,
      'active_substance': p.activeSubstance,
      'copper_pct': p.copperPct,
      'n_pct': p.nPct,
      'dose_ha': p.doseHa,
      'concentration_pct': p.concentrationPct,
      'phi_days': p.phiDays,
      'targets': p.targets,
      'recipe': p.recipe,
      'p_pct': p.pPct,
      'k_pct': p.kPct,
      'ca_pct': p.caPct,
      'mg_pct': p.mgPct,
      's_pct': p.sPct,
      'om_pct': p.omPct,
    };

SprayItem sprayItemFromJson(Map<String, dynamic> j) => SprayItem(
      productId: (j['product_id'] as num?)?.toInt(),
      code: j['code'] as String?,
      name: j['name'] as String,
      category: j['category'] as String? ?? '',
      unit: j['unit'] as String? ?? 'kg',
      amount: _d(j['amount']),
      doseHa: _d(j['dose_ha']),
      concentrationPct: _d(j['concentration_pct']),
      copperPct: _d(j['copper_pct']),
      nPct: _d(j['n_pct']),
      phiDays: (j['phi_days'] as num? ?? 0).toInt(),
      targets: _strings(j['targets']),
      activeSubstance: j['active_substance'] as String? ?? '',
      pPct: _d(j['p_pct']),
      kPct: _d(j['k_pct']),
      caPct: _d(j['ca_pct']),
      mgPct: _d(j['mg_pct']),
      sPct: _d(j['s_pct']),
      omPct: _d(j['om_pct']),
    );

Map<String, dynamic> sprayItemToJson(SprayItem i) => {
      if (i.productId != null) 'product_id': i.productId,
      'name': i.name,
      'category': i.category.isEmpty ? PrepCategories.other : i.category,
      'unit': i.unit,
      'amount': i.amount,
      if (i.amount == 0) 'dose_ha': i.doseHa,
      'copper_pct': i.copperPct,
      'n_pct': i.nPct,
      'phi_days': i.phiDays,
      // Stari upis sa šifrom (npr. „ponovi poslednje"): zaštita se čita iz šifre.
      'targets': i.code != null && i.category.isEmpty ? Products.targetsOf(i.code) : i.targets,
      'active_substance': i.activeSubstance,
      if (i.pPct > 0) 'p_pct': i.pPct,
      if (i.kPct > 0) 'k_pct': i.kPct,
      if (i.caPct > 0) 'ca_pct': i.caPct,
      if (i.mgPct > 0) 'mg_pct': i.mgPct,
      if (i.sPct > 0) 's_pct': i.sPct,
      if (i.omPct > 0) 'om_pct': i.omPct,
    };

JournalEntry entryFromJson(Map<String, dynamic> j) => JournalEntry(
      id: j['id'] as String?,
      kind: j['kind'] as String,
      date: _date(j['date'] as String),
      product: j['product'] as String?,
      doseKgHa: (j['dose_kg_ha'] as num?)?.toDouble(),
      nShare: (j['n_share'] as num?)?.toDouble(),
      note: j['note'] as String?,
      phase: j['phase'] as String?,
      areaHa: (j['area_ha'] as num?)?.toDouble(),
      waterL: (j['water_l'] as num?)?.toDouble(),
      items: [for (final i in (j['products'] as List?) ?? const []) sprayItemFromJson(i as Map<String, dynamic>)],
      places: _places(j['places']),
      symptoms: [
        for (final s in (j['symptoms'] as List?) ?? const []) Symptom(s['disease'] as String, s['amount'] as String),
      ],
    );

List<AccuracyScore> _scores(Object? j) => [
      for (final s in (j as List?) ?? const [])
        AccuracyScore(s['disease'] as String,
            hits: (s['hits'] as num).toInt(),
            missed: (s['missed'] as num).toInt(),
            falseAlarms: (s['false_alarms'] as num).toInt(),
            hint: s['hint'] as String? ?? ''),
    ];

DateTime? _dateOrNull(Object? s) => s == null ? null : _date(s as String);

AccuracyReport accuracyFromJson(Map<String, dynamic> j) => AccuracyReport(
      year: (j['year'] as num).toInt(),
      diseases: _scores(j['diseases']),
      places: [
        for (final p in j['places'] as List)
          PlaceAccuracy(
            place: Place((p['vineyard'] as num).toInt(), p['variety'] as String? ?? ''),
            vineyardName: p['vineyard_name'] as String? ?? '',
            diseases: _scores(p['diseases']),
            checks: [
              for (final c in p['checks'] as List)
                AccuracyCheck(
                  date: _date(c['date'] as String),
                  symptom: Symptom(c['disease'] as String, c['amount'] as String),
                  verdict: c['verdict'] as String,
                  level: _level(c['level'] as String),
                  riskFrom: _dateOrNull(c['risk_from']),
                  recheckOn: _dateOrNull(c['recheck_on']),
                ),
            ],
          ),
      ],
    );

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, dynamic> entryToJson(JournalEntry e) => {
      'kind': e.kind,
      'date': _ymd(e.date),
      if (e.areaHa != null) 'area_ha': e.areaHa,
      if (e.waterL != null) 'water_l': e.waterL,
      if (e.items.isNotEmpty) 'products': [for (final i in e.items) sprayItemToJson(i)],
      if (e.product != null && e.items.isEmpty) 'product': e.product,
      if (e.doseKgHa != null) 'dose_kg_ha': e.doseKgHa,
      if (e.nShare != null) 'n_share': e.nShare,
      if (e.note != null) 'note': e.note,
      if (e.phase != null) 'phase': e.phase,
      'places': [
        for (final p in e.places) {'vineyard': p.vineyardId, 'variety': p.variety},
      ],
      if (e.symptoms.isNotEmpty)
        'symptoms': [
          for (final s in e.symptoms) {'disease': s.disease, 'amount': s.amount},
        ],
    };

Parcel parcelFromJson(Map<String, dynamic> j) {
  final minutes = (j['last_data_minutes'] as num).toInt();
  return Parcel(
    name: j['name'] as String,
    areaHa: _d(j['area_ha']),
    cadastralAreaHa: _d(j['cadastral_area_ha']),
    vines: (j['vines'] as num? ?? 0).toInt(),
    rowCount: (j['rows'] as num? ?? 0).toInt(),
    vineyardCount: (j['parcels'] as num? ?? 1).toInt(),
    varieties: [for (final v in j['varieties'] as List) v as String],
    stationOnline: minutes >= 0 && minutes <= kStationQuietMin,
    lastDataMinutes: minutes < 0 ? 0 : minutes,
    copperUsedKgHa: _d(j['copper_used_kg_ha']),
    copperLimitKgHa: _d(j['copper_limit_kg_ha']),
    position: j['lat'] is num && j['lon'] is num ? GeoPoint(_d(j['lat']), _d(j['lon'])) : null,
  );
}

Holding holdingFromJson(Map<String, dynamic> j) => Holding(
      name: j['name'] as String,
      vineyards: [
        for (final p in j['parcels'] as List)
          Vineyard(
            id: (p['id'] as num).toInt(),
            name: p['name'] as String,
            main: p['main'] as bool? ?? false,
            boundary: [for (final b in p['boundary'] as List? ?? const []) _geo(b as List)],
            boundaryMode: p['boundary_mode'] as String? ?? '',
            rowBearingDeg: (p['row_bearing_deg'] as num?)?.toDouble(),
            headlandStartM: _d(p['headland_start_m']),
            headlandEndM: _d(p['headland_end_m']),
            passageAtM: (p['passage_at_m'] as num?)?.toDouble(),
            passageWidthM: (p['passage_width_m'] as num?)?.toDouble(),
            plantedYear: (p['planted_year'] as num?)?.toInt(),
            rowSpacingM: _d(p['row_spacing_m']),
            vineSpacingM: _d(p['vine_spacing_m']),
            varieties: [for (final v in p['varieties'] as List) v as String],
            cadastral: [
              for (final c in p['cadastral'] as List)
                CadastralParcel(
                  municipality: c['municipality'] as String? ?? '',
                  number: c['number'] as String? ?? '',
                  areaM2: _d(c['area_m2']),
                  lat: (c['lat'] as num?)?.toDouble(),
                  lon: (c['lon'] as num?)?.toDouble(),
                ),
            ],
            rows: [
              for (final r in p['rows'] as List)
                VineRow(
                  variety: r['variety'] as String? ?? '',
                  lengthM: _d(r['length_m']),
                  vines: (r['vines'] as num?)?.toInt(),
                  orientation: r['orientation'] as String? ?? '',
                  elevStartM: (r['elev_start_m'] as num?)?.toDouble(),
                  elevEndM: (r['elev_end_m'] as num?)?.toDouble(),
                  missing: (r['missing'] as num?)?.toInt() ?? 0,
                  line: [
                    for (final seg in r['line'] as List? ?? const [])
                      (_geo((seg as List)[0] as List), _geo(seg[1] as List)),
                  ],
                ),
            ],
          ),
      ],
    );

GeoPoint _geo(List p) => GeoPoint((p[0] as num).toDouble(), (p[1] as num).toDouble());

List<double> _ll(GeoPoint p) => [p.lat, p.lon];

Map<String, dynamic> vineyardToJson(Vineyard v) => {
      'name': v.name,
      'boundary': [for (final b in v.boundary) _ll(b)],
      'boundary_mode': v.boundaryMode,
      'row_bearing_deg': v.rowBearingDeg,
      'headland_start_m': v.headlandStartM,
      'headland_end_m': v.headlandEndM,
      'passage_at_m': v.passageAtM,
      'passage_width_m': v.passageWidthM,
      'planted_year': v.plantedYear,
      'row_spacing_m': v.rowSpacingM,
      'vine_spacing_m': v.vineSpacingM,
      'varieties': v.varieties,
      'cadastral': [
        for (final c in v.cadastral)
          {'municipality': c.municipality, 'number': c.number, 'area_m2': c.areaM2, 'lat': c.lat, 'lon': c.lon},
      ],
      'rows': [
        for (final r in v.rows)
          {
            'variety': r.variety,
            'length_m': r.lengthM,
            'vines': r.vines,
            'orientation': r.orientation,
            'elev_start_m': r.elevStartM,
            'elev_end_m': r.elevEndM,
            'missing': r.missing,
            'line': r.line.isEmpty
                ? null
                : [
                    for (final (a, b) in r.line) [_ll(a), _ll(b)],
                  ],
          },
      ],
    };

WeatherSummary weatherFromJson(Map<String, dynamic> j) {
  final st = j['station'] as Map<String, dynamic>;
  final minutes = (st['last_data_minutes'] as num).toInt();
  return WeatherSummary(
    now: DateTime.parse(j['now'] as String).toLocal(),
    seasonStart: _date(j['season_start'] as String),
    days: [
      for (final d in j['days'] as List)
        DayWeather(
          date: _date(d['date'] as String),
          tMin: _d(d['t_min']),
          tMax: _d(d['t_max']),
          tMean: _d(d['t_mean']),
          rainMm: _d(d['rain_mm']),
          leafWetHours: _d(d['leaf_wet_hours']),
          sunHours: _d(d['sun_hours']),
          radiationKWh: _d(d['radiation_kwh']),
          windMaxMs: _d(d['wind_max_ms']),
          humidityMean: _d(d['humidity_mean']),
          et0Mm: _d(d['et0_mm']),
        ),
    ],
    hours: [
      for (final h in j['hours'] as List)
        HourWeather(
          time: DateTime.parse(h['time'] as String).toLocal(),
          tempC: _d(h['temp_c']),
          humidity: _d(h['humidity']),
          dewPointC: _d(h['dew_point_c']),
          rainMm: _d(h['rain_mm']),
          leafWetMin: _d(h['leaf_wet_min']).round(),
          windMs: _d(h['wind_ms']),
          radiationW: _d(h['radiation_w']),
        ),
    ],
    forecast: [
      for (final f in j['forecast'] as List)
        ForecastDay(_date(f['date'] as String), _d(f['t_min']), _d(f['t_max']), _d(f['rain_mm']), _d(f['wind_ms']),
            f['sky'] as String? ?? ''),
    ],
    forecastFit: _fit(j['forecast_fit'] as Map<String, dynamic>?),
    station: StationHealth(
      id: st['id'] as String,
      batteryV: (st['battery_v'] as num?)?.toDouble(),
      solarV: (st['solar_v'] as num?)?.toDouble(),
      lastDataMinutes: minutes, // -1: još nema podataka
      gaps30d: (st['gaps_30d'] as num).toInt(),
      longestGapHours: _d(st['longest_gap_hours']),
    ),
  );
}

ForecastFit? _fit(Map<String, dynamic>? j) => j == null
    ? null
    : ForecastFit(
        days: (j['days'] as num).toInt(),
        minDays: (j['min_days'] as num).toInt(),
        temp: j['temp'] as bool,
        humidity: j['humidity'] as bool,
        tempErr: (j['temp_err'] as num?)?.toDouble(),
        tempErrCorrected: (j['temp_err_corrected'] as num?)?.toDouble(),
      );
