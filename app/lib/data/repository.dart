import 'package:flutter/foundation.dart';

import 'geometry.dart';
import 'models.dart';
import 'weather.dart';

enum RepoStatus { loading, ready, error }

/// Izvor podataka za aplikaciju: Go server ([RemoteRepository]) ili
/// primer podaci u memoriji ([SampleRepository]).
abstract class VineyardRepository extends ChangeNotifier {
  VineyardRepository.base();

  /// Primer podaci (za probnu verziju i testove).
  factory VineyardRepository({DateTime? now}) = SampleRepository;

  DateTime get now;
  bool get isSample;

  RepoStatus get status => RepoStatus.ready;
  String? get error => null;

  /// Ponovo učitaj sve sa servera.
  Future<void> reload({bool quiet = false}) async {}

  /// Poruka o neuspelom čuvanju, jednom (ekran je prikaže i obriše).
  String? takeSaveError() => null;

  WeatherSummary weather();
  Parcel parcel();

  /// Dnevnik, najnovije prvo.
  List<JournalEntry> journal();

  JournalEntry? lastOf(String kind) {
    for (final e in journal()) {
      if (e.kind == kind) return e;
    }
    return null;
  }

  /// Viđeni simptomi upoređeni sa rizikom koji je aplikacija ranije računala.
  Future<AccuracyReport> accuracy();

  Future<void> add(JournalEntry e);

  /// Sačuvaj izmenjen upis (isti broj).
  Future<void> update(JournalEntry e);

  /// Obriši upis.
  Future<void> delete(JournalEntry e);

  /// Označi početak fenofaze za sorte [places] (null: sve sorte u svim
  /// vinogradima); zamenjuje raniju oznaku iste faze ove godine za te sorte.
  Future<void> markPhase(String phase, DateTime date, {List<Place>? places});

  /// Obriši oznaku fenofaze za godinu [year], za jednu sortu ili (null) svuda.
  Future<void> clearPhase(String phase, int year, {Place? place});

  /// Posed sa svim vinogradima, parcelama i redovima.
  Holding holding();

  /// Sačuvaj vinograd (novi ako nema broj).
  Future<void> saveVineyard(Vineyard v);

  /// Obriši vinograd (ne može onaj sa stanicom).
  Future<void> deleteVineyard(int id);

  /// Promeni naziv poseda.
  Future<void> renameHolding(String name);

  /// Šta danas uraditi; [lang] je jezik aplikacije (sr ili en).
  TodayStatus today(String lang);

  /// Stranica sa izveštajem za organsku kontrolu; null: nema servera (primer).
  Uri? organicReportUri(String lang) => null;

  /// Biblioteka preparata, po vrsti i nazivu.
  List<Preparation> preparations();

  /// Sačuvaj preparat (novi ako nema broj).
  Future<void> savePreparation(Preparation p);

  Future<void> deletePreparation(int id);
}

/// Oznake fenofaze posle nove oznake za [places]: ranije oznake iste faze
/// te godine gube ta mesta, a oznaka bez ijednog mesta nestaje. Oznaka bez
/// mesta (stari upis) važi za sva mesta [all]. Isto radi i server.
List<JournalEntry> trimPhaseMarks(
    List<JournalEntry> journal, String phase, int year, List<Place> places, List<Place> all) {
  final out = <JournalEntry>[];
  for (final e in journal) {
    if (e.phase != phase || e.date.year != year) {
      out.add(e);
      continue;
    }
    if (places.isEmpty) continue;
    final had = e.places.isEmpty ? all : e.places;
    final left = had.where((p) => !places.contains(p)).toList();
    if (left.isEmpty) continue;
    out.add(left.length == had.length && e.places.isNotEmpty ? e : e.withPlaces(left));
  }
  return out;
}

