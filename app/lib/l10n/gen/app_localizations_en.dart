// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Vineyard';

  @override
  String get navToday => 'Today';

  @override
  String get navLog => 'Log';

  @override
  String get navJournal => 'Journal';

  @override
  String get navParcel => 'Vineyard';

  @override
  String get back => 'Back';

  @override
  String get todayDo => 'Do today';

  @override
  String get done => 'Done';

  @override
  String get why => 'Why?';

  @override
  String get diseaseRisk => 'Disease risk';

  @override
  String get riskLow => 'Low';

  @override
  String get riskMedium => 'Medium';

  @override
  String get riskHigh => 'High';

  @override
  String get diseaseDownyMildew => 'Downy mildew';

  @override
  String get diseasePowderyMildew => 'Powdery mildew';

  @override
  String get diseaseGreyMould => 'Grey mould';

  @override
  String rainOn(String day) {
    return 'Rain $day';
  }

  @override
  String millimeters(String value) {
    return '$value mm';
  }

  @override
  String get leafWet => 'Wet leaves';

  @override
  String hours(int value) {
    return '$value h';
  }

  @override
  String get protectionValid => 'Protected';

  @override
  String get protectionExpired => 'expired';

  @override
  String untilDate(String date) {
    return 'until $date';
  }

  @override
  String get whatWasDone => 'What was done?';

  @override
  String get otherWork => 'Other work';

  @override
  String get repeatLast => 'Repeat the last one';

  @override
  String lastTime(String date) {
    return 'Last time $date';
  }

  @override
  String get journalKindRezidba => 'Pruning';

  @override
  String get journalKindZelenaRezidba => 'Summer pruning';

  @override
  String get journalKindVezivanje => 'Tying';

  @override
  String get journalKindDjubrenje => 'Fertilizing';

  @override
  String get journalKindZastita => 'Spraying';

  @override
  String get journalKindObradaZemljista => 'Soil work';

  @override
  String get journalKindKosenje => 'Mowing';

  @override
  String get journalKindNavodnjavanje => 'Irrigation';

  @override
  String get journalKindBerba => 'Harvest';

  @override
  String get journalKindZapazanje => 'Observation';

  @override
  String get journalKindOstalo => 'Other';

  @override
  String get sprayedWith => 'What was sprayed?';

  @override
  String get productCopper => 'Copper';

  @override
  String get productSulfur => 'Sulfur';

  @override
  String get productCopperSulfur => 'Copper + sulfur';

  @override
  String get productOther => 'Other';

  @override
  String get howMuch => 'How much? (per hectare)';

  @override
  String get less => 'Less';

  @override
  String get more => 'More';

  @override
  String get kgPerHa => 'kg/ha';

  @override
  String totalForParcel(String area, String total) {
    return 'For the whole vineyard ($area ha) that is $total kg.';
  }

  @override
  String get copperThisYear => 'Copper this year';

  @override
  String copperOfLimit(String used, String limit) {
    return '$used of $limit kg/ha';
  }

  @override
  String copperLeft(String left) {
    return 'Light green is this spraying. $left kg/ha left.';
  }

  @override
  String get today => 'Today';

  @override
  String get wholeParcel => 'Whole vineyard';

  @override
  String get note => 'Note';

  @override
  String get noteHint => 'E.g. only the lower part';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved to the journal';

  @override
  String doseWithUnit(String product, String dose) {
    return '$product, $dose kg/ha';
  }

  @override
  String get journalTitle => 'Work journal';

  @override
  String get journalEmpty => 'No work logged yet.';

  @override
  String get area => 'Area';

  @override
  String rowsTimesLength(int rows, String length) {
    return '$rows rows × $length m';
  }

  @override
  String get station => 'Station';

  @override
  String get stationOk => 'Working';

  @override
  String get stationOffline => 'Not reporting';

  @override
  String lastData(int minutes) {
    return 'Data $minutes min ago';
  }

  @override
  String get varieties => 'Varieties';

  @override
  String get recentWork => 'Recent work';

  @override
  String get mapPlaceholder => 'Vineyard map and station location';

  @override
  String get editParcel => 'Edit vineyard';

  @override
  String get comingSoon => 'Coming soon.';

  @override
  String get language => 'Language';

  @override
  String get sampleData => 'Sample data: an imagined day mid-season. The station is not connected yet.';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get fertWhich => 'Which fertilizer?';

  @override
  String get fertManure => 'Manure';

  @override
  String get fertChickenPellets => 'Chicken manure pellets';

  @override
  String get fertVermicompost => 'Vermicompost';

  @override
  String get fertCompost => 'Compost';

  @override
  String get howMuchTonnes => 'How much? (tonnes per hectare)';

  @override
  String get tPerHa => 't/ha';

  @override
  String totalForParcelTonnes(String area, String total) {
    return 'For the whole vineyard ($area ha) that is $total t.';
  }

  @override
  String get nitrogenShare => 'Nitrogen (N) in the fertilizer';

  @override
  String get nitrogenHint => 'Approximate value. Copy the exact one from the label if you have it.';

  @override
  String nitrogenAdded(String n) {
    return 'Nitrogen applied: $n kg N/ha';
  }

  @override
  String doseTonnes(String product, String dose) {
    return '$product, $dose t/ha';
  }

  @override
  String get navWeather => 'Weather';

  @override
  String get weatherTitle => 'Vineyard weather';

  @override
  String stationLine(String id, int minutes) {
    return 'Station $id · data $minutes min ago';
  }

  @override
  String get weatherToday => 'Weather today';

  @override
  String get nowLabel => 'Now';

  @override
  String get minMax => 'Low / high';

  @override
  String degreesPair(String min, String max) {
    return '$min° / $max°';
  }

  @override
  String degrees(String value) {
    return '$value°';
  }

  @override
  String get rain24h => 'Rain 24 h';

  @override
  String get leafWet24h => 'Wet leaves 24 h';

  @override
  String hoursD(String value) {
    return '$value h';
  }

  @override
  String get moreWeather => 'All weather';

  @override
  String get warnings => 'Alerts';

  @override
  String get warnWashedOff => 'Rain washed off the protection';

  @override
  String warnWashedOffBody(String date, String mm) {
    return '$mm mm fell since spraying on $date. Above 25 mm the protection is gone.';
  }

  @override
  String get warnRainWatch => 'Check the protection';

  @override
  String warnRainWatchBody(String date, String mm) {
    return '$mm mm fell since spraying on $date. From 20 mm protection weakens, above 25 mm it is washed off.';
  }

  @override
  String warnHeat(String day) {
    return 'Heat: $day';
  }

  @override
  String warnHeatBody(String t) {
    return 'Up to $t° expected. Do not spray sulfur in the heat; vines suffer if it is dry.';
  }

  @override
  String warnFrost(String day) {
    return 'Frost: $day';
  }

  @override
  String warnFrostBody(String t) {
    return 'Down to $t° at night. Young shoots can freeze.';
  }

  @override
  String get warnSprayDay => 'Today is a good day for spraying';

  @override
  String warnSprayDayBody(String wind) {
    return 'Wind $wind m/s, no rain today or tomorrow.';
  }

  @override
  String warnSprayHot(String t) {
    return 'Spray in the morning: up to $t° in the afternoon, and sulfur above 30° can burn the leaves.';
  }

  @override
  String get warnNoSprayDay => 'Not a day for spraying';

  @override
  String warnNoSprayDayBody(String wind) {
    return 'Wind $wind m/s or rain today or tomorrow. Wind should be below 3 m/s for spraying.';
  }

  @override
  String get rainSection => 'Rain';

  @override
  String get days7 => '7 days';

  @override
  String get days14 => '14 days';

  @override
  String get days30 => '30 days';

  @override
  String sinceSeason(String date) {
    return 'Since $date';
  }

  @override
  String get rainChart => 'Daily rain, last 30 days';

  @override
  String get sinceSpray => 'Rain since last spraying';

  @override
  String get sinceSprayShort => 'Rain since spraying';

  @override
  String get sprayOk => 'Protection holds';

  @override
  String get sprayWatch => 'Protection weakening';

  @override
  String get sprayWashed => 'Protection washed off';

  @override
  String get sprayScaleHint => 'Up to 20 mm protection holds. From 20 mm it weakens, above 25 mm it is washed off.';

  @override
  String get noSprayYet => 'No spraying yet this year.';

  @override
  String get phasesSection => 'Growth stages';

  @override
  String get phasesHint => 'Tap a stage to see the weather during it.';

  @override
  String get phaseBudbreak => 'Budbreak';

  @override
  String get phaseFlowering => 'Flowering';

  @override
  String get phaseFruitSet => 'Fruit set';

  @override
  String get phaseVeraison => 'Veraison';

  @override
  String get phaseHarvest => 'Harvest';

  @override
  String phaseRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String phaseOngoing(String from) {
    return 'since $from, ongoing';
  }

  @override
  String daysCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '$n day',
    );
    return '$_temp0';
  }

  @override
  String get phaseNow => 'NOW';

  @override
  String get markPhase => 'Mark a new stage';

  @override
  String get markPhaseHint => 'Which stage started today?';

  @override
  String phaseMarked(String phase) {
    return 'Saved to the journal: $phase';
  }

  @override
  String phaseStarted(String phase) {
    return 'Stage started: $phase';
  }

  @override
  String get weatherInPhase => 'Weather in this stage';

  @override
  String get statRain => 'Rain';

  @override
  String get statRainDays => 'Rainy days';

  @override
  String get statTempMean => 'Average temperature';

  @override
  String get statLeafWet => 'Wet leaves';

  @override
  String get statSun => 'Sunshine';

  @override
  String get statRadiation => 'Solar radiation';

  @override
  String get statGdd => 'Heat units';

  @override
  String get statHotDays => 'Days above 35°';

  @override
  String get statEt0 => 'Evaporation (ET0)';

  @override
  String kwh(String value) {
    return '$value kWh/m²';
  }

  @override
  String gddValue(String value) {
    return '$value °C';
  }

  @override
  String get tipBudbreak => 'While shoots are young, frost is the main danger.';

  @override
  String get tipFlowering => 'Rain and cold during flowering reduce fruit set, giving loose bunches.';

  @override
  String get tipFruitSet => 'Until bunch closure berries are most sensitive to downy and powdery mildew.';

  @override
  String get tipVeraison => 'At veraison rain matters most: heavy rain after drought splits berries and brings grey mould.';

  @override
  String get tipHarvest => 'Rain before harvest dilutes sugar and spreads grey mould.';

  @override
  String get gddSection => 'Heat units (GDD)';

  @override
  String get gddExplain => 'Sum of warm degrees above 10 °C since April 1. The higher it is, the further the vines are. Once history builds up, it will be compared with last year.';

  @override
  String gddTodayAdd(String value) {
    return '+$value today';
  }

  @override
  String get forecastSection => 'Forecast';

  @override
  String get seasonSection => 'Season at a glance';

  @override
  String get frostDays => 'Frost days';

  @override
  String frostLast(String date, String t) {
    return 'last on $date, $t°';
  }

  @override
  String get stationSection => 'Station status';

  @override
  String get battery => 'Battery';

  @override
  String get batteryGood => 'Good';

  @override
  String get batteryLow => 'Low';

  @override
  String get solarPanel => 'Solar panel';

  @override
  String get solarCharging => 'Charging';

  @override
  String volts(String value) {
    return '$value V';
  }

  @override
  String get lastDataLabel => 'Last data';

  @override
  String minutesAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String get gaps30 => 'Gaps in 30 days';

  @override
  String gapsValue(int n, String h) {
    return '$n, longest $h h';
  }

  @override
  String get noGaps => 'None';

  @override
  String get hourlyDetails => 'Hourly details';

  @override
  String get hourlyTitle => 'Last 24 hours';

  @override
  String get colHour => 'Hour';

  @override
  String get colTemp => 'Temp.';

  @override
  String get colHumidity => 'Humid.';

  @override
  String get colDew => 'Dew pt.';

  @override
  String get colRain => 'Rain';

  @override
  String get colLeaf => 'Leaf';

  @override
  String get colWind => 'Wind';

  @override
  String get colSun => 'Sun';

  @override
  String get hourlyLegend => 'Humid.: air humidity in %. Dew pt.: dew point in °C. Leaf: minutes of wet leaves in the hour. Wind in m/s. Sun: radiation in W/m².';

  @override
  String get loading => 'Loading vineyard data…';

  @override
  String get loadError => 'The server is not reachable. Check that Docker Desktop is running, then try again.';

  @override
  String get retry => 'Try again';

  @override
  String notSaved(String error) {
    return 'Not saved: $error';
  }

  @override
  String get noForecast => 'Forecast';

  @override
  String get forecastMissing => 'The forecast is not available right now. Check the computer\'s internet connection.';

  @override
  String get phaseShoots => 'Shoots 10 cm';

  @override
  String get tipShoots => '10 cm shoots are susceptible to downy mildew: 10 mm of rain at 10 °C can start the first infection (3-10 rule).';

  @override
  String get noPhasesYet => 'No stages marked this season yet. When a stage starts, mark it here or on the Parcel screen.';

  @override
  String phasesThisSeason(String year) {
    return 'Growth stages, $year season';
  }

  @override
  String get phasesWhy => 'Tap a stage and mark the day it started. Disease risk and advice depend on the stages.';

  @override
  String get phaseNotMarked => 'not marked';

  @override
  String phaseMarkedOn(String phase, String date) {
    return 'Saved: $phase, $date';
  }

  @override
  String phaseStartedOn(String date) {
    return 'Started on $date. Pick another day to correct it.';
  }

  @override
  String get phaseWhenStarted => 'When did it start?';

  @override
  String get shootsHint => 'Mark the day shoots are about 10 cm long (3 to 4 leaves).';

  @override
  String get otherDay => 'Another day…';

  @override
  String get phaseRemove => 'Remove the mark';

  @override
  String phaseRemoved(String phase) {
    return 'Mark removed: $phase';
  }

  @override
  String get areaNotEntered => 'Enter rows and spacing';

  @override
  String vinesAbout(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'about $countString vines';
  }

  @override
  String get noVarieties => 'No varieties entered yet.';

  @override
  String cadastralMunicipalityShort(String name) {
    return '$name cadastral municipality';
  }

  @override
  String cadastralNumberShort(String number) {
    return 'parcel $number';
  }

  @override
  String get locationSection => 'Location';

  @override
  String get locationMissing => 'Location not entered';

  @override
  String get locationMissingHint => 'Enter the cadastral parcel and coordinates from Google Maps.';

  @override
  String get openInMaps => 'Open in Google Maps';

  @override
  String get enterLocation => 'Enter location';

  @override
  String get fixFields => 'Check the fields marked in red.';

  @override
  String get badNumber => 'Enter a number, for example 2.5';

  @override
  String get parcelName => 'Parcel name';

  @override
  String get parcelNameRequired => 'Enter a name.';

  @override
  String get parcelSaved => 'Parcel saved';

  @override
  String get areaSection => 'Rows and area';

  @override
  String get rowCount => 'Number of rows';

  @override
  String get rowsUnit => 'rows';

  @override
  String get rowLength => 'Length of one row';

  @override
  String get rowSpacing => 'Distance between rows';

  @override
  String get rowSpacingHint => 'for example 2.5';

  @override
  String get vineSpacing => 'Distance between vines';

  @override
  String get optional => 'optional';

  @override
  String areaResult(String ha, String m2) {
    return 'Area $ha ha ($m2 m²)';
  }

  @override
  String get areaHow => 'Area = number of rows × row length × distance between rows.';

  @override
  String get removeVariety => 'Remove variety';

  @override
  String get addVariety => 'New variety';

  @override
  String get addVarietyHint => 'for example Tamjanika';

  @override
  String get add => 'Add';

  @override
  String get cadastralMunicipality => 'Cadastral municipality';

  @override
  String get cadastralMunicipalityHint => 'for example Sremski Karlovci';

  @override
  String get cadastralNumber => 'Cadastral parcel number';

  @override
  String get coordinates => 'Coordinates from Google Maps';

  @override
  String get coordinatesHelp => 'Phone: in Google Maps, press and hold the middle of the parcel and copy the numbers from the search box. Computer: right-click the parcel, then click the numbers. Paste them here.';

  @override
  String get coordinatesInvalid => 'These are not coordinates. Example: 45.17950, 19.93060';

  @override
  String get checkOnMap => 'Check on the map';

  @override
  String get cadastreNote => 'The parcel boundary cannot be fetched from the cadastre yet, because RGZ offers no public service for it. The parcel number is kept for your records; the position comes from the coordinates.';
}
