import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/data/models.dart';
import 'package:vinograd/data/weather.dart';
import 'package:vinograd/l10n/gen/app_localizations_sr.dart';
import 'package:vinograd/l10n/labels.dart';

WeatherSummary _at(DateTime now, double tMin) {
  final s = WeatherSummary.sample(now);
  return WeatherSummary(
    now: now,
    days: s.days,
    hours: s.hours,
    forecast: [ForecastDay(DateTime(now.year, now.month, now.day), tMin, tMin + 5, 0, 1)],
    station: s.station,
    seasonStart: s.seasonStart,
  );
}

JournalEntry _phase(DateTime d, String p) => JournalEntry(kind: Kinds.observation, date: d, phase: p);

List<WeatherWarning> _frost(WeatherSummary w, List<JournalEntry> j) =>
    w.warnings(null, frost: w.frostStage(j)).where((x) => x.kind == WarningKind.frost).toList();

void main() {
  test('zimi bez fenofaza: -8 nije upozorenje, -16 jeste', () {
    final dec = DateTime(2026, 12, 2, 21);
    expect(_at(dec, -8).frostStage(const []), FrostStage.dormant);
    expect(_frost(_at(dec, -8), const []), isEmpty);
    final w = _frost(_at(dec, -16), const []);
    expect(w.single.frost, FrostStage.dormant);
  });

  test('posle berbe u decembru loza miruje', () {
    final dec = DateTime(2026, 12, 2, 21);
    expect(_at(dec, -3).frostStage([_phase(DateTime(2026, 9, 10), Phases.harvest)]), FrostStage.dormant);
    final oct = DateTime(2026, 10, 20, 21);
    expect(_at(oct, -1).frostStage([_phase(DateTime(2026, 9, 10), Phases.harvest)]), FrostStage.afterHarvest);
  });

  test('u vegetaciji upozorava već na 0°', () {
    final may = DateTime(2027, 5, 2, 21);
    final j = [_phase(DateTime(2027, 4, 15), Phases.budbreak)];
    expect(_frost(_at(may, -0.5), j).single.frost, FrostStage.growing);
    expect(_at(DateTime(2027, 4, 1, 21), -1).frostStage(const []), FrostStage.swelling);
  });

  test('stanica: vreme od poslednjeg podatka i "-0"', () {
    final l = AppLocalizationsSr();
    expect(l.ago(-1), 'još nema podataka');
    expect(l.ago(14), 'pre 14 min');
    expect(l.ago(180), 'pre 3 h');
    expect(l.ago(3 * 24 * 60), 'pre 3 dana');
    expect(l.num0(-0.3), '0');
    expect(l.num1(-0.04), '0,0');
    expect(l.num0(-2.6), '-3');
    const st = StationHealth(id: 'x', batteryV: 6.3, solarV: 0, lastDataMinutes: -1, gaps30d: 0, longestGapHours: 0);
    expect(st.online, isFalse);
  });
}
