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
  String get sampleData => 'Sample data, the station is not connected yet.';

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
}