/// Primer podaci u memoriji: zamišljen dan usred sezone.
class SampleRepository extends VineyardRepository {
  /// [demo]: posed sa dva vinograda i upisima po sortama (probna verzija).
  SampleRepository({DateTime? now, bool demo = false})
      : now = now ?? kSampleNow,
        super.base() {
    if (demo) {
      _holding = Holding(name: _holding.name, vineyards: [
        _holding.vineyards.single.copyWith(name: 'Gornji vinograd'),
        Vineyard(
          id: 2,
          name: 'Donji vinograd',
          rowSpacingM: 3,
          vineSpacingM: 1,
          varieties: const ['Panonija'],
          rows: [for (var i = 0; i < 16; i++) const VineRow(variety: 'Panonija', lengthM: 85, orientation: 'ns')],
        ),
      ]);
      _nextId = 3;
    }
    const sz = Place(1, 'Sremska zelenika'), pa = Place(1, 'Panonija'), dp = Place(2, 'Panonija');
    List<Place> at(List<Place> ps) => demo ? ps : const [];
    final d = DateTime(this.now.year, this.now.month, this.now.day);
    DateTime ago(int days) => d.subtract(Duration(days: days));
    _entries.addAll([
      JournalEntry(
        kind: Kinds.protection,
        date: ago(9),
        areaHa: 0.85,
        waterL: 300,
        places: at([sz, pa, dp]),
        items: [
          SprayItem.of(_samplePreps[3], amount: 1.2, areaHa: 0.85, waterL: 300),
          SprayItem.of(_samplePreps[8], amount: 1.7, areaHa: 0.85, waterL: 300),
        ],
      ),
      JournalEntry(kind: Kinds.greenPruning, date: ago(13), places: at([sz, pa])),
      JournalEntry(
        kind: Kinds.protection,
        date: ago(19),
        areaHa: 0.85,
        waterL: 300,
        places: at([sz, pa]),
        items: [
          SprayItem.of(_samplePreps[0], amount: 1.3, areaHa: 0.85, waterL: 300),
          SprayItem.of(_samplePreps[11], amount: 15, areaHa: 0.85, waterL: 300),
        ],
      ),
      JournalEntry(
          kind: Kinds.fertilizing,
          date: ago(40),
          areaHa: 0.85,
          items: [SprayItem.of(_samplePreps[_samplePreps.length - 4], amount: 17000, areaHa: 0.85, waterL: 0)],
          places: at([sz, pa])),
      JournalEntry(kind: Kinds.pruning, date: ago(110), places: at([sz, pa, dp])),
      // Fenofaze: korisnik označi početak u dnevniku.
      JournalEntry(kind: Kinds.observation, date: ago(105), phase: Phases.budbreak, places: at([sz, pa, dp])),
      JournalEntry(kind: Kinds.observation, date: ago(61), phase: Phases.flowering, places: at([sz])),
      JournalEntry(kind: Kinds.observation, date: ago(46), phase: Phases.fruitSet, places: at([sz])),
      JournalEntry(
          kind: Kinds.observation,
          date: ago(3),
          phase: Phases.veraison,
          note: 'Prve bobice menjaju boju',
          places: at([sz])),
      if (demo) ...[
        JournalEntry(kind: Kinds.observation, date: ago(56), phase: Phases.flowering, places: [pa, dp]),
        JournalEntry(kind: Kinds.observation, date: ago(41), phase: Phases.fruitSet, places: [pa, dp]),
        JournalEntry(kind: Kinds.observation, date: ago(7), places: [
          pa
        ], symptoms: const [
          Symptom(Targets.downy, Amounts.few),
          Symptom(Targets.powdery, Amounts.none),
        ]),
      ],
    ]);
    for (var i = 0; i < _entries.length; i++) {
      _entries[i] = _numbered(_entries[i]);
    }
    _weather = WeatherSummary.sample(this.now);
  }

  /// Primer je zamišljen usred sezone (šarak), da se vide svi prikazi.
  static final kSampleNow = DateTime(2026, 7, 28, 10, 30);

  @override
  final DateTime now;
  final List<JournalEntry> _entries = [];
  late final WeatherSummary _weather;

  @override
  bool get isSample => true;

  @override
  WeatherSummary weather() => _weather;

  late Holding _holding = _sampleHolding();
  int _nextId = 2;

