import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/remote_repository.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/data/weather.dart';
import 'package:vinograd/l10n/gen/app_localizations.dart';
import 'package:vinograd/screens/weather_screen.dart';
import 'package:vinograd/theme.dart';

import 'remote_repository_test.dart' show weatherJson;

/// Primer podaci sa zadatim poređenjem prognoze.
class _Repo extends SampleRepository {
  _Repo(this.fit);
  final ForecastFit? fit;

  @override
  WeatherSummary weather() {
    final w = super.weather();
    return WeatherSummary(
        now: w.now,
        days: w.days,
        hours: w.hours,
        forecast: w.forecast,
        station: w.station,
        seasonStart: w.seasonStart,
        forecastFit: fit);
  }
}

Future<void> show(WidgetTester tester, ForecastFit? fit) async {
  tester.view.physicalSize = const Size(360, 6000); // uzak telefon, ceo ekran odjednom
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AppScope(
    state: AppState(repository: _Repo(fit)),
    child: MaterialApp(
      theme: buildTheme(),
      locale: kDefaultLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const Scaffold(body: WeatherScreen()),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ispod prognoze piše dokle je stiglo poređenje', (tester) async {
    await show(tester, null);
    expect(find.textContaining('stanicom'), findsNothing);
    await show(tester, const ForecastFit(days: 5, minDays: 14));
    expect(find.textContaining('Upoređeno 5 od potrebnih 14 dana'), findsOneWidget);
    await show(tester,
        const ForecastFit(days: 20, minDays: 14, temp: true, humidity: true, tempErr: 1.82, tempErrCorrected: 0.9));
    expect(find.text('Temperatura je ispravljena prema stanici. Prosečna greška 0,9°, bez ispravke 1,8°.'),
        findsOneWidget);
    await show(tester, const ForecastFit(days: 20, minDays: 14, humidity: true, tempErr: 1.1, tempErrCorrected: 1.1));
    expect(find.textContaining('Vlažnost vazduha u prognozi je ispravljena'), findsOneWidget);
    await show(tester, const ForecastFit(days: 20, minDays: 14, tempErr: 1.1, tempErrCorrected: 1.1));
    expect(find.textContaining('ispravka sada nije potrebna'), findsOneWidget);
  });

  test('poređenje prognoze sa stanicom se čita sa servera', () {
    expect(weatherFromJson(weatherJson()).forecastFit, isNull); // stariji server ili nema prognoze
    final f = weatherFromJson({
      ...weatherJson(),
      'forecast_fit': {
        'days': 20,
        'min_days': 14,
        'temp': true,
        'humidity': false,
        'temp_err': 1.8,
        'temp_err_corrected': 0.9,
      },
    }).forecastFit!;
    expect((f.days, f.minDays, f.temp, f.humidity, f.tempErr, f.tempErrCorrected), (20, 14, true, false, 1.8, 0.9));
  });
}
