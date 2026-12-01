import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class AppLocalizationsSr extends AppLocalizations {
  AppLocalizationsSr([String locale = 'sr']) : super(locale);

  @override
  String get appTitle => 'Vinograd';

  @override
  String get navToday => 'Danas';

  @override
  String get navLog => 'Upiši';

  @override
  String get navJournal => 'Dnevnik';

  @override
  String get navParcel => 'Parcela';

  @override
  String get back => 'Nazad';

  @override
  String get todayDo => 'Danas uradi';

  @override
  String get done => 'Urađeno';

  @override
  String get why => 'Zašto?';

  @override
  String get diseaseRisk => 'Rizik od bolesti';

  @override
  String get riskLow => 'Nizak';

  @override
  String get riskMedium => 'Srednji';

  @override
  String get riskHigh => 'Visok';

  @override
  String get diseaseDownyMildew => 'Plamenjača';

  @override
  String get diseasePowderyMildew => 'Pepelnica';

  @override
  String get diseaseGreyMould => 'Siva trulež';

  @override
  String rainOn(String day) {
    return 'Kiša $day';
  }

  @override
  String millimeters(String value) {
    return '$value mm';
  }

  @override
  String get leafWet => 'Vlažan list';

  @override
  String hours(int value) {
    return '$value h';
  }

  @override
  String get protectionValid => 'Zaštita važi';

  @override
  String get protectionExpired => 'istekla';

  @override
  String untilDate(String date) {
    return 'do $date';
  }

  @override
  String get whatWasDone => 'Šta je urađeno?';

  @override
  String get otherWork => 'Ostali radovi';

  @override
  String get repeatLast => 'Ponovi isto kao prošli put';

  @override
  String lastTime(String date) {
    return 'Poslednji put $date';
  }

  @override
  String get journalKindRezidba => 'Rezidba';

  @override
  String get journalKindZelenaRezidba => 'Zelena rezidba';

  @override
  String get journalKindVezivanje => 'Vezivanje';

  @override
  String get journalKindDjubrenje => 'Đubrenje';

  @override
  String get journalKindZastita => 'Zaštita';

  @override
  String get journalKindObradaZemljista => 'Obrada zemljišta';

  @override
  String get journalKindKosenje => 'Košenje';

  @override
  String get journalKindNavodnjavanje => 'Navodnjavanje';

  @override
  String get journalKindBerba => 'Berba';

  @override
  String get journalKindZapazanje => 'Zapažanje';

  @override
  String get journalKindOstalo => 'Ostalo';

  @override
  String get sprayedWith => 'Čime je prskano?';

  @override
  String get productCopper => 'Bakar';

  @override
  String get productSulfur => 'Sumpor';

  @override
  String get productCopperSulfur => 'Bakar + sumpor';

  @override
  String get productOther => 'Drugo';

  @override
  String get howMuch => 'Koliko? (po hektaru)';

  @override
  String get less => 'Manje';

  @override
  String get more => 'Više';

  @override
  String get kgPerHa => 'kg/ha';

  @override
  String totalForParcel(String area, String total) {
    return 'Za celu parcelu ($area ha) to je $total kg.';
  }

  @override
  String get copperThisYear => 'Bakar ove godine';

  @override
  String copperOfLimit(String used, String limit) {
    return '$used od $limit kg/ha';
  }

  @override
  String copperLeft(String left) {
    return 'Svetlo zeleno je ovo prskanje. Ostaje još $left kg/ha.';
  }

  @override
  String get today => 'Danas';

  @override
  String get wholeParcel => 'Cela parcela';

  @override
  String get note => 'Beleška';

  @override
  String get noteHint => 'Npr. prskano samo donji deo';

  @override
  String get save => 'Sačuvaj';

  @override
  String get saved => 'Sačuvano u dnevnik';

  @override
  String doseWithUnit(String product, String dose) {
    return '$product, $dose kg/ha';
  }

  @override
  String get journalTitle => 'Dnevnik radova';

  @override
  String get journalEmpty => 'Još nema upisanih radova.';

  @override
  String get area => 'Površina';

  @override
  String rowsTimesLength(int rows, String length) {
    return '$rows redova × $length m';
  }

  @override
  String get station => 'Stanica';

  @override
  String get stationOk => 'Radi';

  @override
  String get stationOffline => 'Ne javlja se';

  @override
  String lastData(int minutes) {
    return 'Podatak pre $minutes min';
  }

  @override
  String get varieties => 'Sorte';

  @override
  String get recentWork => 'Poslednji radovi';

  @override
  String get mapPlaceholder => 'Mapa parcele i položaj stanice';

  @override
  String get editParcel => 'Izmeni parcelu';

  @override
  String get comingSoon => 'Ovo stiže uskoro.';

  @override
  String get language => 'Jezik';

  @override
  String get sampleData => 'Primer podaci, stanica još nije povezana.';

  @override
  String get yesterday => 'Juče';

  @override
  String get pickDate => 'Izaberi datum';

  @override
  String get fertWhich => 'Koje đubrivo?';

  @override
  String get fertManure => 'Stajnjak';

  @override
  String get fertChickenPellets => 'Kokošije, pelet';

  @override
  String get fertVermicompost => 'Glistenjak';

  @override
  String get fertCompost => 'Kompost';

  @override
  String get howMuchTonnes => 'Koliko? (tona po hektaru)';

  @override
  String get tPerHa => 't/ha';

  @override
  String totalForParcelTonnes(String area, String total) {
    return 'Za celu parcelu ($area ha) to je $total t.';
  }

  @override
  String get nitrogenShare => 'Azot (N) u đubrivu';

  @override
  String get nitrogenHint => 'Približna vrednost. Prepiši tačnu sa deklaracije ako je imaš.';

  @override
  String nitrogenAdded(String n) {
    return 'Uneto azota: $n kg N/ha';
  }

  @override
  String doseTonnes(String product, String dose) {
    return '$product, $dose t/ha';
  }
}

/// The translations for Serbian, using the Latin script (`sr_Latn`).
class AppLocalizationsSrLatn extends AppLocalizationsSr {
  AppLocalizationsSrLatn(): super('sr_Latn');


}