  static Holding _sampleHolding() {
    // Vinograd obiđen telefonom: prve dve tačke su početak i kraj prvog reda.
    const walk = RowLayout(
      mode: BoundaryModes.walk,
      boundary: [
        GeoPoint(45.17905, 19.930100),
        GeoPoint(45.17985, 19.930194),
        GeoPoint(45.17987, 19.930800),
        GeoPoint(45.17960, 19.930854),
        GeoPoint(45.17962, 19.931580),
        GeoPoint(45.17903, 19.931513),
      ],
      rowSpacing: 2.5,
      vineSpacing: 1.25,
    );
    final main = walk.applyTo(const Vineyard(
      id: 1,
      name: 'Vinograd kod kuće',
      main: true,
      varieties: ['Sremska zelenika', 'Panonija'],
      cadastral: [
        CadastralParcel(municipality: 'Sremski Karlovci', number: '1234/5', areaM2: 6000, lat: 45.17950, lon: 19.93060),
        CadastralParcel(municipality: 'Sremski Karlovci', number: '1234/6', areaM2: 3200),
      ],
    ));
    final rows = [
      for (final (i, r) in main.rows.indexed)
        _withElevation(
            r.copyWith(variety: i < 20 ? 'Sremska zelenika' : 'Panonija', missing: const {6: 3, 11: 2, 24: 4}[i] ?? 0)),
    ];
    return Holding(name: 'Moj vinograd', vineyards: [main.copyWith(rows: rows)]);
  }

  /// Visina iz „karte terena“ za primer: raste ka severu.
  static VineRow _withElevation(VineRow r) {
    if (r.line.isEmpty || (r.elevStartM != null && r.elevEndM != null)) return r;
    double h(GeoPoint p) => ((118 + (p.lat - 45.179) * 9000 + (p.lon - 19.930) * 2000) * 10).round() / 10;
    return r.copyWith(elevStartM: () => h(r.line.first.$1), elevEndM: () => h(r.line.last.$2));
  }

  @override
  Holding holding() => _holding;

  @override
  Parcel parcel() {
    final h = _holding;
    return Parcel(
      name: h.name,
      areaHa: h.areaHa,
      cadastralAreaHa: h.cadastralAreaHa,
      vines: h.vines,
      rowCount: h.rowCount,
      vineyardCount: h.vineyards.length,
      varieties: h.varieties,
      stationOnline: _weather.station.online,
      lastDataMinutes: _weather.station.lastDataMinutes,
      copperUsedKgHa: _entries.where((e) => e.date.year == now.year).fold(0.0, (a, e) => a + e.copperKgHa),
      copperLimitKgHa: 4,
    );
  }

  @override
  Future<void> saveVineyard(Vineyard v) async {
    final id = v.id ?? _nextId++;
    final saved =
        v.copyWith(id: () => id, varieties: v.allVarieties, rows: [for (final r in v.rows) _withElevation(r)]);
    final list = [..._holding.vineyards];
    final i = list.indexWhere((x) => x.id == saved.id);
    i >= 0 ? list[i] = saved : list.add(saved);
    _holding = Holding(name: _holding.name, vineyards: list);
    notifyListeners();
  }

  @override
  Future<void> deleteVineyard(int id) async {
    final gone = _holding.vineyards.where((v) => v.id == id).firstOrNull;
    final rest = _holding.vineyards.where((v) => v.id != id).toList();
    if (gone == null || (gone.main && rest.isEmpty)) return;
    if (gone.main) {
      // Stanica i dnevnik prelaze na vinograd sa najmanjim brojem.
      final heir = rest.reduce((a, b) => a.id! <= b.id! ? a : b);
      rest[rest.indexOf(heir)] = heir.copyWith(main: true);
    }
    _holding = Holding(name: _holding.name, vineyards: rest);
    notifyListeners();
  }

  @override
  Future<void> renameHolding(String name) async {
    _holding = Holding(name: name, vineyards: _holding.vineyards);
    notifyListeners();
  }

