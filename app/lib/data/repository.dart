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

  /// Sačuvaj naziv, dimenzije, sorte i položaj parcele.
  Future<void> updateParcel(Parcel p);

  /// Šta danas uraditi; [lang] je jezik aplikacije (sr ili en).
  TodayStatus today(String lang);
}

/// Primer podaci u memoriji: zamišljen dan usred sezone.
class SampleRepository extends VineyardRepository {
  SampleRepository({DateTime? now})
      : now = now ?? kSampleNow,
        super.base() {
    final d = DateTime(this.now.year, this.now.month, this.now.day);
    DateTime ago(int days) => d.subtract(Duration(days: days));
    _entries.addAll([
      JournalEntry(kind: Kinds.protection, date: ago(9), product: Products.sulfur, doseKgHa: 3),
      JournalEntry(kind: Kinds.greenPruning, date: ago(13)),
      JournalEntry(kind: Kinds.protection, date: ago(19), product: Products.copper, doseKgHa: 1.5),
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

  Parcel? _edited;

  @override
  Parcel parcel() {
    final base = Parcel(
      name: 'Moj vinograd',
      rows: 34,
      rowLengthM: 100,
      rowSpacingM: 2.5,
      vineSpacingM: 0.9,
      varieties: const ['Sremska zelenika', 'Panonija'],
      cadastralMunicipality: 'Sremski Karlovci',
      cadastralNumber: '1234/5',
      lat: 45.17950,
      lon: 19.93060,
      stationOnline: _weather.station.online,
      lastDataMinutes: _weather.station.lastDataMinutes,
      copperUsedKgHa: _entries
          .where((e) => e.date.year == now.year && Products.hasCopper(e.product))
          .fold(0.0, (a, e) => a + (e.doseKgHa ?? 0)),
      copperLimitKgHa: 4,
    );
    final e = _edited;
    if (e == null) return base;
    return base.edited(
      name: e.name,
      rows: e.rows,
      rowLengthM: e.rowLengthM,
      rowSpacingM: e.rowSpacingM,
      vineSpacingM: e.vineSpacingM,
      varieties: e.varieties,
      cadastralMunicipality: e.cadastralMunicipality,
      cadastralNumber: e.cadastralNumber,
      lat: e.lat,
      lon: e.lon,
    );
  }

  @override
  Future<void> updateParcel(Parcel p) async {
    _edited = p;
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
