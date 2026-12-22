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
  String get organicReport => 'Organic control report';

  @override
  String get organicReportHint => 'Yearly overview to print';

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
  String warnFrostBodyDormant(String t) {
    return 'Down to $t° at night. The vine is dormant, but frost this hard can damage buds and trunks.';
  }

  @override
  String warnFrostBodySwelling(String t) {
    return 'Down to $t° at night. Swelling buds can be damaged.';
  }

  @override
  String warnFrostBodyAutumn(String t) {
    return 'Down to $t° at night. Early frost can damage leaves and unripened canes.';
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
  String get solarIdle => 'Not charging (night or cloudy)';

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
  String hoursAgo(int hours) {
    return '$hours h ago';
  }

  @override
  String daysAgo(int days) {
    return '$days days ago';
  }

  @override
  String get noDataYet => 'no data yet';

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
  String get hourlySwipe => 'Swipe the table sideways for more columns.';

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
  String forecastLearning(int days, int need) {
    return 'The forecast is being compared with the station. $days of the $need days needed are compared; then the correction of temperature and humidity starts.';
  }

  @override
  String forecastCorrected(String err, String raw) {
    return 'Temperature is corrected by the station. Mean error $err°, without the correction $raw°.';
  }

  @override
  String get forecastCorrectedHumidity => 'Humidity in the forecast is corrected by the station.';

  @override
  String forecastNoCorrection(String raw) {
    return 'The forecast was compared with the station and needs no correction now. Mean temperature error $raw°.';
  }

  @override
  String get phaseShoots => 'Shoots 10 cm';

  @override
  String get tipShoots => '10 cm shoots are susceptible to downy mildew: 10 mm of rain at 10 °C can start the first infection (3-10 rule).';

  @override
  String get noPhasesYet => 'No stages marked this season yet. When a stage starts, mark it here or on the Vineyard screen.';

  @override
  String phasesThisSeason(String year) {
    return 'Growth stages, $year season';
  }

  @override
  String get phasesWhy => 'Enter a new stage in Log → Growth stage. Here, tap a date to change or delete it. Disease risk and advice depend on the stages.';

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
  String get noVarieties => 'No varieties entered yet.';

  @override
  String cadastralMunicipalityShort(String name) {
    return '$name cadastral municipality';
  }

  @override
  String get openInMaps => 'Open in Google Maps';

  @override
  String get fixFields => 'Check the fields marked in red.';

  @override
  String get badNumber => 'Enter a number, for example 2.5';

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
  String get cadastreNote => 'Parcel boundaries cannot be fetched from the cadastre yet, because RGZ offers no public service. Copy the area from the land register and the position from Google Maps.';

  @override
  String get renameHolding => 'Rename the holding';

  @override
  String get holdingName => 'Holding name';

  @override
  String get planted => 'Planted';

  @override
  String ofCadastral(String ha, String percent) {
    return 'of $ha ha of parcels ($percent%)';
  }

  @override
  String rowsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n rows',
      one: '$n row',
    );
    return '$_temp0';
  }

  @override
  String vinesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n vines',
      one: '$n vine',
    );
    return '$_temp0';
  }

  @override
  String get vineyardsSection => 'Vineyards';

  @override
  String get addVineyard => 'Add a vineyard';

  @override
  String get editVineyard => 'Vineyard';

  @override
  String get deleteVineyard => 'Delete vineyard';

  @override
  String deleteVineyardQuestion(String name) {
    return 'Delete the vineyard “$name”?';
  }

  @override
  String get deleteVineyardHint => 'Its rows and parcels are deleted. The journal stays.';

  @override
  String deleteMainVineyardHint(String other) {
    return 'Its rows and parcels are deleted. The station, journal and phenophases move to the vineyard “$other”.';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get vineyardDeleted => 'Vineyard deleted';

  @override
  String get vineyardSaved => 'Vineyard saved';

  @override
  String get noCadastralShort => 'No cadastral parcels entered';

  @override
  String get vineyardName => 'Vineyard name';

  @override
  String get vineyardNameHint => 'for example Home vineyard';

  @override
  String get nameRequired => 'Enter a name.';

  @override
  String get spacingSection => 'Spacing';

  @override
  String get vineSpacingHint => 'for example 1.2';

  @override
  String rowsSection(int n) {
    return 'Rows ($n)';
  }

  @override
  String get noRows => 'No rows yet. Rows with the same data can be added at once.';

  @override
  String rowSingle(int n) {
    return 'Row $n';
  }

  @override
  String rowRange(int from, int to) {
    return 'Rows $from–$to';
  }

  @override
  String get addRows => 'Add rows';

  @override
  String get editRows => 'Edit rows';

  @override
  String get cadastralSection => 'Cadastral parcels';

  @override
  String get noCadastral => 'Enter the parcels the vineyard lies on, with the cadastral area, to see how much of them is planted.';

  @override
  String get addCadastral => 'Add a cadastral parcel';

  @override
  String get cadastralParcel => 'Cadastral parcel';

  @override
  String get cadastralUnnamed => 'Parcel without a number';

  @override
  String get removeCadastral => 'Remove the parcel';

  @override
  String get cadastralArea => 'Parcel area';

  @override
  String get cadastralAreaHint => 'From the land register, in square metres (1 ha = 10,000 m²).';

  @override
  String areaM2(String m2) {
    return '$m2 m²';
  }

  @override
  String get sizeRows => 'Rows';

  @override
  String get sizeVines => 'Vines';

  @override
  String get sizeLength => 'Length (average row)';

  @override
  String get sizeWidth => 'Width (rows × spacing)';

  @override
  String get sizePlanted => 'Planted';

  @override
  String get sizeCadastral => 'Parcel area';

  @override
  String plantedShare(String percent) {
    return 'The vineyard covers $percent% of the parcels.';
  }

  @override
  String get sizeHow => 'Enter the row spacing and the rows; length, width and area are calculated.';

  @override
  String get rowNeedsLengthOrVines => 'Enter the row length or the number of vines.';

  @override
  String get rowNeedsVineSpacing => 'Without a row length, enter the vine spacing (on the previous screen).';

  @override
  String get rowCountInvalid => 'Enter how many rows to add (1 to 1000).';

  @override
  String rowRangeInvalid(int n) {
    return 'Rows must be between 1 and $n, with “from” not after “to”.';
  }

  @override
  String computedLength(String m) {
    return 'Row length: $m m';
  }

  @override
  String computedVines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'About $n vines per row',
      one: 'About $n vine per row',
    );
    return '$_temp0';
  }

  @override
  String get howManyRows => 'How many rows';

  @override
  String get howManyRowsHint => 'Rows with the same data are added at once; each can be changed later.';

  @override
  String get fromRow => 'From row';

  @override
  String get toRow => 'To row';

  @override
  String get rangeHint => 'The change applies to all rows in the range. For one row, enter the same number twice.';

  @override
  String get variety => 'Variety';

  @override
  String get varietyInRows => 'Variety in these rows';

  @override
  String get rowSize => 'Row length';

  @override
  String get vinesPerRow => 'Vines per row';

  @override
  String lengthOrVinesHint(String spacing) {
    return 'One is enough: the length is vines × $spacing m, and the other way round.';
  }

  @override
  String get lengthOrVinesNoSpacing => 'Enter the row length. With a vine spacing, the number of vines is enough.';

  @override
  String get orientationSection => 'Row direction';

  @override
  String get orientationUnknown => 'not known';

  @override
  String get orientNs => 'north–south';

  @override
  String get orientNesw => 'northeast–southwest';

  @override
  String get orientEw => 'east–west';

  @override
  String get orientSenw => 'southeast–northwest';

  @override
  String get orientNsShort => 'N–S';

  @override
  String get orientNeswShort => 'NE–SW';

  @override
  String get orientEwShort => 'E–W';

  @override
  String get orientSenwShort => 'SE–NW';

  @override
  String get elevationSection => 'Elevation';

  @override
  String get elevStart => 'Start of row';

  @override
  String get elevEnd => 'End of row';

  @override
  String get elevationHint => 'In metres; optional. Google Maps “Terrain” layer or a GPS app shows it.';

  @override
  String get deleteRows => 'Delete these rows';

  @override
  String get apply => 'Apply';

  @override
  String get sprayWhere => 'Where did you spray?';

  @override
  String sprayArea(String area) {
    return 'Sprayed $area ha';
  }

  @override
  String get sprayAreaLabel => 'Sprayed area';

  @override
  String get sprayAreaMissing => 'Enter the sprayed area so the dose per hectare can be computed.';

  @override
  String get waterTitle => 'How much water?';

  @override
  String waterPerHa(String value) {
    return 'That is $value L of water per hectare.';
  }

  @override
  String get waterHint => 'In total for this spraying. If you filled the tank more than once, add it up.';

  @override
  String get tankTitle => 'What is in the tank?';

  @override
  String get tankEmpty => 'Add at least one product.';

  @override
  String get addPreparation => 'Add product';

  @override
  String get amountLabel => 'Amount put in';

  @override
  String get removeItem => 'Remove from the tank';

  @override
  String sprayConcentration(String value) {
    return '$value % in water';
  }

  @override
  String sprayCopper(String value) {
    return 'copper $value kg/ha';
  }

  @override
  String sprayNitrogen(String value) {
    return 'nitrogen $value kg/ha';
  }

  @override
  String sprayWaterLine(String water, String perHa, String area) {
    return 'Water $water L ($perHa L/ha), $area ha';
  }

  @override
  String andMore(String first, String count) {
    return '$first and $count more';
  }

  @override
  String get pickPreparation => 'Choose a product';

  @override
  String get editLibrary => 'Edit the product list';

  @override
  String get suggestedAmount => 'The amount is a suggestion from the product list. Check the label.';

  @override
  String get noDiseaseProtection => 'This spraying does not count as disease protection (no product is marked against downy mildew, powdery mildew or grey mould).';

  @override
  String get catDisease => 'Disease protection';

  @override
  String get catPest => 'Pest control';

  @override
  String get catFoliar => 'Foliar feeding and biostimulants';

  @override
  String get catHomemade => 'Homemade plant preparations';

  @override
  String get catOther => 'Other';

  @override
  String get preparationsTitle => 'Products';

  @override
  String get preparationsIntro => 'Everything that goes into the sprayer: protection, foliar feeding and homemade preparations. Algae and amino acids are foliar feeding: log them in the same spraying (e.g. with copper or sulfur); their nitrogen counts as feeding. Fertilizers that go into the soil (manure, compost, pellets) are at the end of the list and are logged as fertilizing.';

  @override
  String get newPreparation => 'New product';

  @override
  String get editPreparation => 'Product';

  @override
  String get prepName => 'Name';

  @override
  String get prepNameHint => 'E.g. Nettle or the name on the label';

  @override
  String get prepCategory => 'Type';

  @override
  String get prepUnit => 'Unit';

  @override
  String get unitKg => 'kg (powder)';

  @override
  String get unitL => 'L (liquid)';

  @override
  String get prepActive => 'Active substance or contents';

  @override
  String get prepCopper => 'Copper (Cu) in the product';

  @override
  String get prepCopperHelp => 'Metallic copper from the label. E.g. 50 % for copper hydroxide 50 WP; for liquids 250 g/L is 25 %. Copper per hectare is computed from this.';

  @override
  String get prepN => 'Nitrogen (N) in the product';

  @override
  String get prepDose => 'Usual dose per hectare';

  @override
  String get prepConc => 'Usual concentration';

  @override
  String get prepConcHelp => 'E.g. 1 kg in 200 L of water is 0.5 %. If set, the app suggests the amount from the water; otherwise from the dose per hectare.';

  @override
  String get prepPhi => 'Pre-harvest interval';

  @override
  String get daysUnit => 'days';

  @override
  String get prepTargets => 'Counts as protection against';

  @override
  String get prepTargetsHelp => 'If nothing is marked (feeding, homemade preparations), spraying this product does not change the protection advice.';

  @override
  String get prepRecipe => 'Recipe or note';

  @override
  String get prepRecipeHint => 'How it is made, how long it stands, how to dilute…';

  @override
  String get prepDelete => 'Delete product';

  @override
  String prepDeleteQuestion(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get prepDeleteHint => 'Earlier sprayings stay in the journal.';

  @override
  String get prepSaved => 'Product saved.';

  @override
  String get prepDeleted => 'Product deleted.';

  @override
  String get organicOnly => 'Only add products allowed in organic production.';

  @override
  String get waterTotal => 'Total water';

  @override
  String vineyardsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n vineyards',
      one: '$n vineyard',
    );
    return '$_temp0';
  }

  @override
  String get mapHint => 'Draw a vineyard\'s boundary to see it on the map.';

  @override
  String get stationOnMap => 'station';

  @override
  String get varietiesNotEntered => 'No varieties entered';

  @override
  String varietyShare(String name, String percent) {
    return '$name $percent%';
  }

  @override
  String rowsDirection(String dir, String rows, String vines) {
    return 'Rows $dir · spacing $rows × $vines m';
  }

  @override
  String get colorVarieties => 'Varieties';

  @override
  String get colorElevation => 'Elevation';

  @override
  String get noVarietyLegend => 'Variety not entered';

  @override
  String missingLegend(int n) {
    return 'Empty place (vine removed) · $n';
  }

  @override
  String elevationLegend(String low, String high) {
    return '$low m → $high m above sea level';
  }

  @override
  String get noElevationYet => 'Elevation is filled in once the rows are drawn on the map.';

  @override
  String get tapRowHint => 'Tap a row to edit it. For several rows, turn on “Select several”.';

  @override
  String get selectFirstHint => 'Tap the first row to select.';

  @override
  String get selectLastHint => 'Now tap the last row.';

  @override
  String get selectMany => 'Select several';

  @override
  String get addPassage => 'Passage';

  @override
  String get removePassage => 'Remove passage';

  @override
  String get addRow => 'Add a row';

  @override
  String get drawBoundary => 'Draw the boundary';

  @override
  String get redrawBoundary => 'Redraw the boundary';

  @override
  String get factPlanted => 'Planted';

  @override
  String get factRowsVines => 'Rows / vines';

  @override
  String get factMissing => 'Empty places to replant';

  @override
  String get factRowLengths => 'Row length';

  @override
  String rowLengthsValue(String min, String max, String total) {
    return '$min–$max m, $total m in total';
  }

  @override
  String get factElevation => 'Elevation';

  @override
  String get factHeadlands => 'Headlands';

  @override
  String headlandsValue(String start, String end) {
    return 'start $start m, end $end m';
  }

  @override
  String get factPassage => 'Passage across the rows';

  @override
  String passageValue(String at, String width) {
    return '$at m from the start, $width m wide';
  }

  @override
  String get vineyardSettings => 'Vineyard settings';

  @override
  String rowOf(int n, int total) {
    return 'Row $n of $total';
  }

  @override
  String rowFromMap(String dir, String len) {
    return 'Direction $dir · $len m from the map';
  }

  @override
  String rowParts(int n) {
    return 'in $n parts';
  }

  @override
  String get lengthMeters => 'Length (m)';

  @override
  String get emptyPlaces => 'Empty places';

  @override
  String vinesOfPlaces(String vines, String places) {
    return '$vines vines of $places places';
  }

  @override
  String toReplant(int n) {
    return '$n to replant';
  }

  @override
  String placesNote(String spacing) {
    return 'Places come from the row length and vine spacing ($spacing m). When a vine is removed the length stays the same; just add an empty place.';
  }

  @override
  String rowElevation(String start, String end, String slope) {
    return '$start → $end m, slope $slope%';
  }

  @override
  String get elevationAuto => 'Elevation comes from the terrain map.';

  @override
  String get sameAsPrevious => 'Same as previous';

  @override
  String get previousRow => 'Previous row';

  @override
  String get nextRow => 'Next row';

  @override
  String get varietyForSelected => 'Variety for all selected';

  @override
  String get newVariety => 'New variety';

  @override
  String get newVineyard => 'New vineyard';

  @override
  String get newBoundary => 'New boundary';

  @override
  String get boundaryStep => '1. Boundary of the vines';

  @override
  String get modeWalk => 'Walk it';

  @override
  String get modeSatellite => 'Satellite';

  @override
  String get modeManual => 'No map';

  @override
  String get walkTipFirst => 'Stand at the first vine of the first row and tap “I\'m here”.';

  @override
  String get walkTipSecond => 'Now go to the end of the first row, to the last vine.';

  @override
  String get walkTipMore => 'Walk along the row ends to the last row, then back along the row starts. Add a point wherever the line bends.';

  @override
  String pointsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n points',
      one: '$n point',
    );
    return '$_temp0';
  }

  @override
  String boundaryArea(String ha) {
    return 'area $ha ha';
  }

  @override
  String get walkWait => 'Stand still for 5 to 10 seconds at each point.';

  @override
  String get hereIAm => 'I\'m here';

  @override
  String get measuring => 'Measuring…';

  @override
  String gpsAccuracy(String m) {
    return 'GPS ±$m m';
  }

  @override
  String get gpsDenied => 'The app has no permission to use your location. Allow it in the phone or browser settings.';

  @override
  String get gpsUnavailable => 'Location is not available. Check that GPS is on.';

  @override
  String get undoPoint => 'Undo point';

  @override
  String get startOver => 'Start over';

  @override
  String get satelliteTip => 'Tap the corners of the vines on the satellite image, in order.';

  @override
  String get manualTip => 'Without a boundary: enter the number of rows and the length of the first and last; the app spreads the rest evenly. You can place it on the map later.';

  @override
  String get rowCountField => 'Number of rows';

  @override
  String get firstRowLength => 'First row';

  @override
  String get lastRowLength => 'Last row';

  @override
  String get cadastralLater => 'Enter the cadastral parcel (municipality, number, area) later in the vineyard settings, for the records.';

  @override
  String get rowsStep => '2. Rows';

  @override
  String directionFromFirstRow(String dir, String deg) {
    return 'The row direction comes from the first row: $dir ($deg°). No headlands needed, since you stood at the vines.';
  }

  @override
  String get directionLater => 'The row direction will come from the first row.';

  @override
  String exactDirection(String deg) {
    return 'Exact direction: $deg°';
  }

  @override
  String get headlandStart => 'Headland at the start';

  @override
  String get headlandEnd => 'Headland at the end';

  @override
  String get hasPassage => 'There is a passage across the rows';

  @override
  String get passageAt => 'Passage from the row start';

  @override
  String get passageWidth => 'Passage width';

  @override
  String planResult(String rows, String min, String max, String total, String vines) {
    return '$rows fit, from $min to $max m, $total m in total and about $vines.';
  }

  @override
  String get elevationFromTerrain => 'Elevation is filled in from the terrain map.';

  @override
  String get needThreePoints => 'At least 3 points are needed.';

  @override
  String get makeVineyard => 'Create the vineyard';

  @override
  String get saveBoundary => 'Save the new boundary';

  @override
  String get varietiesLater => 'Assign varieties afterwards on the plan, several rows at once.';

  @override
  String get redrawNote => 'Rows are made again; varieties and empty places stay by row number.';

  @override
  String get rowsDeleted => 'Rows deleted';

  @override
  String get whereDone => 'Where was it done?';

  @override
  String get placesNone => 'Pick at least one variety.';

  @override
  String get wholeHolding => 'Whole holding';

  @override
  String get allVineyards => 'All vineyards';

  @override
  String get allVarieties => 'All varieties';

  @override
  String get worksInVineyard => 'Work in this vineyard';

  @override
  String get noWorksInVineyard => 'No work logged in this vineyard yet.';

  @override
  String get editEntry => 'Edit';

  @override
  String get deleteEntryQuestion => 'Delete this entry?';

  @override
  String deleteOnlyHere(String name) {
    return 'Only from “$name”';
  }

  @override
  String get deleteOnlyHereHint => 'The entry stays in the other vineyards.';

  @override
  String get deleteEverywhere => 'Everywhere';

  @override
  String get deleteEverywhereHint => 'The entry is removed from the journal.';

  @override
  String get entryDeleted => 'Entry deleted';

  @override
  String phasesByVariety(String year) {
    return 'Growth stages by variety, $year';
  }

  @override
  String get phaseNotMarkedShort => '+ date';

  @override
  String get fixInVineyard => 'Correct in vineyard data';

  @override
  String get adviceByVariety => 'By variety';

  @override
  String protectedUntilShort(String date) {
    return 'protected until $date';
  }

  @override
  String varietyPhase(String variety, String phase) {
    return '$variety: $phase';
  }

  @override
  String get phaseEntry => 'Growth stage';

  @override
  String get whichPhaseStarted => 'Which stage started?';

  @override
  String get phaseWhere => 'In which vineyard and variety?';

  @override
  String phaseReplaces(String list) {
    return 'This replaces the earlier date: $list';
  }

  @override
  String get removePassageQuestion => 'Remove the passage?';

  @override
  String deleteRowsQuestion(String rows) {
    return 'Delete the selected rows ($rows)?';
  }

  @override
  String get startOverQuestion => 'Delete all placed points and start over?';

  @override
  String removeItemQuestion(String name) {
    return 'Remove “$name” from the tank?';
  }

  @override
  String removeVarietyQuestion(String name) {
    return 'Remove the variety “$name”?';
  }

  @override
  String get removeCadastralQuestion => 'Remove this cadastral parcel?';

  @override
  String phaseRemoveQuestion(String title) {
    return 'Delete the date: $title?';
  }

  @override
  String get plantsInRow => 'Vines in the row (places)';

  @override
  String plantsFromLength(String spacing) {
    return 'Count from row length (spacing $spacing m)';
  }

  @override
  String get plantsManualNote => 'The number of vines was entered by hand. Empty places are subtracted from it.';

  @override
  String get plantedYear => 'Year planted';

  @override
  String get plantedYearHint => 'for example 2015';

  @override
  String get badPlantedYear => 'Enter a year, for example 2015';

  @override
  String get catFertilizer => 'Fertilizers (into the soil)';

  @override
  String get newFertilizer => 'New fertilizer';

  @override
  String get editFertilizer => 'Fertilizer';

  @override
  String get fertNameHint => 'E.g. Composted manure';

  @override
  String get fertNoneYet => 'No fertilizers yet. Add the fertilizer you use.';

  @override
  String get fertEditComposition => 'Composition and details';

  @override
  String get fertHowMuch => 'How much did you put on in total?';

  @override
  String get fertAmount => 'Amount';

  @override
  String get unitTonnes => 't';

  @override
  String fertPerHa(String dose, String area) {
    return 'That is $dose per hectare, on $area ha.';
  }

  @override
  String get fertNoArea => 'The area is not known, so the amount per hectare is not computed.';

  @override
  String get fertAddedPerHa => 'Added per hectare';

  @override
  String get fertNoComposition => 'No composition entered. Tap “Composition and details” to enter it.';

  @override
  String get fertComposition => 'Composition, % (from the label or a lab analysis)';

  @override
  String get fertCompositionHelp => 'Labels give phosphorus and potassium as P₂O₅ and K₂O, calcium and magnesium as CaO and MgO. Empty means not known.';

  @override
  String get fertUsualDose => 'Usual amount per hectare';

  @override
  String get nutN => 'Nitrogen (N)';

  @override
  String get nutP => 'Phosphorus (P₂O₅)';

  @override
  String get nutK => 'Potassium (K₂O)';

  @override
  String get nutCa => 'Calcium (CaO)';

  @override
  String get nutMg => 'Magnesium (MgO)';

  @override
  String get nutS => 'Sulphur (S)';

  @override
  String get nutOM => 'Organic matter';

  @override
  String get fertSaved => 'Fertilizer saved.';

  @override
  String get fertDelete => 'Delete fertilizer';

  @override
  String get fertDeleteHint => 'Earlier fertilizing entries stay in the log.';

  @override
  String get outlookTitle => 'Coming days (estimate from the forecast)';

  @override
  String get outlookWarning => 'Forecast warning';

  @override
  String outlookActBy(String day) {
    return 'Do this no later than: $day';
  }

  @override
  String get outlookCalm => 'The forecast shows no new conditions for disease.';

  @override
  String get outlookSame => 'Risk is raised, but the forecast brings nothing new. Today’s advice applies.';

  @override
  String get outlookUnavailable => 'The weather forecast is not available right now, so the risk for the coming days was not calculated.';

  @override
  String outlookPlace(String disease, String day) {
    return 'Forecast: $disease, $day';
  }

  @override
  String outlookPlaceProtected(String disease, String day) {
    return 'Forecast: $disease, $day (protected)';
  }

  @override
  String get sprayWindowTitle => 'Best time to spray';

  @override
  String get sprayWindowToday => 'Today';

  @override
  String get sprayWindowTomorrow => 'Tomorrow';

  @override
  String sprayWindowTime(String day, int from, int to) {
    return '$day, $from:00 to $to:00';
  }

  @override
  String get symptomsTitle => 'Any disease?';

  @override
  String get symptomsHint => 'Mark only what you looked for. “None” matters too: it shows whether a warning was needed.';

  @override
  String get signDowny => 'yellow oily spots on leaves, white down underneath';

  @override
  String get signPowdery => 'grey powdery coating on leaves or berries';

  @override
  String get signGrey => 'rotten berries with grey mould';

  @override
  String get amountNone => 'None';

  @override
  String get amountFew => 'A little';

  @override
  String get amountMany => 'A lot';

  @override
  String get whereSeen => 'Where did you look? Keep only those varieties.';

  @override
  String get accuracyTitle => 'Prediction accuracy';

  @override
  String get accuracyIntro => 'What you saw in the vineyard is compared with the risk the app showed 3 to 21 days earlier, because disease shows only after incubation.';

  @override
  String get accuracyEmpty => 'No checks logged yet. In “Log” choose “Observation” and mark what you saw.';

  @override
  String get accuracyManual => 'Thresholds never change by themselves. This is here so that a change can be decided after enough checks.';

  @override
  String accuracySeason(String year) {
    return 'Season $year';
  }

  @override
  String accuracyScore(String hits, String missed, String alarms) {
    return 'Right $hits · Missed $missed · False alarm $alarms';
  }

  @override
  String get hintFew => 'Too few checks to conclude.';

  @override
  String get hintOk => 'Predictions fit what was seen.';

  @override
  String get hintStrict => 'The app misses this disease. Consider a lower threshold.';

  @override
  String get hintLoose => 'The app warns more often than needed. Consider a higher threshold.';

  @override
  String verdictHit(String level, String date) {
    return 'Right: the highest risk was $level, from $date.';
  }

  @override
  String get verdictMissed => 'Missed: the risk before it was low.';

  @override
  String verdictFalseAlarm(String level, String date) {
    return 'False alarm: the highest risk was $level, from $date, but there is no disease.';
  }

  @override
  String get verdictQuiet => 'Right: the risk was low and there is no disease.';

  @override
  String get verdictProtected => 'Not counted: there was risk, but a spraying was protecting then.';

  @override
  String verdictTooEarly(String date) {
    return 'Too early to tell: look again from $date.';
  }

  @override
  String get verdictOngoing => 'Not counted: the same outbreak as in the previous check.';

  @override
  String get verdictNoData => 'No verdict: the station did not measure enough then.';

  @override
  String get pushTitle => 'Warnings on your phone';

  @override
  String get pushOfferBody => 'When frost or an infection is expected, this device gets a notification, even while the app is closed.';

  @override
  String get pushEnable => 'Turn on notifications';

  @override
  String get pushHide => 'Not on this device';

  @override
  String get pushInstall => 'On an iPhone notifications work only from the app on the Home Screen. In Safari tap Share, then “Add to Home Screen”, and open Vineyard from the new icon.';

  @override
  String get pushDenied => 'Notifications are blocked for this app. Allow them in the settings of the phone or browser, then open the app again.';

  @override
  String get pushOn => 'Notifications are on for this device';

  @override
  String get pushOff => 'Notifications are off for this device';

  @override
  String get pushOnBody => 'They arrive when frost or an infection is expected, from 6 to 22 h. The same warning is not repeated; a new one comes only if the risk grows, the deadline moves up or the danger is very close.';

  @override
  String get pushHelp => 'If the trial one does not arrive: in the phone settings turn on notifications for the whole browser (e.g. Chrome). If that does not help, choose “Add to Home screen” in the browser menu, open Vineyard from the new icon and turn them on there.';

  @override
  String get pushTest => 'Send a trial notification';

  @override
  String get pushDisable => 'Turn off on this device';

  @override
  String get pushFailed => 'It did not work';

  @override
  String get pushOk => 'OK';
}
