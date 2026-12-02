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
  List<JournalEntry> _journal = const [];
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
    ]);
    _weather = weatherFromJson(res[0] as Map<String, dynamic>);
    _parcel = parcelFromJson(res[1] as Map<String, dynamic>);
    _journal = [for (final e in res[2] as List) entryFromJson(e as Map<String, dynamic>)];
    _today = todayFromJson(res[3] as Map<String, dynamic>);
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

  @override
  Future<void> markPhase(String phase, DateTime date) async {
    _journal = _journal.where((e) => !(e.phase == phase && e.date.year == date.year)).toList();
    await add(JournalEntry(kind: Kinds.observation, date: date, phase: phase));
  }

  @override
  Future<void> clearPhase(String phase, int year) async {
    final gone = _journal.where((e) => e.phase == phase && e.date.year == year).toList();
    if (gone.isEmpty) return;
    _journal = _journal.where((e) => !gone.contains(e)).toList();
    notifyListeners();
    try {
      for (final e in gone) {
        if (e.id == null) continue;
        final r = await _client.delete(base.resolve('api/journal/${e.id}')).timeout(const Duration(seconds: 30));
        if (r.statusCode != 204) throw ApiException.from(r);
      }
      await _refreshAfterWrite();
    } catch (err) {
      _saveError = err.toString();
      await reload(quiet: true);
    }
    notifyListeners();
  }

  @override
  Future<void> updateParcel(Parcel p) async {
    final old = _parcel;
    _parcel = old == null
        ? p
        : old.edited(
            name: p.name,
            rows: p.rows,
            rowLengthM: p.rowLengthM,
            rowSpacingM: p.rowSpacingM,
            vineSpacingM: p.vineSpacingM,
            varieties: p.varieties,
            cadastralMunicipality: p.cadastralMunicipality,
            cadastralNumber: p.cadastralNumber,
            lat: p.lat,
            lon: p.lon,
          );
    notifyListeners();
    try {
      final r = await _client
          .put(base.resolve('api/parcel'),
              headers: {'Content-Type': 'application/json'}, body: jsonEncode(parcelToJson(p)))
          .timeout(const Duration(seconds: 30));
      if (r.statusCode != 200) throw ApiException.from(r);
      _parcel = parcelFromJson(jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>);
    } catch (err) {
      _parcel = old; // server nije sačuvao: vrati staro
      _saveError = err.toString();
      notifyListeners();
      return;
    }
    notifyListeners();
    // Položaj parcele može da promeni prognozu.
    await reload(quiet: true);
  }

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

TodayStatus todayFromJson(Map<String, dynamic> j) => TodayStatus(
      date: DateTime.parse(j['date'] as String).toLocal(),
      temperatureC: _d(j['temperature_c']),
      actionTitle: _msg(j['action_title']),
      actionReason: _msg(j['action_reason']),
      why: [for (final m in j['why'] as List) _msg(m)],
      actionKind: j['action_kind'] as String,
      actionProduct: (j['action_product'] as String?)?.isEmpty ?? true ? null : j['action_product'] as String,
      risks: [
        for (final r in j['risks'] as List) DiseaseRisk(r['disease'] as String, _level(r['level'] as String)),
      ],
      rainDate: j['rain_date'] == null ? null : _date(j['rain_date'] as String),
      rainMm: _d(j['rain_mm']),
      leafWetHours: (j['leaf_wet_hours'] as num).toInt(),
      protectedUntil: j['protected_until'] == null ? null : _date(j['protected_until'] as String),
    );

JournalEntry entryFromJson(Map<String, dynamic> j) => JournalEntry(
      id: j['id'] as String?,
      kind: j['kind'] as String,
      date: _date(j['date'] as String),
      product: j['product'] as String?,
      doseKgHa: (j['dose_kg_ha'] as num?)?.toDouble(),
      nShare: (j['n_share'] as num?)?.toDouble(),
      note: j['note'] as String?,
      phase: j['phase'] as String?,
    );

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, dynamic> entryToJson(JournalEntry e) => {
      'kind': e.kind,
      'date': _ymd(e.date),
      if (e.product != null) 'product': e.product,
      if (e.doseKgHa != null) 'dose_kg_ha': e.doseKgHa,
      if (e.nShare != null) 'n_share': e.nShare,
      if (e.note != null) 'note': e.note,
      if (e.phase != null) 'phase': e.phase,
    };

Parcel parcelFromJson(Map<String, dynamic> j) {
  final minutes = (j['last_data_minutes'] as num).toInt();
  return Parcel(
    name: j['name'] as String,
    rows: (j['rows'] as num).toInt(),
    rowLengthM: _d(j['row_length_m']),
    rowSpacingM: _d(j['row_spacing_m']),
    vineSpacingM: _d(j['vine_spacing_m']),
    varieties: [for (final v in j['varieties'] as List) v as String],
    cadastralMunicipality: j['cadastral_municipality'] as String? ?? '',
    cadastralNumber: j['cadastral_number'] as String? ?? '',
    lat: (j['lat'] as num?)?.toDouble(),
    lon: (j['lon'] as num?)?.toDouble(),
    stationOnline: minutes >= 0 && minutes <= 60,
    lastDataMinutes: minutes < 0 ? 0 : minutes,
    copperUsedKgHa: _d(j['copper_used_kg_ha']),
    copperLimitKgHa: _d(j['copper_limit_kg_ha']),
  );
}

Map<String, dynamic> parcelToJson(Parcel p) => {
      'name': p.name,
      'rows': p.rows,
      'row_length_m': p.rowLengthM,
      'row_spacing_m': p.rowSpacingM,
      'vine_spacing_m': p.vineSpacingM,
      'varieties': p.varieties,
      'cadastral_municipality': p.cadastralMunicipality,
      'cadastral_number': p.cadastralNumber,
      'lat': p.lat,
      'lon': p.lon,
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
        ForecastDay(_date(f['date'] as String), _d(f['t_min']), _d(f['t_max']), _d(f['rain_mm']), _d(f['wind_ms'])),
    ],
    station: StationHealth(
      id: st['id'] as String,
      batteryV: (st['battery_v'] as num?)?.toDouble(),
      solarV: (st['solar_v'] as num?)?.toDouble(),
      lastDataMinutes: minutes < 0 ? 99999 : minutes,
      gaps30d: (st['gaps_30d'] as num).toInt(),
      longestGapHours: _d(st['longest_gap_hours']),
    ),
  );
}
