import 'dart:math' as math;

import 'models.dart';

/// Jedan dan sa stanice (zbir ili prosek 15-minutnih zapisa).
class DayWeather {
  const DayWeather({
    required this.date,
    required this.tMin,
    required this.tMax,
    required this.tMean,
    required this.rainMm,
    required this.leafWetHours,
    required this.sunHours,
    required this.radiationKWh,
    required this.windMaxMs,
    required this.humidityMean,
    required this.et0Mm,
  });

  final DateTime date;
  final double tMin;
  final double tMax;
  final double tMean;
  final double rainMm;
  final double leafWetHours;

  /// Sati kada je zračenje bilo preko 120 W/m² (definicija sunčanog sata).
  final double sunHours;

  /// Ukupno sunčevo zračenje, kWh/m².
  final double radiationKWh;
  final double windMaxMs;
  final double humidityMean;
  final double et0Mm;

  /// Toplotna suma za dan: prosek min i max iznad 10 °C.
  double get gdd => math.max(0, (tMin + tMax) / 2 - kGddBase);
}

/// Jedan sat (za detalje na dodir).
class HourWeather {
  const HourWeather({
    required this.time,
    required this.tempC,
    required this.humidity,
    required this.dewPointC,
    required this.rainMm,
    required this.leafWetMin,
    required this.windMs,
    required this.radiationW,
  });

  final DateTime time;
  final double tempC;
  final double humidity;
  final double dewPointC;
  final double rainMm;
  final int leafWetMin;
  final double windMs;
  final double radiationW;
}

/// Dan iz prognoze.
class ForecastDay {
  const ForecastDay(this.date, this.tMin, this.tMax, this.rainMm, this.windMs, [this.sky = '']);
  final DateTime date;

  /// Vreme tog dana: clear, partly, cloudy, fog, rain, snow, storm ('' nepoznato).
  final String sky;
  final double tMin;
  final double tMax;
  final double rainMm;
  final double windMs;
}

/// Poređenje sačuvanih prognoza sa stanicom i ispravka prognoze.
class ForecastFit {
  const ForecastFit({
    required this.days,
    required this.minDays,
    this.temp = false,
    this.humidity = false,
    this.tempErr,
    this.tempErrCorrected,
  });

  /// Upoređeni dani i koliko ih treba da bi ispravka počela.
  final int days;
  final int minDays;

  /// Da li se ispravljaju temperatura i vlažnost.
  final bool temp;
  final bool humidity;

  /// Prosečna greška temperature bez ispravke i sa njom (null: premalo dana).
  final double? tempErr;
  final double? tempErrCorrected;
}

/// Stanje stanice: napajanje i prekidi u slanju.
class StationHealth {
  const StationHealth({
    required this.id,
    required this.batteryV,
    required this.solarV,
    required this.lastDataMinutes,
    required this.gaps30d,
    required this.longestGapHours,
  });

  final String id;

  /// null: stanica ne šalje napon (nema tog senzora).
  final double? batteryV;
  final double? solarV;
  final int lastDataMinutes;
  final int gaps30d;
  final double longestGapHours;

  /// Ispod ovoga baterija je slaba (olovna 6 V baterija iMETOS stanice).
  static const lowBatteryV = 6.0;
  bool get batteryOk => batteryV == null || batteryV! >= lowBatteryV;
  /// Stanica šalje podatke na 15–60 min, pa se tek posle 90 min smatra da ćuti.
  /// lastDataMinutes < 0: još nema nijednog podatka.
  bool get online => lastDataMinutes >= 0 && lastDataMinutes <= kStationQuietMin;
}

/// Pragovi, na jednom mestu da se lako podese.
const double kGddBase = 10;
const double kRainWarnMm = 20; // posle ovoliko kiše zaštitu treba proveriti
const double kRainWashMm = 25; // isto kao journal.WashOffRainMM na serveru
const double kHeatC = 35;
const double kSprayWindMs = 3;
const double kSulfurMaxC = 30; // sumpor iznad 30 °C može da ožeže list
// Posle ovoliko minuta bez podatka stanica "ne javlja se". Sakupljač pita
// FieldClimate na 45 minuta (dnevna kvota), pa podatak može biti star i ~1,5 h.
const int kStationQuietMin = 120;

