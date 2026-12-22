import 'package:intl/intl.dart';

import '../data/models.dart';
import 'gen/app_localizations.dart';

/// Nazivi za šifre koje dolaze sa servera (iste šifre kao u backend katalogu).
extension Labels on AppLocalizations {
  String kind(String code) => switch (code) {
        Kinds.pruning => journalKindRezidba,
        Kinds.greenPruning => journalKindZelenaRezidba,
        Kinds.tying => journalKindVezivanje,
        Kinds.fertilizing => journalKindDjubrenje,
        Kinds.protection => journalKindZastita,
        Kinds.soilWork => journalKindObradaZemljista,
        Kinds.mowing => journalKindKosenje,
        Kinds.irrigation => journalKindNavodnjavanje,
        Kinds.harvest => journalKindBerba,
        Kinds.observation => journalKindZapazanje,
        _ => journalKindOstalo,
      };

  /// Koliko je prošlo od poslednjeg podatka; manje od 0 znači da podataka još nema.
  String ago(int minutes) {
    if (minutes < 0) return noDataYet;
    if (minutes < 120) return minutesAgo(minutes);
    if (minutes < 48 * 60) return hoursAgo(minutes ~/ 60);
    return daysAgo(minutes ~/ (24 * 60));
  }

  String disease(String code) => switch (code) {
        'downy_mildew' => diseaseDownyMildew,
        'powdery_mildew' => diseasePowderyMildew,
        'grey_mould' => diseaseGreyMould,
        _ => code,
      };

  String amountSeen(String code) => switch (code) {
        Amounts.none => amountNone,
        Amounts.few => amountFew,
        _ => amountMany,
      };

  /// Po čemu se bolest prepoznaje.
  String diseaseSign(String code) => switch (code) {
        Targets.downy => signDowny,
        Targets.powdery => signPowdery,
        _ => signGrey,
      };

  /// „Plamenjača: malo".
  String symptom(Symptom s) => '${disease(s.disease)}: ${amountSeen(s.amount).toLowerCase()}';

  String risk(RiskLevel level) => switch (level) {
        RiskLevel.low => riskLow,
        RiskLevel.medium => riskMedium,
        RiskLevel.high => riskHigh,
      };

  String product(String code) => switch (code) {
        Products.copper => productCopper,
        Products.sulfur => productSulfur,
        Products.copperSulfur => productCopperSulfur,
        'stajnjak' => fertManure,
        'kokosije_pelet' => fertChickenPellets,
        'glistenjak' => fertVermicompost,
        'kompost' => fertCompost,
        'drugo_djubrivo' => productOther,
        _ => productOther,
      };

  String category(String code) => switch (code) {
        PrepCategories.disease => catDisease,
        PrepCategories.pest => catPest,
        PrepCategories.foliar => catFoliar,
        PrepCategories.homemade => catHomemade,
        PrepCategories.fertilizer => catFertilizer,
        _ => catOther,
      };

  /// Naziv hraniva za polje unosa: „Fosfor (P₂O₅)".
  String nutrient(String symbol) => switch (symbol) {
        'N' => nutN,
        'P₂O₅' => nutP,
        'K₂O' => nutK,
        'CaO' => nutCa,
        'MgO' => nutMg,
        'S' => nutS,
        _ => symbol,
      };

  /// Količina đubriva: od 1000 kg u tonama.
  String fertAmountText(double kg, String unit) {
    if (unit == 'kg' && kg >= 1000) return '${numMax(kg / 1000)}\u00A0t';
    return amount(kg, unit).replaceAll(' ', '\u00A0');
  }

  /// Hraniva po hektaru: „N 14 kg · P₂O₅ 8 kg · K₂O 18 kg".
  String nutrientsPerHa(Composition c, double doseHa, {String suffix = ''}) => [
        for (final (sym, pct) in c.nutrients)
          if (pct > 0 && doseHa * pct / 100 >= 0.05)
            '$sym\u00A0${numMax(doseHa * pct / 100, doseHa * pct / 100 < 10 ? 1 : 0)}\u00A0kg$suffix',
      ].join(' · ');

