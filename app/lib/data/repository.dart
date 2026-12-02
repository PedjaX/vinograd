import 'package:flutter/foundation.dart';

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

  Future<void> add(JournalEntry e);

  /// Označi početak fenofaze (zamenjuje raniju oznaku iste faze ove godine).
  Future<void> markPhase(String phase, DateTime date);

  /// Obriši oznaku fenofaze za godinu [year].
  Future<void> clearPhase(String phase, int year);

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

  /// Biblioteka preparata, po vrsti i nazivu.
  List<Preparation> preparations();

  /// Sačuvaj preparat (novi ako nema broj).
  Future<void> savePreparation(Preparation p);

  Future<void> deletePreparation(int id);
}

/// Primer podaci u memoriji: zamišljen dan usred sezone.
class SampleRepository extends VineyardRepository {
  SampleRepository({DateTime? now})
      : now = now ?? kSampleNow,
        super.base() {
    final d = DateTime(this.now.year, this.now.month, this.now.day);
    DateTime ago(int days) => d.subtract(Duration(days: days));
    _entries.addAll([
      JournalEntry(
        kind: Kinds.protection,
        date: ago(9),
        areaHa: 0.85,
        waterL: 300,
        items: [
          SprayItem.of(_samplePreps[3], amount: 1.2, areaHa: 0.85, waterL: 300),
          SprayItem.of(_samplePreps[8], amount: 1.7, areaHa: 0.85, waterL: 300),
        ],
      ),
      JournalEntry(kind: Kinds.greenPruning, date: ago(13)),
      JournalEntry(
        kind: Kinds.protection,
        date: ago(19),
        areaHa: 0.85,
        waterL: 300,
        items: [
          SprayItem.of(_samplePreps[0], amount: 1.3, areaHa: 0.85, waterL: 300),
          SprayItem.of(_samplePreps[11], amount: 15, areaHa: 0.85, waterL: 300),
        ],
      ),
      JournalEntry(
          kind: Kinds.fertilizing, date: ago(40), product: Fertilizer.manure.code, doseKgHa: 20000, nShare: 0.005),
      JournalEntry(kind: Kinds.pruning, date: ago(110)),
      // Fenofaze: korisnik označi početak u dnevniku.
      JournalEntry(kind: Kinds.observation, date: ago(105), phase: Phases.budbreak),
      JournalEntry(kind: Kinds.observation, date: ago(61), phase: Phases.flowering),
      JournalEntry(kind: Kinds.observation, date: ago(46), phase: Phases.fruitSet),
      JournalEntry(kind: Kinds.observation, date: ago(3), phase: Phases.veraison, note: 'Prve bobice menjaju boju'),
    ]);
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
    const ns = Orientations.northSouth;
    return Holding(name: 'Moj vinograd', vineyards: [
      Vineyard(
        id: 1,
        name: 'Vinograd kod kuće',
        main: true,
        rowSpacingM: 2.5,
        vineSpacingM: 1.25,
        varieties: const ['Sremska zelenika', 'Panonija'],
        cadastral: const [
          CadastralParcel(
              municipality: 'Sremski Karlovci', number: '1234/5', areaM2: 6000, lat: 45.17950, lon: 19.93060),
          CadastralParcel(municipality: 'Sremski Karlovci', number: '1234/6', areaM2: 3200),
        ],
        rows: [
          for (var i = 0; i < 20; i++)
            const VineRow(variety: 'Sremska zelenika', vines: 80, orientation: ns, elevStartM: 118, elevEndM: 126),
          for (var i = 0; i < 14; i++)
            const VineRow(variety: 'Panonija', lengthM: 100, orientation: ns, elevStartM: 117, elevEndM: 124),
        ],
      ),
    ]);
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
    final saved = Vineyard(
      id: v.id ?? _nextId++,
      name: v.name,
      cadastral: v.cadastral,
      rowSpacingM: v.rowSpacingM,
      vineSpacingM: v.vineSpacingM,
      varieties: v.allVarieties,
      rows: v.rows,
      main: v.main,
    );
    final list = [..._holding.vineyards];
    final i = list.indexWhere((x) => x.id == saved.id);
    i >= 0 ? list[i] = saved : list.add(saved);
    _holding = Holding(name: _holding.name, vineyards: list);
    notifyListeners();
  }

  @override
  Future<void> deleteVineyard(int id) async {
    _holding = Holding(name: _holding.name, vineyards: _holding.vineyards.where((v) => v.id != id || v.main).toList());
    notifyListeners();
  }

  @override
  Future<void> renameHolding(String name) async {
    _holding = Holding(name: name, vineyards: _holding.vineyards);
    notifyListeners();
  }

  @override
  Future<void> clearPhase(String phase, int year) async {
    _entries.removeWhere((e) => e.phase == phase && e.date.year == year);
    notifyListeners();
  }

  @override
  List<JournalEntry> journal() {
    _entries.sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(_entries);
  }

  @override
  Future<void> add(JournalEntry e) async {
    _entries.add(e);
    notifyListeners();
  }

  @override
  Future<void> markPhase(String phase, DateTime date) async {
    _entries.removeWhere((e) => e.phase == phase && e.date.year == date.year);
    await add(JournalEntry(kind: Kinds.observation, date: date, phase: phase));
  }

  late List<Preparation> _preps = [
    for (final (i, p) in _samplePreps.indexed)
      Preparation(
        id: i + 1,
        code: p.code,
        name: p.name,
        category: p.category,
        unit: p.unit,
        activeSubstance: p.activeSubstance,
        copperPct: p.copperPct,
        nPct: p.nPct,
        doseHa: p.doseHa,
        concentrationPct: p.concentrationPct,
        phiDays: p.phiDays,
        targets: p.targets,
        recipe: p.recipe,
      ),
  ];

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
      list.add(Preparation(
        id: id,
        name: p.name,
        category: p.category,
        unit: p.unit,
        activeSubstance: p.activeSubstance,
        copperPct: p.copperPct,
        nPct: p.nPct,
        doseHa: p.doseHa,
        concentrationPct: p.concentrationPct,
        phiDays: p.phiDays,
        targets: p.targets,
        recipe: p.recipe,
      ));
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
];
