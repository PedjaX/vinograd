// ignore: unused_import
import 'package:intl/intl.dart' as intl;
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
  String get navParcel => 'Vinograd';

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
  String get journalKindZastita => 'Prskanje';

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
  String get organicReport => 'Izveštaj za organsku kontrolu';

  @override
  String get organicReportHint => 'Godišnji pregled za štampu';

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
  String get sampleData => 'Primer podaci: zamišljen dan usred sezone. Stanica još nije povezana.';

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

  @override
  String get navWeather => 'Vreme';

  @override
  String get weatherTitle => 'Vreme u vinogradu';

  @override
  String stationLine(String id, int minutes) {
    return 'Stanica $id · podatak pre $minutes min';
  }

  @override
  String get weatherToday => 'Vreme danas';

  @override
  String get nowLabel => 'Sada';

  @override
  String get minMax => 'Najniža / najviša';

  @override
  String degreesPair(String min, String max) {
    return '$min° / $max°';
  }

  @override
  String degrees(String value) {
    return '$value°';
  }

  @override
  String get rain24h => 'Kiša 24 h';

  @override
  String get leafWet24h => 'Vlažan list 24 h';

  @override
  String hoursD(String value) {
    return '$value h';
  }

  @override
  String get moreWeather => 'Sve o vremenu';

  @override
  String get warnings => 'Upozorenja';

  @override
  String get warnWashedOff => 'Kiša je sprala zaštitu';

  @override
  String warnWashedOffBody(String date, String mm) {
    return 'Od prskanja $date palo je $mm mm. Preko 25 mm zaštita više ne važi.';
  }

  @override
  String get warnRainWatch => 'Proveri zaštitu';

  @override
  String warnRainWatchBody(String date, String mm) {
    return 'Od prskanja $date palo je $mm mm. Od 20 mm zaštita slabi, preko 25 mm je sprana.';
  }

  @override
  String warnHeat(String day) {
    return 'Vrućina: $day';
  }

  @override
  String warnHeatBody(String t) {
    return 'Očekuje se do $t°. Sumpor po vrućini ne prskati; ako je suvo, loza trpi.';
  }

  @override
  String warnFrost(String day) {
    return 'Mraz: $day';
  }

  @override
  String warnFrostBody(String t) {
    return 'Noću do $t°. Mladi lastari mogu da izmrznu.';
  }

  @override
  String warnFrostBodyDormant(String t) {
    return 'Noću do $t°. Loza miruje, ali ovako jak mraz može da ošteti okca i stablo.';
  }

  @override
  String warnFrostBodySwelling(String t) {
    return 'Noću do $t°. Nabubrela okca mogu da stradaju.';
  }

  @override
  String warnFrostBodyAutumn(String t) {
    return 'Noću do $t°. Rani mraz može da ošteti lišće i nesazrelu lozu.';
  }

  @override
  String get warnSprayDay => 'Danas je dobar dan za prskanje';

  @override
  String warnSprayDayBody(String wind) {
    return 'Vetar $wind m/s, bez kiše danas i sutra.';
  }

  @override
  String warnSprayHot(String t) {
    return 'Prskaj ujutru: posle podne do $t°, a sumpor preko 30° može da ožeže list.';
  }

  @override
  String get warnNoSprayDay => 'Danas nije dan za prskanje';

  @override
  String warnNoSprayDayBody(String wind) {
    return 'Vetar $wind m/s ili kiša danas ili sutra. Za prskanje vetar treba da je ispod 3 m/s.';
  }

  @override
  String get rainSection => 'Kiša';

  @override
  String get days7 => '7 dana';

  @override
  String get days14 => '14 dana';

  @override
  String get days30 => '30 dana';

  @override
  String sinceSeason(String date) {
    return 'Od $date';
  }

  @override
  String get rainChart => 'Kiša po danima, poslednjih 30 dana';

  @override
  String get sinceSpray => 'Kiša od poslednjeg prskanja';

  @override
  String get sinceSprayShort => 'Kiša od prskanja';

  @override
  String get sprayOk => 'Zaštita drži';

  @override
  String get sprayWatch => 'Zaštita slabi';

  @override
  String get sprayWashed => 'Zaštita sprana';

  @override
  String get sprayScaleHint => 'Do 20 mm zaštita drži. Od 20 mm slabi, preko 25 mm je sprana.';

  @override
  String get noSprayYet => 'Ove godine još nije prskano.';

  @override
  String get phasesSection => 'Fenofaze';

  @override
  String get phasesHint => 'Dodirni fazu da vidiš kakvo je vreme bilo dok je trajala.';

  @override
  String get phaseBudbreak => 'Pupanje';

  @override
  String get phaseFlowering => 'Cvetanje';

  @override
  String get phaseFruitSet => 'Zametanje bobica';

  @override
  String get phaseVeraison => 'Šarak';

  @override
  String get phaseHarvest => 'Berba';

  @override
  String phaseRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String phaseOngoing(String from) {
    return 'od $from, traje';
  }

  @override
  String daysCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n dana',
      one: '$n dan',
    );
    return '$_temp0';
  }

  @override
  String get phaseNow => 'SADA';

  @override
  String get markPhase => 'Označi početak faze';

  @override
  String get markPhaseHint => 'Koja faza je počela danas?';

  @override
  String phaseMarked(String phase) {
    return 'Upisano u dnevnik: $phase';
  }

  @override
  String phaseStarted(String phase) {
    return 'Počela faza: $phase';
  }

  @override
  String get weatherInPhase => 'Vreme u ovoj fazi';

  @override
  String get statRain => 'Kiša';

  @override
  String get statRainDays => 'Kišnih dana';

  @override
  String get statTempMean => 'Prosečna temperatura';

  @override
  String get statLeafWet => 'Vlažan list';

  @override
  String get statSun => 'Sunce';

  @override
  String get statRadiation => 'Sunčevo zračenje';

  @override
  String get statGdd => 'Toplotna suma';

  @override
  String get statHotDays => 'Dani preko 35°';

  @override
  String get statEt0 => 'Isparavanje (ET0)';

  @override
  String kwh(String value) {
    return '$value kWh/m²';
  }

  @override
  String gddValue(String value) {
    return '$value °C';
  }

  @override
  String get tipBudbreak => 'Dok su lastari mladi, najveća opasnost je mraz.';

  @override
  String get tipFlowering => 'Kiša i hladno u cvetanju smanjuju oplodnju, pa grozd bude rehuljav.';

  @override
  String get tipFruitSet => 'Do zatvaranja grozda bobice su najosetljivije na plamenjaču i pepelnicu.';

  @override
  String get tipVeraison => 'U šarku je najvažnija kiša: mnogo kiše posle suše vodi pucanju bobica i sivoj truleži.';

  @override
  String get tipHarvest => 'Kiša pred berbu razvodnjava šećer i širi sivu trulež.';

  @override
  String get gddSection => 'Toplotna suma';

  @override
  String get gddExplain => 'Zbir toplih stepeni iznad 10 °C od 1. aprila. Što je veći, loza je dalje odmakla. Kad se skupi istorija, videće se poređenje sa prošlom godinom.';

  @override
  String gddTodayAdd(String value) {
    return '+$value danas';
  }

  @override
  String get forecastSection => 'Prognoza';

  @override
  String get seasonSection => 'Sezona ukratko';

  @override
  String get frostDays => 'Mrazni dani';

  @override
  String frostLast(String date, String t) {
    return 'poslednji $date, $t°';
  }

  @override
  String get stationSection => 'Stanje stanice';

  @override
  String get battery => 'Baterija';

  @override
  String get batteryGood => 'Dobra';

  @override
  String get batteryLow => 'Slaba';

  @override
  String get solarPanel => 'Solarni panel';

  @override
  String get solarCharging => 'Puni';

  @override
  String get solarIdle => 'Ne puni (noć ili oblačno)';

  @override
  String volts(String value) {
    return '$value V';
  }

  @override
  String get lastDataLabel => 'Poslednji podatak';

  @override
  String minutesAgo(int minutes) {
    return 'pre $minutes min';
  }

  @override
  String hoursAgo(int hours) {
    return 'pre $hours h';
  }

  @override
  String daysAgo(int days) {
    return 'pre $days dana';
  }

  @override
  String get noDataYet => 'još nema podataka';

  @override
  String get gaps30 => 'Prekidi u 30 dana';

  @override
  String gapsValue(int n, String h) {
    return '$n, najduži $h h';
  }

  @override
  String get noGaps => 'Nije bilo';

  @override
  String get hourlyDetails => 'Detalji po satu';

  @override
  String get hourlyTitle => 'Poslednja 24 sata';

  @override
  String get colHour => 'Sat';

  @override
  String get colTemp => 'Temp.';

  @override
  String get colHumidity => 'Vlaga';

  @override
  String get colDew => 'Rosa';

  @override
  String get colRain => 'Kiša';

  @override
  String get colLeaf => 'List';

  @override
  String get colWind => 'Vetar';

  @override
  String get colSun => 'Sunce';

  @override
  String get hourlyLegend => 'Vlaga: vlažnost vazduha u %. Rosa: tačka rose u °C. List: minuta vlažnog lista u satu. Vetar u m/s. Sunce: zračenje u W/m².';

  @override
  String get hourlySwipe => 'Povucite tabelu levo-desno za ostale kolone.';

  @override
  String get loading => 'Učitavam podatke iz vinograda…';

  @override
  String get loadError => 'Server nije dostupan. Proverite da li Docker Desktop radi, pa pokušajte ponovo.';

  @override
  String get retry => 'Pokušaj ponovo';

  @override
  String notSaved(String error) {
    return 'Nije sačuvano: $error';
  }

  @override
  String get noForecast => 'Prognoza';

  @override
  String get forecastMissing => 'Prognoza trenutno nije dostupna. Proverite internet vezu računara.';

  @override
  String forecastLearning(int days, int need) {
    return 'Prognoza se poredi sa stanicom. Upoređeno $days od potrebnih $need dana, zatim počinje ispravka temperature i vlažnosti.';
  }

  @override
  String forecastCorrected(String err, String raw) {
    return 'Temperatura je ispravljena prema stanici. Prosečna greška $err°, bez ispravke $raw°.';
  }

  @override
  String get forecastCorrectedHumidity => 'Vlažnost vazduha u prognozi je ispravljena prema stanici.';

  @override
  String forecastNoCorrection(String raw) {
    return 'Prognoza je upoređena sa stanicom i ispravka sada nije potrebna. Prosečna greška temperature $raw°.';
  }

  @override
  String get phaseShoots => 'Lastari 10 cm';

  @override
  String get tipShoots => 'Lastari od 10 cm su osetljivi na plamenjaču: kiša od 10 mm pri 10 °C može da izazove prvu zarazu (pravilo 3-10).';

  @override
  String get noPhasesYet => 'Još nema označenih faza ove sezone. Kada faza počne, označite je ovde ili na ekranu Vinograd.';

  @override
  String phasesThisSeason(String year) {
    return 'Fenofaze, sezona $year';
  }

  @override
  String get phasesWhy => 'Novu fazu upišite u Upiši → Fenofaza. Ovde dodirnite datum da ga promenite ili obrišete. Od faza zavise procena bolesti i saveti.';

  @override
  String get phaseNotMarked => 'nije označeno';

  @override
  String phaseMarkedOn(String phase, String date) {
    return 'Upisano: $phase, $date';
  }

  @override
  String phaseStartedOn(String date) {
    return 'Počela je $date. Izaberite drugi dan ako treba ispraviti.';
  }

  @override
  String get phaseWhenStarted => 'Kada je počela?';

  @override
  String get shootsHint => 'Označite dan kada su lastari dugi oko 10 cm (3 do 4 lista).';

  @override
  String get otherDay => 'Drugi dan…';

  @override
  String get phaseRemove => 'Obriši oznaku';

  @override
  String phaseRemoved(String phase) {
    return 'Obrisana oznaka: $phase';
  }

  @override
  String get areaNotEntered => 'Upišite redove i razmak';

  @override
  String get noVarieties => 'Još nema upisanih sorti.';

  @override
  String cadastralMunicipalityShort(String name) {
    return 'KO $name';
  }

  @override
  String get openInMaps => 'Otvori u Google mapama';

  @override
  String get fixFields => 'Proverite polja označena crveno.';

  @override
  String get badNumber => 'Upišite broj, na primer 2,5';

  @override
  String get rowsUnit => 'redova';

  @override
  String get rowLength => 'Dužina jednog reda';

  @override
  String get rowSpacing => 'Razmak između redova';

  @override
  String get rowSpacingHint => 'na primer 2,5';

  @override
  String get vineSpacing => 'Razmak čokota u redu';

  @override
  String get optional => 'nije obavezno';

  @override
  String get removeVariety => 'Ukloni sortu';

  @override
  String get addVariety => 'Nova sorta';

  @override
  String get addVarietyHint => 'na primer Tamjanika';

  @override
  String get add => 'Dodaj';

  @override
  String get cadastralMunicipality => 'Katastarska opština';

  @override
  String get cadastralMunicipalityHint => 'na primer Sremski Karlovci';

  @override
  String get cadastralNumber => 'Broj katastarske parcele';

  @override
  String get coordinates => 'Koordinate sa Google mapa';

  @override
  String get coordinatesHelp => 'Telefon: u Google mapama dugo pritisnite sredinu parcele i kopirajte brojeve iz polja za pretragu. Računar: desni klik na parcelu, pa klik na brojeve. Zatim ih nalepite ovde.';

  @override
  String get coordinatesInvalid => 'Ne prepoznajem koordinate. Primer: 45.17950, 19.93060';

  @override
  String get checkOnMap => 'Proveri na mapi';

  @override
  String get cadastreNote => 'Granice parcela iz katastra za sada ne mogu da se preuzmu same, jer RGZ nema javni servis za to. Površinu prepišite iz lista nepokretnosti, a položaj iz Google mapa.';

  @override
  String get renameHolding => 'Promeni naziv poseda';

  @override
  String get holdingName => 'Naziv poseda';

  @override
  String get planted => 'Zasađeno';

  @override
  String ofCadastral(String ha, String percent) {
    return 'od $ha ha parcela ($percent%)';
  }

  @override
  String rowsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n redova',
      few: '$n reda',
      one: '$n red',
    );
    return '$_temp0';
  }

  @override
  String vinesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n čokota',
      few: '$n čokota',
      one: '$n čokot',
    );
    return '$_temp0';
  }

  @override
  String get vineyardsSection => 'Vinogradi';

  @override
  String get addVineyard => 'Dodaj vinograd';

  @override
  String get editVineyard => 'Vinograd';

  @override
  String get deleteVineyard => 'Obriši vinograd';

  @override
  String deleteVineyardQuestion(String name) {
    return 'Obrisati vinograd „$name“?';
  }

  @override
  String get deleteVineyardHint => 'Brišu se njegovi redovi i parcele. Dnevnik ostaje.';

  @override
  String deleteMainVineyardHint(String other) {
    return 'Brišu se njegovi redovi i parcele. Stanica, dnevnik i fenofaze prelaze na vinograd „$other“.';
  }

  @override
  String get cancel => 'Odustani';

  @override
  String get delete => 'Obriši';

  @override
  String get vineyardDeleted => 'Vinograd je obrisan';

  @override
  String get vineyardSaved => 'Vinograd je sačuvan';

  @override
  String get noCadastralShort => 'Katastarske parcele nisu upisane';

  @override
  String get vineyardName => 'Naziv vinograda';

  @override
  String get vineyardNameHint => 'na primer Vinograd kod kuće';

  @override
  String get nameRequired => 'Upišite naziv.';

  @override
  String get spacingSection => 'Razmaci';

  @override
  String get vineSpacingHint => 'na primer 1,2';

  @override
  String rowsSection(int n) {
    return 'Redovi ($n)';
  }

  @override
  String get noRows => 'Još nema upisanih redova. Redove sa istim podacima upišite odjednom.';

  @override
  String rowSingle(int n) {
    return 'Red $n';
  }

  @override
  String rowRange(int from, int to) {
    return 'Redovi $from–$to';
  }

  @override
  String get addRows => 'Dodaj redove';

  @override
  String get editRows => 'Izmeni redove';

  @override
  String get cadastralSection => 'Katastarske parcele';

  @override
  String get noCadastral => 'Upišite parcele na kojima je vinograd, sa površinom iz katastra, da bi se videlo koliko je zasađeno.';

  @override
  String get addCadastral => 'Dodaj katastarsku parcelu';

  @override
  String get cadastralParcel => 'Katastarska parcela';

  @override
  String get cadastralUnnamed => 'Parcela bez broja';

  @override
  String get removeCadastral => 'Ukloni parcelu';

  @override
  String get cadastralArea => 'Površina parcele';

  @override
  String get cadastralAreaHint => 'Iz lista nepokretnosti, u kvadratnim metrima (1 ar = 100 m², 1 ha = 10.000 m²).';

  @override
  String areaM2(String m2) {
    return '$m2 m²';
  }

  @override
  String get sizeRows => 'Redova';

  @override
  String get sizeVines => 'Čokota';

  @override
  String get sizeLength => 'Dužina (prosečan red)';

  @override
  String get sizeWidth => 'Širina (redovi × razmak)';

  @override
  String get sizePlanted => 'Zasađeno';

  @override
  String get sizeCadastral => 'Površina parcela';

  @override
  String plantedShare(String percent) {
    return 'Vinograd zauzima $percent% površine parcela.';
  }

  @override
  String get sizeHow => 'Upišite razmak između redova i redove; dužina, širina i površina se računaju same.';

  @override
  String get rowNeedsLengthOrVines => 'Upišite dužinu reda ili broj čokota.';

  @override
  String get rowNeedsVineSpacing => 'Bez dužine reda treba upisati razmak čokota u redu (na prethodnom ekranu).';

  @override
  String get rowCountInvalid => 'Upišite koliko redova dodajete (1 do 1000).';

  @override
  String rowRangeInvalid(int n) {
    return 'Redovi moraju biti od 1 do $n, a „od“ ne veći od „do“.';
  }

  @override
  String computedLength(String m) {
    return 'Dužina reda: $m m';
  }

  @override
  String computedVines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'U redu je oko $n čokota',
      few: 'U redu su oko $n čokota',
      one: 'U redu je oko $n čokot',
    );
    return '$_temp0';
  }

  @override
  String get howManyRows => 'Koliko redova';

  @override
  String get howManyRowsHint => 'Redovi sa istim podacima upisuju se odjednom; kasnije svaki može da se izmeni.';

  @override
  String get fromRow => 'Od reda';

  @override
  String get toRow => 'Do reda';

  @override
  String get rangeHint => 'Izmena važi za sve redove od–do. Za jedan red upišite isti broj u oba polja.';

  @override
  String get variety => 'Sorta';

  @override
  String get varietyInRows => 'Sorta u ovim redovima';

  @override
  String get rowSize => 'Dužina reda';

  @override
  String get vinesPerRow => 'Broj čokota u redu';

  @override
  String lengthOrVinesHint(String spacing) {
    return 'Dovoljno je jedno: dužina se računa iz broja čokota × $spacing m, i obrnuto.';
  }

  @override
  String get lengthOrVinesNoSpacing => 'Upišite dužinu reda. Ako upišete razmak čokota, dovoljan je i broj čokota.';

  @override
  String get orientationSection => 'Pravac reda';

  @override
  String get orientationUnknown => 'ne znam';

  @override
  String get orientNs => 'sever–jug';

  @override
  String get orientNesw => 'severoistok–jugozapad';

  @override
  String get orientEw => 'istok–zapad';

  @override
  String get orientSenw => 'jugoistok–severozapad';

  @override
  String get orientNsShort => 'S–J';

  @override
  String get orientNeswShort => 'SI–JZ';

  @override
  String get orientEwShort => 'I–Z';

  @override
  String get orientSenwShort => 'JI–SZ';

  @override
  String get elevationSection => 'Nadmorska visina';

  @override
  String get elevStart => 'Početak reda';

  @override
  String get elevEnd => 'Kraj reda';

  @override
  String get elevationHint => 'U metrima; nije obavezno. Na Google mapama: sloj „Teren“ ili aplikacija za GPS.';

  @override
  String get deleteRows => 'Obriši ove redove';

  @override
  String get apply => 'Primeni';

  @override
  String get sprayWhere => 'Gde ste prskali?';

  @override
  String sprayArea(String area) {
    return 'Poprskano $area ha';
  }

  @override
  String get sprayAreaLabel => 'Poprskana površina';

  @override
  String get sprayAreaMissing => 'Upišite poprskanu površinu, da bi se izračunala doza po hektaru.';

  @override
  String get waterTitle => 'Koliko vode?';

  @override
  String waterPerHa(String value) {
    return 'To je $value L vode po hektaru.';
  }

  @override
  String get waterHint => 'Ukupno za ovo prskanje. Ako ste rezervoar punili više puta, saberite.';

  @override
  String get tankTitle => 'Šta je u rezervoaru?';

  @override
  String get tankEmpty => 'Dodajte bar jedan preparat.';

  @override
  String get addPreparation => 'Dodaj preparat';

  @override
  String get amountLabel => 'Koliko ste stavili';

  @override
  String get removeItem => 'Ukloni iz rezervoara';

  @override
  String sprayConcentration(String value) {
    return '$value % u vodi';
  }

  @override
  String sprayCopper(String value) {
    return 'bakar $value kg/ha';
  }

  @override
  String sprayNitrogen(String value) {
    return 'azot $value kg/ha';
  }

  @override
  String sprayWaterLine(String water, String perHa, String area) {
    return 'Voda $water L ($perHa L/ha), $area ha';
  }

  @override
  String andMore(String first, String count) {
    return '$first i još $count';
  }

  @override
  String get pickPreparation => 'Izaberite preparat';

  @override
  String get editLibrary => 'Uredi spisak preparata';

  @override
  String get suggestedAmount => 'Količina je predlog iz spiska preparata. Proverite etiketu.';

  @override
  String get noDiseaseProtection => 'Ovo prskanje se ne računa kao zaštita od bolesti (nema preparata označenog za plamenjaču, pepelnicu ili sivu trulež).';

  @override
  String get catDisease => 'Zaštita od bolesti';

  @override
  String get catPest => 'Zaštita od štetočina';

  @override
  String get catFoliar => 'Folijarna prihrana i biostimulatori';

  @override
  String get catHomemade => 'Domaći biljni preparati';

  @override
  String get catOther => 'Ostalo';

  @override
  String get preparationsTitle => 'Preparati';

  @override
  String get preparationsIntro => 'Sve što ide u prskalicu: zaštita, folijarna prihrana i domaći preparati. Alge i aminokiseline su folijarna prihrana: upisuju se u isto prskanje (npr. sa bakrom ili sumporom), a azot iz njih se računa u prihranu. Đubriva koja idu u zemlju (stajnjak, kompost, pelet) su na kraju spiska i upisuju se kao đubrenje.';

  @override
  String get newPreparation => 'Novi preparat';

  @override
  String get editPreparation => 'Preparat';

  @override
  String get prepName => 'Naziv';

  @override
  String get prepNameHint => 'Npr. Kopriva ili naziv sa etikete';

  @override
  String get prepCategory => 'Vrsta';

  @override
  String get prepUnit => 'Jedinica';

  @override
  String get unitKg => 'kg (prašak)';

  @override
  String get unitL => 'L (tečnost)';

  @override
  String get prepActive => 'Aktivna materija ili sastav';

  @override
  String get prepCopper => 'Bakar (Cu) u preparatu';

  @override
  String get prepCopperHelp => 'Metalni bakar sa etikete. Npr. 50 % za bakar-hidroksid 50 WP; za tečne 250 g/L je 25 %. Od ovoga se računa bakar po hektaru.';

  @override
  String get prepN => 'Azot (N) u preparatu';

  @override
  String get prepDose => 'Uobičajena doza po hektaru';

  @override
  String get prepConc => 'Uobičajena koncentracija';

  @override
  String get prepConcHelp => 'Npr. 1 kg na 200 L vode je 0,5 %. Ako je upisana, aplikacija iz vode predloži koliko da stavite; inače iz doze po hektaru.';

  @override
  String get prepPhi => 'Karenca';

  @override
  String get daysUnit => 'dana';

  @override
  String get prepTargets => 'Računa se kao zaštita od';

  @override
  String get prepTargetsHelp => 'Ako ništa nije označeno (prihrana, domaći preparati), prskanje ovim preparatom ne menja savet o zaštiti.';

  @override
  String get prepRecipe => 'Recept ili napomena';

  @override
  String get prepRecipeHint => 'Kako se pravi, koliko stoji, kako se razblažuje…';

  @override
  String get prepDelete => 'Obriši preparat';

  @override
  String prepDeleteQuestion(String name) {
    return 'Obrisati „$name“?';
  }

  @override
  String get prepDeleteHint => 'Ranija prskanja ostaju u dnevniku.';

  @override
  String get prepSaved => 'Preparat je sačuvan.';

  @override
  String get prepDeleted => 'Preparat je obrisan.';

  @override
  String get organicOnly => 'Upisujte samo preparate dozvoljene u organskoj proizvodnji.';

  @override
  String get waterTotal => 'Ukupno vode';

  @override
  String vineyardsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n vinograda',
      few: '$n vinograda',
      one: '$n vinograd',
    );
    return '$_temp0';
  }

  @override
  String get mapHint => 'Nacrtaj granicu vinograda da bi se video na mapi.';

  @override
  String get stationOnMap => 'stanica';

  @override
  String get varietiesNotEntered => 'Sorte nisu upisane';

  @override
  String varietyShare(String name, String percent) {
    return '$name $percent%';
  }

  @override
  String rowsDirection(String dir, String rows, String vines) {
    return 'Redovi $dir · razmak $rows × $vines m';
  }

  @override
  String get colorVarieties => 'Sorte';

  @override
  String get colorElevation => 'Nadmorska visina';

  @override
  String get noVarietyLegend => 'Sorta nije upisana';

  @override
  String missingLegend(int n) {
    return 'Prazno mesto (izvađen čokot) · $n';
  }

  @override
  String elevationLegend(String low, String high) {
    return '$low m → $high m nadmorske visine';
  }

  @override
  String get noElevationYet => 'Visina se upisuje sama kad se redovi nacrtaju na mapi.';

  @override
  String get tapRowHint => 'Dodirni red da ga urediš. Za više redova uključi „Označi više“.';

  @override
  String get selectFirstHint => 'Dodirni prvi red koji označavaš.';

  @override
  String get selectLastHint => 'Sad dodirni poslednji red.';

  @override
  String get selectMany => 'Označi više';

  @override
  String get addPassage => 'Prolaz';

  @override
  String get removePassage => 'Ukloni prolaz';

  @override
  String get addRow => 'Dodaj red';

  @override
  String get drawBoundary => 'Nacrtaj granicu';

  @override
  String get redrawBoundary => 'Nacrtaj granicu ponovo';

  @override
  String get factPlanted => 'Zasađeno';

  @override
  String get factRowsVines => 'Redova / čokota';

  @override
  String get factMissing => 'Prazna mesta za dosađivanje';

  @override
  String get factRowLengths => 'Dužina redova';

  @override
  String rowLengthsValue(String min, String max, String total) {
    return '$min–$max m, ukupno $total m';
  }

  @override
  String get factElevation => 'Nadmorska visina';

  @override
  String get factHeadlands => 'Uvratine';

  @override
  String headlandsValue(String start, String end) {
    return 'početak $start m, kraj $end m';
  }

  @override
  String get factPassage => 'Prolaz preko redova';

  @override
  String passageValue(String at, String width) {
    return '$at m od početka, širok $width m';
  }

  @override
  String get vineyardSettings => 'Podešavanja vinograda';

  @override
  String rowOf(int n, int total) {
    return 'Red $n od $total';
  }

  @override
  String rowFromMap(String dir, String len) {
    return 'Pravac $dir · sa mape $len m';
  }

  @override
  String rowParts(int n) {
    return 'u $n dela';
  }

  @override
  String get lengthMeters => 'Dužina (m)';

  @override
  String get emptyPlaces => 'Prazna mesta';

  @override
  String vinesOfPlaces(String vines, String places) {
    return '$vines čokota od $places mesta';
  }

  @override
  String toReplant(int n) {
    return '$n za dosađivanje';
  }

  @override
  String placesNote(String spacing) {
    return 'Mesta se računaju iz dužine reda i razmaka čokota ($spacing m). Kad čokot izvadiš, dužina ostaje ista, samo dodaš prazno mesto.';
  }

  @override
  String rowElevation(String start, String end, String slope) {
    return '$start → $end m, nagib $slope%';
  }

  @override
  String get elevationAuto => 'Visina se uzima sama iz karte terena.';

  @override
  String get sameAsPrevious => 'Kao prethodni';

  @override
  String get previousRow => 'Prethodni red';

  @override
  String get nextRow => 'Sledeći red';

  @override
  String get varietyForSelected => 'Sorta za sve označene';

  @override
  String get newVariety => 'Nova sorta';

  @override
  String get newVineyard => 'Novi vinograd';

  @override
  String get newBoundary => 'Nova granica';

  @override
  String get boundaryStep => '1. Granica zasada';

  @override
  String get modeWalk => 'Obiđi peške';

  @override
  String get modeSatellite => 'Satelit';

  @override
  String get modeManual => 'Bez mape';

  @override
  String get walkTipFirst => 'Stani kod prvog čokota prvog reda i dodirni „Ovde sam“.';

  @override
  String get walkTipSecond => 'Sad idi na kraj prvog reda, do poslednjeg čokota.';

  @override
  String get walkTipMore => 'Idi duž krajeva redova do poslednjeg reda, pa nazad duž početaka. Dodaj tačku gde god se linija lomi.';

  @override
  String pointsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tačaka',
      few: '$n tačke',
      one: '$n tačka',
    );
    return '$_temp0';
  }

  @override
  String boundaryArea(String ha) {
    return 'površina $ha ha';
  }

  @override
  String get walkWait => 'Na svakoj tački postoj 5 do 10 sekundi.';

  @override
  String get hereIAm => 'Ovde sam';

  @override
  String get measuring => 'Merim…';

  @override
  String gpsAccuracy(String m) {
    return 'GPS ±$m m';
  }

  @override
  String get gpsDenied => 'Aplikacija nema dozvolu za položaj. Dozvoli je u podešavanjima telefona ili pregledača.';

  @override
  String get gpsUnavailable => 'Položaj nije dostupan. Proveri da li je uključen GPS.';

  @override
  String get undoPoint => 'Vrati tačku';

  @override
  String get startOver => 'Počni iznova';

  @override
  String get satelliteTip => 'Dodiruj uglove zasada na satelitskom snimku, redom.';

  @override
  String get manualTip => 'Bez granice: upiši broj redova i dužinu prvog i poslednjeg, ostale redove aplikacija izjednači između njih. Na mapu ga možeš smestiti kasnije.';

  @override
  String get rowCountField => 'Broj redova';

  @override
  String get firstRowLength => 'Prvi red';

  @override
  String get lastRowLength => 'Poslednji red';

  @override
  String get cadastralLater => 'Katastarsku parcelu (KO, broj, površina) upisuješ posle u podešavanjima vinograda, samo radi evidencije.';

  @override
  String get rowsStep => '2. Redovi';

  @override
  String directionFromFirstRow(String dir, String deg) {
    return 'Pravac redova je uzet iz prvog reda: $dir ($deg°). Uvratine ne trebaju, jer si stajao kod čokota.';
  }

  @override
  String get directionLater => 'Pravac redova biće uzet iz prvog reda.';

  @override
  String exactDirection(String deg) {
    return 'Tačan pravac: $deg°';
  }

  @override
  String get headlandStart => 'Uvratina na početku';

  @override
  String get headlandEnd => 'Uvratina na kraju';

  @override
  String get hasPassage => 'Ima prolaz preko redova';

  @override
  String get passageAt => 'Prolaz od početka reda';

  @override
  String get passageWidth => 'Širina prolaza';

  @override
  String planResult(String rows, String min, String max, String total, String vines) {
    return 'Staje $rows, od $min do $max m, ukupno $total m i oko $vines.';
  }

  @override
  String get elevationFromTerrain => 'Nadmorska visina se upisuje sama iz karte terena.';

  @override
  String get needThreePoints => 'Treba bar 3 tačke.';

  @override
  String get makeVineyard => 'Napravi vinograd';

  @override
  String get saveBoundary => 'Sačuvaj novu granicu';

  @override
  String get varietiesLater => 'Sorte se posle dodele na šemi, za više redova odjednom.';

  @override
  String get redrawNote => 'Redovi se prave ponovo; sorte i prazna mesta ostaju po rednom broju reda.';

  @override
  String get rowsDeleted => 'Redovi su obrisani';

  @override
  String get whereDone => 'Gde je rađeno?';

  @override
  String get placesNone => 'Izaberite bar jednu sortu.';

  @override
  String get wholeHolding => 'Ceo posed';

  @override
  String get allVineyards => 'Svi vinogradi';

  @override
  String get allVarieties => 'Sve sorte';

  @override
  String get worksInVineyard => 'Radovi u ovom vinogradu';

  @override
  String get noWorksInVineyard => 'U ovom vinogradu još nema upisanih radova.';

  @override
  String get editEntry => 'Izmeni';

  @override
  String get deleteEntryQuestion => 'Obrisati upis?';

  @override
  String deleteOnlyHere(String name) {
    return 'Samo iz vinograda „$name“';
  }

  @override
  String get deleteOnlyHereHint => 'U ostalim vinogradima upis ostaje.';

  @override
  String get deleteEverywhere => 'Svuda';

  @override
  String get deleteEverywhereHint => 'Upis se briše iz dnevnika.';

  @override
  String get entryDeleted => 'Upis je obrisan';

  @override
  String phasesByVariety(String year) {
    return 'Fenofaze po sortama, $year';
  }

  @override
  String get phaseNotMarkedShort => '+ datum';

  @override
  String get fixInVineyard => 'Ispravi u podacima vinograda';

  @override
  String get adviceByVariety => 'Po sortama';

  @override
  String protectedUntilShort(String date) {
    return 'zaštićeno do $date';
  }

  @override
  String varietyPhase(String variety, String phase) {
    return '$variety: $phase';
  }

  @override
  String get phaseEntry => 'Fenofaza';

  @override
  String get whichPhaseStarted => 'Koja faza je počela?';

  @override
  String get phaseWhere => 'U kom vinogradu i sorti?';

  @override
  String phaseReplaces(String list) {
    return 'Menja se ranije upisan datum: $list';
  }

  @override
  String get removePassageQuestion => 'Ukloniti prolaz?';

  @override
  String deleteRowsQuestion(String rows) {
    return 'Obrisati izabrane redove ($rows)?';
  }

  @override
  String get startOverQuestion => 'Obrisati sve postavljene tačke i početi iznova?';

  @override
  String removeItemQuestion(String name) {
    return 'Ukloniti „$name“ iz rezervoara?';
  }

  @override
  String removeVarietyQuestion(String name) {
    return 'Ukloniti sortu „$name“?';
  }

  @override
  String get removeCadastralQuestion => 'Ukloniti ovu katastarsku parcelu?';

  @override
  String phaseRemoveQuestion(String title) {
    return 'Obrisati datum: $title?';
  }

  @override
  String get plantsInRow => 'Sadnice u redu (mesta)';

  @override
  String plantsFromLength(String spacing) {
    return 'Računaj iz dužine reda (razmak $spacing m)';
  }

  @override
  String get plantsManualNote => 'Broj sadnica je upisan ručno. Prazna mesta se oduzimaju od tog broja.';

  @override
  String get plantedYear => 'Godina sadnje';

  @override
  String get plantedYearHint => 'na primer 2015';

  @override
  String get badPlantedYear => 'Upišite godinu, na primer 2015';

  @override
  String get catFertilizer => 'Đubriva (u zemlju)';

  @override
  String get newFertilizer => 'Novo đubrivo';

  @override
  String get editFertilizer => 'Đubrivo';

  @override
  String get fertNameHint => 'Npr. Kompostirani stajnjak';

  @override
  String get fertNoneYet => 'Još nema upisanih đubriva. Dodajte đubrivo koje koristite.';

  @override
  String get fertEditComposition => 'Sastav i podaci';

  @override
  String get fertHowMuch => 'Koliko ste stavili ukupno?';

  @override
  String get fertAmount => 'Količina';

  @override
  String get unitTonnes => 't';

  @override
  String fertPerHa(String dose, String area) {
    return 'To je $dose po hektaru, na $area ha.';
  }

  @override
  String get fertNoArea => 'Površina nije poznata, pa se ne računa količina po hektaru.';

  @override
  String get fertAddedPerHa => 'Uneto po hektaru';

  @override
  String get fertNoComposition => 'Sastav nije upisan. Dodirnite „Sastav i podaci“ da ga upišete.';

  @override
  String get fertComposition => 'Sastav, % (sa deklaracije ili iz analize)';

  @override
  String get fertCompositionHelp => 'Na deklaraciji se fosfor i kalijum pišu kao P₂O₅ i K₂O, a kalcijum i magnezijum kao CaO i MgO. Prazno znači da nije poznato.';

  @override
  String get fertUsualDose => 'Uobičajena količina po hektaru';

  @override
  String get nutN => 'Azot (N)';

  @override
  String get nutP => 'Fosfor (P₂O₅)';

  @override
  String get nutK => 'Kalijum (K₂O)';

  @override
  String get nutCa => 'Kalcijum (CaO)';

  @override
  String get nutMg => 'Magnezijum (MgO)';

  @override
  String get nutS => 'Sumpor (S)';

  @override
  String get nutOM => 'Organska materija';

  @override
  String get fertSaved => 'Đubrivo je sačuvano.';

  @override
  String get fertDelete => 'Obriši đubrivo';

  @override
  String get fertDeleteHint => 'Ranija đubrenja ostaju u dnevniku.';

  @override
  String get outlookTitle => 'Naredni dani (procena iz prognoze)';

  @override
  String get outlookWarning => 'Upozorenje iz prognoze';

  @override
  String outlookActBy(String day) {
    return 'Uradite najkasnije: $day';
  }

  @override
  String get outlookCalm => 'Prognoza ne pokazuje nove uslove za bolesti.';

  @override
  String get outlookSame => 'Rizik je povišen, ali prognoza ne donosi ništa novo. Važi današnji savet.';

  @override
  String get outlookUnavailable => 'Vremenska prognoza trenutno nije dostupna, pa rizik za naredne dane nije izračunat.';

  @override
  String outlookPlace(String disease, String day) {
    return 'Iz prognoze: $disease, $day';
  }

  @override
  String outlookPlaceProtected(String disease, String day) {
    return 'Iz prognoze: $disease, $day (zaštita važi)';
  }

  @override
  String get sprayWindowTitle => 'Najbolji termin za prskanje';

  @override
  String get sprayWindowToday => 'Danas';

  @override
  String get sprayWindowTomorrow => 'Sutra';

  @override
  String sprayWindowTime(String day, int from, int to) {
    return '$day od $from do $to h';
  }

  @override
  String get symptomsTitle => 'Ima li bolesti?';

  @override
  String get symptomsHint => 'Označite samo ono što ste gledali. I „Nema“ je važno: po tome se vidi da li je upozorenje bilo potrebno.';

  @override
  String get signDowny => 'žute uljane pege na listu, bela prevlaka na naličju';

  @override
  String get signPowdery => 'siva pepeljasta prevlaka na listu ili bobicama';

  @override
  String get signGrey => 'trule bobice sa sivom plesni';

  @override
  String get amountNone => 'Nema';

  @override
  String get amountFew => 'Malo';

  @override
  String get amountMany => 'Mnogo';

  @override
  String get whereSeen => 'Gde ste gledali? Ostavite samo te sorte.';

  @override
  String get accuracyTitle => 'Tačnost predviđanja';

  @override
  String get accuracyIntro => 'Ono što ste videli u vinogradu poredi se sa rizikom koji je aplikacija pokazala 3 do 21 dan ranije, jer se bolest vidi tek posle inkubacije.';

  @override
  String get accuracyEmpty => 'Još nema upisanih pregleda. U „Upiši“ izaberite „Zapažanje“ i označite šta ste videli.';

  @override
  String get accuracyManual => 'Pragovi se ne menjaju sami. Ovo služi da se posle dovoljno pregleda zajedno odluči o izmeni.';

  @override
  String accuracySeason(String year) {
    return 'Sezona $year.';
  }

  @override
  String accuracyScore(String hits, String missed, String alarms) {
    return 'Pogođeno $hits · Propušteno $missed · Lažna uzbuna $alarms';
  }

  @override
  String get hintFew => 'Premalo pregleda za zaključak.';

  @override
  String get hintOk => 'Predviđanje se dobro slaže sa viđenim.';

  @override
  String get hintStrict => 'Aplikacija propušta ovu bolest. Vredi razmotriti niži prag.';

  @override
  String get hintLoose => 'Aplikacija upozorava češće nego što treba. Vredi razmotriti viši prag.';

  @override
  String verdictHit(String level, String date) {
    return 'Pogođeno: najviši rizik je bio $level, od $date.';
  }

  @override
  String get verdictMissed => 'Propušteno: pre toga je rizik bio nizak.';

  @override
  String verdictFalseAlarm(String level, String date) {
    return 'Lažna uzbuna: najviši rizik je bio $level, od $date, a bolesti nema.';
  }

  @override
  String get verdictQuiet => 'Tačno: rizik je bio nizak i bolesti nema.';

  @override
  String get verdictProtected => 'Ne računa se: rizika je bilo, ali je prskanje tada štitilo.';

  @override
  String verdictTooEarly(String date) {
    return 'Rano je za ocenu: pogledajte ponovo od $date.';
  }

  @override
  String get verdictOngoing => 'Ne računa se: ista pojava kao pri prošlom pregledu.';

  @override
  String get verdictNoData => 'Nema ocene: stanica tada nije imala dovoljno merenja.';

  @override
  String get pushTitle => 'Upozorenja na telefon';

  @override
  String get pushOfferBody => 'Kad se očekuje mraz ili zaraza, na ovaj uređaj stiže obaveštenje, i kad je aplikacija zatvorena.';

  @override
  String get pushEnable => 'Uključi obaveštenja';

  @override
  String get pushHide => 'Ne na ovom uređaju';

  @override
  String get pushInstall => 'Na iPhone-u obaveštenja rade samo iz aplikacije na početnom ekranu. U Safari-ju dodirnite Share (kvadrat sa strelicom), pa „Add to Home Screen“, i otvorite Vinograd sa nove ikonice.';

  @override
  String get pushDenied => 'Obaveštenja su zabranjena za ovu aplikaciju. Dozvolite ih u podešavanjima telefona ili pregledača, pa ponovo otvorite aplikaciju.';

  @override
  String get pushOn => 'Obaveštenja na ovom uređaju su uključena';

  @override
  String get pushOff => 'Obaveštenja na ovom uređaju su isključena';

  @override
  String get pushOnBody => 'Stižu kad se očekuje mraz ili zaraza, od 6 do 22 h. Isto upozorenje se ne ponavlja; novo stiže samo ako se rizik poveća, rok skrati ili opasnost sasvim približi.';

  @override
  String get pushHelp => 'Ako probno ne stigne: u podešavanjima telefona uključite obaveštenja za ceo pregledač (npr. Chrome). Ako ni to ne pomogne, u meniju pregledača izaberite „Dodaj na početni ekran“, otvorite Vinograd sa nove ikonice i uključite ih tamo.';

  @override
  String get pushTest => 'Pošalji probno obaveštenje';

  @override
  String get pushDisable => 'Isključi na ovom uređaju';

  @override
  String get pushFailed => 'Nije uspelo';

  @override
  String get pushOk => 'U redu';
}

/// The translations for Serbian, using the Latin script (`sr_Latn`).
class AppLocalizationsSrLatn extends AppLocalizationsSr {
  AppLocalizationsSrLatn(): super('sr_Latn');


}