  /// Naziv preparata u prskanju (stari upisi imaju šifru: bakar, sumpor...).
  String itemName(SprayItem i) => i.code != null ? product(i.code!) : i.name;

  /// Količina sa jedinicom: ispod 1 kg ili 1 L u gramima ili mililitrima.
  String amount(double v, String unit) {
    final liquid = unit == 'L';
    if (v > 0 && v < 1) return '${NumberFormat('0', localeName).format(v * 1000)} ${liquid ? 'ml' : 'g'}';
    return '${NumberFormat('0.##', localeName).format(v)} ${liquid ? 'L' : 'kg'}';
  }

  /// Broj sa najviše [digits] decimala (0,375 ili 2).
  String numMax(double v, [int digits = 2]) =>
      NumberFormat(digits == 0 ? '0' : '0.${'#' * digits}', localeName).format(v);

  String phase(String code) => switch (code) {
        Phases.budbreak => phaseBudbreak,
        Phases.shoots => phaseShoots,
        Phases.flowering => phaseFlowering,
        Phases.fruitSet => phaseFruitSet,
        Phases.veraison => phaseVeraison,
        Phases.harvest => phaseHarvest,
        _ => code,
      };

  /// Pravac reda, ceo naziv.
  String orientation(String code) => switch (code) {
        Orientations.northSouth => orientNs,
        Orientations.northeastSouthwest => orientNesw,
        Orientations.eastWest => orientEw,
        Orientations.southeastNorthwest => orientSenw,
        _ => orientationUnknown,
      };

  /// Pravac reda, skraćeno (S–J).
  String orientationShort(String code) => switch (code) {
        Orientations.northSouth => orientNsShort,
        Orientations.northeastSouthwest => orientNeswShort,
        Orientations.eastWest => orientEwShort,
        Orientations.southeastNorthwest => orientSenwShort,
        _ => '',
      };

  /// Na šta paziti u fazi.
  String phaseTip(String code) => switch (code) {
        Phases.budbreak => tipBudbreak,
        Phases.shoots => tipShoots,
        Phases.flowering => tipFlowering,
        Phases.fruitSet => tipFruitSet,
        Phases.veraison => tipVeraison,
        _ => tipHarvest,
      };

  /// Broj sa jednom decimalom, po pravopisu jezika (2,0 ili 2.0).
  String num1(double v) => NumberFormat('0.0', localeName).format(_noNegZero(v, 10));

  /// Površina u hektarima: dve decimale (0,85).
  String num2(double v) => NumberFormat('0.00', localeName).format(v);

  String num0(double v) => NumberFormat('0', localeName).format(_noNegZero(v, 1));

  /// -0,3 zaokruženo na ceo broj je 0, a ne "-0".
  static double _noNegZero(double v, int scale) => (v * scale).round() == 0 ? 0 : v;

  bool get _en => localeName.startsWith('en');

  String dayMonth(DateTime d) => DateFormat(_en ? 'MMMM d' : 'd. MMMM', localeName).format(d);

  /// Datum sa godinom, za izbor datuma unazad (12. jun 2026.).
  String dayMonthYear(DateTime d) => DateFormat(_en ? 'MMMM d, y' : 'd. MMMM y.', localeName).format(d);

  String weekday(DateTime d) => DateFormat('EEEE', localeName).format(d);

  /// Dan u nedelji, skraćeno (čet).
  String weekdayShort(DateTime d) => DateFormat('E', localeName).format(d).replaceAll('.', '');

  String fullDate(DateTime d) {
    final s = DateFormat(_en ? 'EEEE, MMMM d' : 'EEEE, d. MMMM', localeName).format(d);
    return s[0].toUpperCase() + s.substring(1);
  }
}