/// Pragovi mraza po stanju loze (°C, najniža noćna temperatura).
const double kFrostGrowingC = 0; // mladi lastari, lišće
const double kFrostSwellingC = -2; // nabubrela okca pred pupanje
const double kFrostDormantC = -15; // zimsko mirovanje: tek jak mraz oštećuje okca i lozu

/// U kom je stanju loza kada stiže mraz; od toga zavisi prag i tekst upozorenja.
enum FrostStage { dormant, swelling, growing, afterHarvest }

extension FrostStageLimit on FrostStage {
  double get limitC => switch (this) {
        FrostStage.dormant => kFrostDormantC,
        FrostStage.swelling => kFrostSwellingC,
        FrostStage.growing || FrostStage.afterHarvest => kFrostGrowingC,
      };
}

/// Zbir za period.
class PeriodStats {
  const PeriodStats({
    required this.from,
    required this.to,
    required this.days,
    required this.rainMm,
    required this.rainDays,
    required this.tMean,
    required this.tMin,
    required this.tMax,
    required this.leafWetHours,
    required this.sunHours,
    required this.radiationKWh,
    required this.gdd,
    required this.hotDays,
    required this.et0Mm,
  });

  final DateTime from;
  final DateTime to;
  final int days;
  final double rainMm;
  final int rainDays;
  final double tMean;
  final double tMin;
  final double tMax;
  final double leafWetHours;
  final double sunHours;
  final double radiationKWh;
  final double gdd;
  final int hotDays;
  final double et0Mm;

  static PeriodStats of(List<DayWeather> d, DateTime from, DateTime to) {
    final n = d.isEmpty ? 1 : d.length;
    double sum(double Function(DayWeather) f) => d.fold(0.0, (a, x) => a + f(x));
    return PeriodStats(
      from: from,
      to: to,
      days: d.length,
      rainMm: sum((x) => x.rainMm),
      rainDays: d.where((x) => x.rainMm >= 1).length,
      tMean: sum((x) => x.tMean) / n,
      tMin: d.isEmpty ? 0 : d.map((x) => x.tMin).reduce(math.min),
      tMax: d.isEmpty ? 0 : d.map((x) => x.tMax).reduce(math.max),
      leafWetHours: sum((x) => x.leafWetHours),
      sunHours: sum((x) => x.sunHours),
      radiationKWh: sum((x) => x.radiationKWh),
      gdd: sum((x) => x.gdd),
      hotDays: d.where((x) => x.tMax > kHeatC).length,
      et0Mm: sum((x) => x.et0Mm),
    );
  }
}

/// Fenofaza sa datumima i vremenom u tom periodu.
class PhaseSpan {
  const PhaseSpan(this.phase, this.stats, {required this.ongoing});
  final String phase;
  final PeriodStats stats;
  final bool ongoing;
}

enum WarningKind { washedOff, rainWatch, heat, frost, sprayDay, noSprayDay }

class WeatherWarning {
  const WeatherWarning(this.kind, {this.date, this.value, this.value2, this.frost});
  final WarningKind kind;
  final FrostStage? frost;
  final DateTime? date;
  final double? value;
  final double? value2;

  bool get good => kind == WarningKind.sprayDay;
}

/// Sve vremenske podatke za ekran, izračunate iz dnevnih zapisa.
class WeatherSummary {
  WeatherSummary({
    required this.now,
    required this.days,
    required this.hours,
    required this.forecast,
    required this.station,
    required this.seasonStart,
    this.forecastFit,
  });

  final DateTime now;

  /// Dani od početka sezone do danas (danas uključen, do sada).
  final List<DayWeather> days;

  /// Poslednja 24 sata.
  final List<HourWeather> hours;
  final List<ForecastDay> forecast;

  /// null: prognoza se ne poredi (nema je, ili su primer podaci).
  final ForecastFit? forecastFit;
  final StationHealth station;
  final DateTime seasonStart;

  DateTime get today => DateTime(now.year, now.month, now.day);