  @override
  Future<void> clearPhase(String phase, int year, {Place? place}) async {
    final kept = trimPhaseMarks(_entries, phase, year, place == null ? const [] : [place], _holding.places);
    _entries
      ..clear()
      ..addAll(kept);
    notifyListeners();
  }

  @override
  List<JournalEntry> journal() {
    _entries.sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(_entries);
  }

  /// Primer: kao da je svaka viđena bolest bila najavljena nedelju dana ranije.
  @override
  Future<AccuracyReport> accuracy() async {
    final seen = journal().where((e) => e.symptoms.isNotEmpty).toList();
    if (seen.isEmpty) return const AccuracyReport();
    List<AccuracyScore> scores(Iterable<AccuracyCheck> checks, String hint) => [
          for (final d in Targets.all)
            if (checks.any((c) => c.symptom.disease == d))
              AccuracyScore(d,
                  hits: checks.where((c) => c.symptom.disease == d && c.verdict == 'hit').length, hint: hint),
        ];
    final places = <PlaceAccuracy>[];
    for (final p in _holding.places) {
      final checks = [
        for (final e in seen.where((e) => e.covers(p)))
          for (final s in e.symptoms)
            s.amount == Amounts.none
                ? AccuracyCheck(date: e.date, symptom: s, verdict: 'quiet')
                : AccuracyCheck(
                    date: e.date,
                    symptom: s,
                    verdict: 'hit',
                    level: RiskLevel.high,
                    riskFrom: e.date.subtract(const Duration(days: 9))),
      ];
      if (checks.isEmpty) continue;
      places.add(PlaceAccuracy(
          place: p,
          vineyardName: _holding.vineyard(p.vineyardId)?.name ?? '',
          diseases: scores(checks, ''),
          checks: checks));
    }
    return AccuracyReport(
        year: seen.first.date.year, diseases: scores(places.expand((p) => p.checks), 'few'), places: places);
  }

  int _nextEntry = 1;

  @override
  Future<void> add(JournalEntry e) async {
    _entries.add(e.id != null ? e : _numbered(e));
    notifyListeners();
  }

  JournalEntry _numbered(JournalEntry e) => JournalEntry(
        id: 's${_nextEntry++}',
        kind: e.kind,
        date: e.date,
        product: e.product,
        doseKgHa: e.doseKgHa,
        nShare: e.nShare,
        note: e.note,
        phase: e.phase,
        items: e.items,
        areaHa: e.areaHa,
        waterL: e.waterL,
        places: e.places,
        symptoms: e.symptoms,
      );

  @override
  Future<void> update(JournalEntry e) async {
    final i = _entries.indexWhere((x) => x.id == e.id);
    if (i < 0) return;
    if (e.phase != null) {
      final others = trimPhaseMarks([
        for (final x in _entries)
          if (x.id != e.id) x
      ], e.phase!, e.date.year, e.places, _holding.places);
      _entries
        ..clear()
        ..addAll([...others, e]);
    } else {
      _entries[i] = e;
    }
    notifyListeners();
  }

  @override
  Future<void> delete(JournalEntry e) async {
    _entries.removeWhere((x) => x.id == e.id);
    notifyListeners();
  }

  @override
  Future<void> markPhase(String phase, DateTime date, {List<Place>? places}) async {
    final ps = places ?? _holding.places;
    final kept = trimPhaseMarks(_entries, phase, date.year, ps, _holding.places);
    _entries
      ..clear()
      ..addAll(kept);
    await add(JournalEntry(kind: Kinds.observation, date: date, phase: phase, places: ps));
  }

  late List<Preparation> _preps = [for (final (i, p) in _samplePreps.indexed) p.withId(i + 1)];

  @override
  List<Preparation> preparations() => _preps;

