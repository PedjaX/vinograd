import 'package:flutter/foundation.dart';

import 'models.dart';
import 'weather.dart';

/// Izvor podataka za aplikaciju. Za sada primer podaci u memoriji;
/// kasnije isto to dolazi sa Go servera.
class VineyardRepository extends ChangeNotifier {
  VineyardRepository({DateTime? now}) : now = now ?? kSampleNow {
    final d = DateTime(this.now.year, this.now.month, this.now.day);
    DateTime ago(int days) => d.subtract(Duration(days: days));
    _entries.addAll([
      JournalEntry(kind: Kinds.protection, date: ago(9), product: Products.sulfur, doseKgHa: 3),
      JournalEntry(kind: Kinds.greenPruning, date: ago(13)),
      JournalEntry(kind: Kinds.protection, date: ago(19), product: Products.copper, doseKgHa: 1.5),
      JournalEntry(kind: Kinds.fertilizing, date: ago(40), product: Fertilizer.manure.code, doseKgHa: 20000, nShare: 0.005),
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

  final DateTime now;
  final List<JournalEntry> _entries = [];
  late final WeatherSummary _weather;

  bool get isSample => true;

  WeatherSummary weather() => _weather;

  Parcel parcel() => Parcel(
        name: 'Moj vinograd',
        rows: 34,
        rowLengthM: 100,
        rowSpacingM: 2.5,
        varieties: const ['Sremska zelenika', 'Panonija'],
        stationOnline: _weather.station.online,
        lastDataMinutes: _weather.station.lastDataMinutes,
        copperUsedKgHa: _entries
            .where((e) => e.date.year == now.year && Products.hasCopper(e.product))
            .fold(0.0, (a, e) => a + (e.doseKgHa ?? 0)),
        copperLimitKgHa: 4,
      );

  /// Dnevnik, najnovije prvo.
  List<JournalEntry> journal() {
    _entries.sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(_entries);
  }

  JournalEntry? lastOf(String kind) {
    for (final e in journal()) {
      if (e.kind == kind) return e;
    }
    return null;
  }

  void add(JournalEntry e) {
    _entries.add(e);
    notifyListeners();
  }

  /// Označi početak fenofaze (zamenjuje raniju oznaku iste faze ove godine).
  void markPhase(String phase, DateTime date) {
    _entries.removeWhere((e) => e.phase == phase && e.date.year == date.year);
    add(JournalEntry(kind: Kinds.observation, date: date, phase: phase));
  }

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