  /// Poslednji izmereni sat (prazan sat ako stanica još ništa nije poslala).
  HourWeather get current => hours.isNotEmpty
      ? hours.last
      : HourWeather(time: now, tempC: 0, humidity: 0, dewPointC: 0, rainMm: 0, leafWetMin: 0, windMs: 0, radiationW: 0);

  /// Poslednji izmereni dan.
  DayWeather get todayWeather => days.isNotEmpty
      ? days.last
      : DayWeather(
          date: today,
          tMin: 0,
          tMax: 0,
          tMean: 0,
          rainMm: 0,
          leafWetHours: 0,
          sunHours: 0,
          radiationKWh: 0,
          windMaxMs: 0,
          humidityMean: 0,
          et0Mm: 0);

  /// Najviša temperatura danas: iz prognoze, a bez nje izmerena.
  double get todayMaxC => forecast.isNotEmpty ? forecast.first.tMax : todayWeather.tMax;

  double get rain24h => hours.fold(0.0, (a, h) => a + h.rainMm);
  double get leafWet24h => hours.fold(0, (a, h) => a + h.leafWetMin) / 60;

  /// Poslednjih [n] kalendarskih dana do danas; dan bez podataka ima 0 mm kiše
  /// (za grafikone kiše, da prekid u slanju ne pomeri dane).
  List<DayWeather> lastDays(int n) {
    final byDate = {for (final d in days) DateTime(d.date.year, d.date.month, d.date.day): d};
    return [
      for (var i = n - 1; i >= 0; i--)
        byDate[DateTime(today.year, today.month, today.day - i)] ??
            DayWeather(
                date: DateTime(today.year, today.month, today.day - i),
                tMin: 0,
                tMax: 0,
                tMean: 0,
                rainMm: 0,
                leafWetHours: 0,
                sunHours: 0,
                radiationKWh: 0,
                windMaxMs: 0,
                humidityMean: 0,
                et0Mm: 0),
    ];
  }

  double rainLast(int n) => lastDays(n).fold(0.0, (a, d) => a + d.rainMm);
  double get rainSeason => days.fold(0.0, (a, d) => a + d.rainMm);

  /// Kiša od datuma (uključujući taj dan, posle prskanja).
  double rainSince(DateTime date) {
    final from = DateTime(date.year, date.month, date.day);
    return days.where((d) => !d.date.isBefore(from)).fold(0.0, (a, d) => a + d.rainMm);
  }

  PeriodStats period(DateTime from, DateTime to) =>
      PeriodStats.of(days.where((d) => !d.date.isBefore(from) && !d.date.isAfter(to)).toList(), from, to);

  PeriodStats get season => period(seasonStart, today);

  /// Toplotna suma po danima, sabrana od početka sezone.
  List<double> get gddCumulative {
    var s = 0.0;
    return [for (final d in days) s += d.gdd];
  }

  double get gddTotal => gddCumulative.isEmpty ? 0 : gddCumulative.last;

  List<DayWeather> get frostDays => days.where((d) => d.tMin <= 0).toList();

  /// Fenofaze ove sezone iz dnevnika: svaka traje do početka sledeće ili do danas.
  List<PhaseSpan> phases(List<JournalEntry> journal) {
    final marks = journal
        .where((e) => e.phase != null && e.date.year == seasonStart.year && !e.date.isAfter(today))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final out = <PhaseSpan>[];
    for (var i = 0; i < marks.length; i++) {
      final from = marks[i].date;
      final last = i == marks.length - 1;
      final to = last ? today : marks[i + 1].date.subtract(const Duration(days: 1));
      out.add(PhaseSpan(marks[i].phase!, period(from, to), ongoing: last && marks[i].phase != Phases.harvest));
    }
    return out;
  }

