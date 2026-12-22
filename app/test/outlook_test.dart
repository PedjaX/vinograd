import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/data/models.dart';
import 'package:vinograd/data/remote_repository.dart';
import 'package:vinograd/l10n/gen/app_localizations.dart';
import 'package:vinograd/screens/weather_screen.dart';
import 'package:vinograd/widgets/outlook_card.dart';

import 'remote_repository_test.dart' show todayJson;

Map<String, dynamic> _msg(String s) => {'key': 'k', 'text': s};

Map<String, dynamic> outlookJson({String level = 'medium', bool warning = true, String kind = 'spray', Object? window, Object? windowNote}) => {
      'note': null,
      'days': [
        for (final d in ['2027-05-12', '2027-05-13'])
          {
            'date': d,
            'risks': [
              {'disease': 'downy_mildew', 'level': d.endsWith('13') ? level : 'low', 'why': <Object>[]},
            ],
          },
      ],
      'warning': warning
          ? {
              'date': '2027-05-13',
              'act_by': '2027-05-12',
              'disease': 'downy_mildew',
              'level': level,
              'action_kind': kind,
              'action_title': _msg('Zaštitite bakrom'),
              'action_reason': _msg('Preostalo je 20 kg bakra'),
              'why': [_msg('Prognoza: kiša')],
              'window': window,
              'window_note': windowNote,
            }
          : null,
    };

Outlook? parse(Object? outlook) => todayFromJson({...todayJson('sr-Latn'), 'outlook': outlook}).outlook;

Future<void> show(WidgetTester tester, Outlook? o) => tester.pumpWidget(MaterialApp(
      locale: const Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: SingleChildScrollView(child: OutlookPanel(o))),
    ));

void main() {
  testWidgets('upozorenje: bolest, dan, mera i rok', (tester) async {
    tester.view.physicalSize = const Size(320, 800); // uzak telefon
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, parse(outlookJson()));
    expect(find.text('Upozorenje iz prognoze'), findsOneWidget);
    expect(find.text('Plamenjača: četvrtak, 13. maj'), findsOneWidget);
    expect(find.text('Zaštitite bakrom'), findsOneWidget);
    expect(find.text('Uradite najkasnije: sreda, 12. maj'), findsOneWidget);
  });

  testWidgets('najbolji termin: danas, sutra ili datum', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (date, text) in [
      ('2027-05-12', 'Danas od 6 do 9 h'),
      ('2027-05-13', 'Sutra od 6 do 9 h'),
      ('2027-05-14', 'Petak, 14. maj od 6 do 9 h'),
    ]) {
      await show(
          tester,
          parse(outlookJson(window: {
            'from': '${date}T06:00',
            'to': '${date}T09:00',
            'conditions': _msg('Vetar do 2 m/s'),
          })));
      expect(find.text('Najbolji termin za prskanje'), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      expect(find.text('Vetar do 2 m/s'), findsOneWidget);
    }
  });

  testWidgets('bez dobrog termina piše razlog, a bez podataka ništa', (tester) async {
    await show(tester, parse(outlookJson(windowNote: _msg('Nema dobrog termina'))));
    expect(find.text('Nema dobrog termina'), findsOneWidget);
    await show(tester, parse(outlookJson()));
    expect(find.text('Najbolji termin za prskanje'), findsNothing);
  });

  testWidgets('kad zaštita važi nema roka', (tester) async {
    await show(tester, parse(outlookJson(kind: 'monitor')));
    expect(find.textContaining('Uradite najkasnije'), findsNothing);
  });

  testWidgets('bez upozorenja: mirno ili važi današnji savet', (tester) async {
    await show(tester, parse(outlookJson(level: 'low', warning: false)));
    expect(find.text('Prognoza ne pokazuje nove uslove za bolesti.'), findsOneWidget);
    await show(tester, parse(outlookJson(warning: false)));
    expect(find.textContaining('Važi današnji savet'), findsOneWidget);
  });

  testWidgets('nedostupna prognoza se kaže, a ne prikazuje kao nizak rizik', (tester) async {
    await show(tester, parse(null));
    expect(find.textContaining('trenutno nije dostupna'), findsOneWidget);
  });

  testWidgets('zimi stoji razlog umesto tabele', (tester) async {
    await show(tester, parse({'days': <Object>[], 'warning': null, 'note': _msg('Loza miruje')}));
    expect(find.text('Loza miruje'), findsOneWidget);
    expect(find.byType(Table), findsNothing);
  });

  test('termin iz današnjeg saveta se čita odvojeno od upozorenja', () {
    final t = todayFromJson({
      ...todayJson('sr-Latn'),
      'window': {'from': '2027-05-12T17:00', 'to': '2027-05-12T19:00', 'conditions': _msg('Vetar do 2 m/s')},
    });
    expect(t.window!.from, DateTime(2027, 5, 12, 17));
    expect(t.windowNote, isNull);
    expect(todayFromJson({...todayJson('sr-Latn'), 'window_note': _msg('Nema')}).windowNote!.display, 'Nema');
    expect(todayFromJson(todayJson('sr-Latn')).window, isNull);
  });

  test('slaba kiša nije crtica', () {
    final l = lookupAppLocalizations(const Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'));
    expect(rainText(l, 0), '–');
    expect(rainText(l, 0.1), '< 1 mm');
    expect(rainText(l, 0.96), '< 1 mm');
    expect(rainText(l, 1), '1 mm');
    expect(rainText(l, 12.4), '12 mm');
  });
}