  @override
  Future<void> savePreparation(Preparation p) async {
    final list = [..._preps];
    final i = p.id == null ? -1 : list.indexWhere((x) => x.id == p.id);
    if (i >= 0) {
      list[i] = p;
    } else {
      final id = list.fold(0, (a, x) => (x.id ?? 0) > a ? x.id! : a) + 1;
      list.add(p.withId(id, keepCode: false));
    }
    list.sort((a, b) {
      final c = PrepCategories.all.indexOf(a.category).compareTo(PrepCategories.all.indexOf(b.category));
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    _preps = list;
    notifyListeners();
  }

  @override
  Future<void> deletePreparation(int id) async {
    _preps = _preps.where((p) => p.id != id).toList();
    notifyListeners();
  }

  @override
  TodayStatus today(String lang) {
    final en = lang == 'en';
    final d = DateTime(now.year, now.month, now.day);
    final w = _weather;
    final rain = w.forecast.firstWhere((f) => f.rainMm >= 1, orElse: () => w.forecast.last);
    return TodayStatus(
      date: now,
      temperatureC: w.current.tempC,
      sky: w.forecast.isEmpty ? '' : w.forecast.first.sky,
      actionTitle: Message('advice.protect_before_rain',
          en ? 'Spray copper before the rain on Friday' : 'Zaštititi bakrom pre kiše u petak'),
      actionReason: Message(
          'advice.reason.downy_high',
          en
              ? 'High risk of downy mildew. Leaves were wet for 9 hours.'
              : 'Visok rizik od plamenjače. Lišće je bilo vlažno 9 sati.'),
      why: [
        Message(
            'risk.downy_mildew.primary_310',
            en
                ? 'Conditions for primary downy mildew infection are met (3-10 rule).'
                : 'Ispunjeni su uslovi za primarnu infekciju plamenjače (pravilo 3-10).'),
        Message(
            'protection.expired',
            en
                ? '9 days since the last spraying; new growth is not protected.'
                : 'Prošlo je 9 dana od tretmana; novi prirast nije zaštićen.'),
        Message(
            'advice.disclaimer',
            en
                ? 'The grower makes the spraying decision and is responsible for the organic certificate. Follow the product label.'
                : 'Odluku o tretmanu i odgovornost za organski sertifikat zadržava proizvođač. Pratite uputstvo sa etikete preparata.'),
      ],
      actionKind: Kinds.protection,
      actionProduct: Products.copper,
      risks: const [
        DiseaseRisk('downy_mildew', RiskLevel.high),
        DiseaseRisk('powdery_mildew', RiskLevel.medium),
        DiseaseRisk('grey_mould', RiskLevel.low),
      ],
      rainDate: rain.date.isBefore(d) ? d : rain.date,
      rainMm: rain.rainMm,
      leafWetHours: 9,
      protectedUntil: null,
      outlook: _sampleOutlook(en),
      window: _sampleWindow(en),
      places: [
        for (final (i, p) in _holding.places.indexed)
          PlaceAdvice(
            place: p,
            vineyardName: _holding.vineyard(p.vineyardId)?.name ?? '',
            phase: Phases.veraison,
            actionTitle: i == 0
                ? Message('advice.protect_before_rain',
                    en ? 'Spray copper before the rain on Friday' : 'Zaštititi bakrom pre kiše u petak')
                : Message('advice.monitor', en ? 'Check the leaves after the rain' : 'Pregledati lišće posle kiše'),
            actionReason: const Message('', ''),
            actionKind: i == 0 ? Kinds.protection : Kinds.observation,
            actionProduct: i == 0 ? Products.copper : null,
            risks: [
              DiseaseRisk('downy_mildew', i == 0 ? RiskLevel.high : RiskLevel.medium),
              const DiseaseRisk('powdery_mildew', RiskLevel.medium),
            ],
            protectedUntil: i == 0 ? null : d.add(const Duration(days: 3)),
            outlook: _sampleOutlook(en),
          ),
      ],
    );
  }
}

/// Primer prognoze rizika: kiša za tri dana, siva trulež u šarku.
extension on SampleRepository {
  SprayWindow _sampleWindow(bool en) => SprayWindow(
        DateTime(now.year, now.month, now.day + 1, 6),
        DateTime(now.year, now.month, now.day + 1, 9),
        Message(
            'outlook.window.conditions',
            en
                ? 'Wind up to 2 m/s, 16 to 20 °C, dry leaves and no rain for at least 4 h afterwards.'
                : 'Vetar do 2 m/s, 16 do 20 °C, suv list i bez kiše bar 4 h posle prskanja.'),
      );

  Outlook _sampleOutlook(bool en) {
    DateTime day(int i) => DateTime(now.year, now.month, now.day + i);
    const low = RiskLevel.low, medium = RiskLevel.medium, high = RiskLevel.high;
    const levels = [
      [high, medium, low],
      [low, medium, low],
      [low, low, low],
      [medium, low, high],
      [low, low, medium],
    ];
    return Outlook(
      days: [
        for (final (i, l) in levels.indexed)
          OutlookDay(day(i), [
            DiseaseRisk('downy_mildew', l[0]),
            DiseaseRisk('powdery_mildew', l[1]),
            DiseaseRisk('grey_mould', l[2]),
          ]),
      ],
      warning: OutlookWarning(
        date: day(3),
        actBy: day(2),
        disease: 'grey_mould',
        level: high,
        actionKind: 'spray',
        actionTitle: Message(
            'outlook.action.grey.title',
            en
                ? 'Protect the bunches ahead with a biological product (Bacillus or Aureobasidium) and thin leaves around them'
                : 'Zaštitite grozd unapred biološkim preparatom (Bacillus ili Aureobasidium) i proredite lišće oko grozda'),
        actionReason: Message(
            'outlook.reason.grey',
            en
                ? 'A biological product should be on the bunches before the wet period.'
                : 'Biološki preparat treba da bude na grozdu pre vlažnog perioda.'),
        why: [
          Message(
              'outlook.why.grey_mould',
              en
                  ? 'Forecast: a wet period of about 16 h favours grey mould.'
                  : 'Prognoza: vlažan period od oko 16 h pogoduje sivoj truleži.'),
        ],
        window: _sampleWindow(en),
      ),
    );
  }
}

/// Početna biblioteka za primer podatke (ista kao journal.DefaultLibrary na serveru).
const _samplePreps = [
  Preparation(
      code: 'bakar',
      name: 'Bakar-hidroksid',
      category: PrepCategories.disease,
      activeSubstance: 'bakar-hidroksid',
      copperPct: 50,
      doseHa: 1.5,
      phiDays: 21,
      targets: [Targets.downy],
      recipe: 'Proverite udeo bakra (Cu) na etiketi: od njega se računa bakar po hektaru.'),
  Preparation(
      name: 'Bakar-oksihlorid',
      category: PrepCategories.disease,
      activeSubstance: 'bakar-oksihlorid',
      copperPct: 50,
      doseHa: 1.5,
      phiDays: 21,
      targets: [Targets.downy],
      recipe: 'Proverite udeo bakra (Cu) na etiketi.'),
  Preparation(
      name: 'Bordovska čorba',
      category: PrepCategories.disease,
      activeSubstance: 'bakar-sulfat i kreč',
      copperPct: 20,
      doseHa: 4,
      phiDays: 21,
      targets: [Targets.downy],
      recipe: 'Gotova bordovska čorba ima oko 20 % bakra; proverite etiketu.'),
  Preparation(
      code: 'sumpor',
      name: 'Sumpor (kvašljivi)',
      category: PrepCategories.disease,
      activeSubstance: 'sumpor',
      concentrationPct: 0.4,
      phiDays: 5,
      targets: [Targets.powdery],
      recipe: 'Ne prskati iznad 30 °C (ožegotine na lišću). Primer: 1 kg na 250 L vode.'),
  Preparation(
      code: 'kalijum_bikarbonat',
      name: 'Kalijum-bikarbonat',
      category: PrepCategories.disease,
      activeSubstance: 'kalijum-hidrogenkarbonat',
      doseHa: 3,
      phiDays: 1,
      targets: [Targets.powdery, Targets.grey],
      recipe: 'Zamena za sumpor po vrućini.'),
  Preparation(
      code: 'bioloski_botritis',
      name: 'Biološki preparat protiv sive truleži',
      category: PrepCategories.disease,
      activeSubstance: 'Bacillus / Aureobasidium pullulans',
      targets: [Targets.grey],
      recipe: 'Dozu upišite sa etikete preparata koji koristite.'),
  Preparation(
      code: 'cos_oga',
      name: 'COS-OGA',
      category: PrepCategories.disease,
      unit: 'L',
      activeSubstance: 'COS-OGA',
      doseHa: 2,
      targets: [Targets.downy, Targets.powdery],
      recipe: 'Podstiče odbranu biljke; deluje preventivno.'),
  Preparation(
      name: 'Bacillus thuringiensis',
      category: PrepCategories.pest,
      activeSubstance: 'Bacillus thuringiensis',
      doseHa: 1,
      recipe: 'Protiv grožđanih moljaca, kada se pojave gusenice (pratite feromonske klopke).'),
  Preparation(
      name: 'Ekstrakt morskih algi',
      category: PrepCategories.foliar,
      unit: 'L',
      activeSubstance: 'alge (Ascophyllum nodosum)',
      doseHa: 2,
      recipe: 'Folijarna prihrana i biostimulator; može u isti rezervoar sa bakrom i sumporom.'),
  Preparation(
      name: 'Aminokiseline (biljnog porekla)',
      category: PrepCategories.foliar,
      unit: 'L',
      activeSubstance: 'aminokiseline',
      doseHa: 2,
      recipe: 'Upišite udeo azota (N) sa etikete, da se računa u prihranu.'),
  Preparation(
      name: 'Rastavić (preslica), čaj',
      category: PrepCategories.homemade,
      unit: 'L',
      activeSubstance: 'Equisetum arvense',
      concentrationPct: 20,
      recipe: 'Primer: 150 g suve (ili 1 kg sveže) preslice potopiti u 10 L vode 24 sata, kuvati 30 minuta, '
          'ohladiti i procediti. Prskati razblaženo 1 : 5. Jača otpornost lista; ne zamenjuje bakar i sumpor '
          'kod velikog rizika.'),
  Preparation(
      name: 'Kopriva, macerat',
      category: PrepCategories.homemade,
      unit: 'L',
      activeSubstance: 'Urtica dioica',
      nPct: 0.1,
      concentrationPct: 5,
      recipe: 'Primer: 1 kg sveže koprive (bez semena) na 10 L kišnice, 1 do 2 nedelje uz svakodnevno mešanje, '
          'dok ne prestane da peni. Procediti; na list prskati razblaženo 1 : 20.'),
  // Đubriva (tipičan sastav; korisnik ga ispravi sa deklaracije).
  Preparation(
      code: 'stajnjak',
      name: 'Stajnjak (zgoreli)',
      category: PrepCategories.fertilizer,
      doseHa: 20000,
      nPct: 0.5,
      pPct: 0.3,
      kPct: 0.6,
      caPct: 0.5,
      mgPct: 0.15,
      omPct: 20,
      recipe: 'Tipičan sastav; zavisi od vrste stoke i zrelosti. Upišite vrednosti iz analize ako je imate.'),
  Preparation(
      code: 'kompost',
      name: 'Kompost',
      category: PrepCategories.fertilizer,
      doseHa: 10000,
      nPct: 1,
      pPct: 0.5,
      kPct: 0.8,
      caPct: 2,
      mgPct: 0.3,
      omPct: 30,
      recipe: 'Tipičan sastav zrelog komposta; proverite deklaraciju ili analizu.'),
  Preparation(
      code: 'kokosije_pelet',
      name: 'Kokošiji pelet',
      category: PrepCategories.fertilizer,
      doseHa: 1500,
      nPct: 4,
      pPct: 3,
      kPct: 2.5,
      caPct: 8,
      mgPct: 0.8,
      omPct: 60,
      recipe: 'Upišite sastav sa deklaracije na džaku.'),
  Preparation(
      code: 'glistenjak',
      name: 'Glistenjak',
      category: PrepCategories.fertilizer,
      doseHa: 3000,
      nPct: 1.5,
      pPct: 1,
      kPct: 1,
      caPct: 2,
      mgPct: 0.5,
      omPct: 30,
      recipe: 'Upišite sastav sa deklaracije.'),
];