  /// Stanje loze za upozorenje o mrazu, iz fenofaza upisanih ove godine.
  /// Bez upisa: zimi mirovanje, od marta do maja okca bubre.
  FrostStage frostStage(List<JournalEntry> journal) {
    final marks = journal.where((e) => e.phase != null && e.date.year == today.year && !e.date.isAfter(today)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    if (marks.isEmpty) {
      return today.month >= 3 && today.month <= 5 ? FrostStage.swelling : FrostStage.dormant;
    }
    if (marks.last.phase == Phases.harvest) {
      return today.month >= 11 ? FrostStage.dormant : FrostStage.afterHarvest;
    }
    return FrostStage.growing;
  }

  /// Upozorenja za danas i sledećih nekoliko dana.
  List<WeatherWarning> warnings(JournalEntry? lastSpray, {FrostStage frost = FrostStage.growing}) {
    final out = <WeatherWarning>[];
    if (lastSpray != null) {
      final r = rainSince(lastSpray.date);
      if (r >= kRainWashMm) {
        out.add(WeatherWarning(WarningKind.washedOff, date: lastSpray.date, value: r));
      } else if (r >= kRainWarnMm) {
        out.add(WeatherWarning(WarningKind.rainWatch, date: lastSpray.date, value: r));
      }
    }
    for (final f in forecast) {
      if (f.tMin <= frost.limitC) {
        out.add(WeatherWarning(WarningKind.frost, date: f.date, value: f.tMin, frost: frost));
        break;
      }
    }
    for (final f in forecast) {
      if (f.tMax > kHeatC) {
        out.add(WeatherWarning(WarningKind.heat, date: f.date, value: f.tMax));
        break;
      }
    }
    // Dan za prskanje: slab vetar sada i bez kiše danas i sutra.
    final dry = forecast.isNotEmpty && forecast.take(2).every((f) => f.rainMm < 1);
    final calm = current.windMs < kSprayWindMs;
    if (calm && dry) {
      out.add(WeatherWarning(WarningKind.sprayDay, value: current.windMs, value2: todayMaxC));
    } else if (forecast.isNotEmpty) {
      out.add(WeatherWarning(WarningKind.noSprayDay, value: current.windMs, value2: forecast.first.rainMm));
    }
    return out;
  }

  /// Primer: zamišljena sezona za vinograd u Sremu, do [now].
  /// Deterministički (isti brojevi pri svakom pokretanju).
  factory WeatherSummary.sample(DateTime now) {
    final rnd = math.Random(2026);
    final start = DateTime(now.year, 4, 1);
    final today = DateTime(now.year, now.month, now.day);
    final days = <DayWeather>[];

    // Posebni dani da primer pokaže sve prikaze.
    final rainEvents = <DateTime, double>{
      today.subtract(const Duration(days: 6)): 14.2,
      today.subtract(const Duration(days: 2)): 9.4,
      today.subtract(const Duration(days: 12)): 11.3,
    };
    final dryDays = {for (var i = 0; i < 2; i++) today.subtract(Duration(days: i))};

    for (var d = start; !d.isAfter(today); d = d.add(const Duration(days: 1))) {
      final doy = d.difference(DateTime(d.year)).inDays;
      final mean = 12.6 - 12.2 * math.cos(2 * math.pi * (doy - 18) / 365) + (rnd.nextDouble() - 0.5) * 5;
      final amp = 8 + rnd.nextDouble() * 5;
      var tMin = mean - amp / 2;
      var tMax = mean + amp / 2;
      if (d.month == 4 && d.day == 14) tMin = -1.2; // mraz
      if (d.month == 7 && d.day >= 15 && d.day <= 17) tMax = 35.6 + d.day - 15; // talas vrućine
      double rain;
      if (rainEvents.containsKey(d)) {
        rain = rainEvents[d]!;
      } else if (dryDays.contains(d) ||
          (d.isAfter(today.subtract(const Duration(days: 10))) &&
              d.isBefore(today.subtract(const Duration(days: 2))))) {
        rain = 0;
      } else {
        final p = d.month <= 6 ? 0.33 : 0.22;
        rain = rnd.nextDouble() < p ? (-math.log(1 - rnd.nextDouble()) * 7.5) : 0;
      }
      if (rain > 0) tMax -= 3;
      final sunHours = rain > 2 ? 2 + rnd.nextDouble() * 4 : 7 + rnd.nextDouble() * 5 + (d.month >= 6 ? 1.5 : 0);
      final double leafWet =
          rain > 0.5 ? 6 + rnd.nextDouble() * 10 : (rnd.nextDouble() < 0.45 ? rnd.nextDouble() * 5 : 0.0);
      days.add(DayWeather(
        date: d,
        tMin: _r1(tMin),
        tMax: _r1(tMax),
        tMean: _r1((tMin + tMax) / 2),
        rainMm: _r1(rain),
        leafWetHours: _r1(leafWet),
        sunHours: _r1(sunHours),
        radiationKWh: _r1(sunHours * 0.62 + 0.8),
        windMaxMs: _r1(2 + rnd.nextDouble() * 6),
        humidityMean: _r1(rain > 0 ? 80 + rnd.nextDouble() * 12 : 55 + rnd.nextDouble() * 20),
        et0Mm: _r1(math.max(0.5, 0.18 * mean + sunHours * 0.12)),
      ));
    }

    // Poslednja 24 sata, do sada.
    final hours = <HourWeather>[];
    final nowHour = DateTime(now.year, now.month, now.day, now.hour);
    for (var i = 23; i >= 0; i--) {
      final t = nowHour.subtract(Duration(hours: i));
      final h = t.hour + t.minute / 60;
      final temp = 23 - 7 * math.cos(2 * math.pi * (h - 4) / 24);
      final hum = 62 + 26 * math.cos(2 * math.pi * (h - 4) / 24);
      final rad = math.max(0.0, 880 * math.sin(math.pi * (h - 5.5) / 14.5));
      final wet = (h < 8 && h >= 1) ? 60 : (h >= 8 && h < 9 ? 30 : 0);
      hours.add(HourWeather(
        time: t,
        tempC: _r1(temp),
        humidity: _r1(hum),
        dewPointC: _r1(_dewPoint(temp, hum)),
        rainMm: 0,
        leafWetMin: wet + (h >= 0 && h < 1 ? 60 : 0),
        windMs: _r1(h > 11 && h < 19 ? 3.4 + math.sin(h) : 1.2 + (h % 3) * 0.2),
        radiationW: rad.roundToDouble(),
      ));
    }
    // Današnji dan: do sada, iz sati.
    final todayHours = hours.where((h) => !h.time.isBefore(today)).toList();
    final tt = todayHours.map((h) => h.tempC);
    days[days.length - 1] = DayWeather(
      date: today,
      tMin: tt.reduce(math.min),
      tMax: tt.reduce(math.max),
      tMean: _r1(tt.reduce((a, b) => a + b) / todayHours.length),
      rainMm: 0,
      leafWetHours: _r1(todayHours.fold(0, (a, h) => a + h.leafWetMin) / 60.0),
      sunHours: _r1(todayHours.where((h) => h.radiationW > 120).length.toDouble()),
      radiationKWh: _r1(todayHours.fold(0.0, (a, h) => a + h.radiationW) / 1000),
      windMaxMs: todayHours.map((h) => h.windMs).reduce(math.max),
      humidityMean: _r1(todayHours.fold(0.0, (a, h) => a + h.humidity) / todayHours.length),
      et0Mm: 2.1,
    );

    final forecast = [
      ForecastDay(today, 17, 31, 0, 1.8, 'clear'),
      ForecastDay(today.add(const Duration(days: 1)), 18, 33, 0, 2.4, 'partly'),
      ForecastDay(today.add(const Duration(days: 2)), 20, 36, 0, 2.0, 'clear'),
      ForecastDay(today.add(const Duration(days: 3)), 19, 27, 12, 5.6, 'storm'),
      ForecastDay(today.add(const Duration(days: 4)), 16, 25, 3, 4.1, 'rain'),
    ];

    return WeatherSummary(
      now: now,
      days: days,
      hours: hours,
      forecast: forecast,
      seasonStart: start,
      station: const StationHealth(
        id: '050171DA',
        batteryV: 6.4,
        solarV: 19.2,
        lastDataMinutes: 10,
        gaps30d: 1,
        longestGapHours: 5,
      ),
    );
  }
}

double _r1(double v) => (v * 10).roundToDouble() / 10;

/// Tačka rose (Magnusova formula).
double _dewPoint(double t, double rh) {
  const a = 17.62, b = 243.12;
  final g = math.log(rh / 100) + a * t / (b + t);
  return b * g / (a - g);
}
