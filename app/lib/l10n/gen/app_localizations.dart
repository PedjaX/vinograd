import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_sr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('sr'),
    Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn')
  ];

  /// No description provided for @appTitle.
  ///
  /// In sr, this message translates to:
  /// **'Vinograd'**
  String get appTitle;

  /// No description provided for @navToday.
  ///
  /// In sr, this message translates to:
  /// **'Danas'**
  String get navToday;

  /// No description provided for @navLog.
  ///
  /// In sr, this message translates to:
  /// **'Upiši'**
  String get navLog;

  /// No description provided for @navJournal.
  ///
  /// In sr, this message translates to:
  /// **'Dnevnik'**
  String get navJournal;

  /// No description provided for @navParcel.
  ///
  /// In sr, this message translates to:
  /// **'Vinograd'**
  String get navParcel;

  /// No description provided for @back.
  ///
  /// In sr, this message translates to:
  /// **'Nazad'**
  String get back;

  /// No description provided for @todayDo.
  ///
  /// In sr, this message translates to:
  /// **'Danas uradi'**
  String get todayDo;

  /// No description provided for @done.
  ///
  /// In sr, this message translates to:
  /// **'Urađeno'**
  String get done;

  /// No description provided for @why.
  ///
  /// In sr, this message translates to:
  /// **'Zašto?'**
  String get why;

  /// No description provided for @diseaseRisk.
  ///
  /// In sr, this message translates to:
  /// **'Rizik od bolesti'**
  String get diseaseRisk;

  /// No description provided for @riskLow.
  ///
  /// In sr, this message translates to:
  /// **'Nizak'**
  String get riskLow;

  /// No description provided for @riskMedium.
  ///
  /// In sr, this message translates to:
  /// **'Srednji'**
  String get riskMedium;

  /// No description provided for @riskHigh.
  ///
  /// In sr, this message translates to:
  /// **'Visok'**
  String get riskHigh;

  /// No description provided for @diseaseDownyMildew.
  ///
  /// In sr, this message translates to:
  /// **'Plamenjača'**
  String get diseaseDownyMildew;

  /// No description provided for @diseasePowderyMildew.
  ///
  /// In sr, this message translates to:
  /// **'Pepelnica'**
  String get diseasePowderyMildew;

  /// No description provided for @diseaseGreyMould.
  ///
  /// In sr, this message translates to:
  /// **'Siva trulež'**
  String get diseaseGreyMould;

  /// No description provided for @rainOn.
  ///
  /// In sr, this message translates to:
  /// **'Kiša {day}'**
  String rainOn(String day);

  /// No description provided for @millimeters.
  ///
  /// In sr, this message translates to:
  /// **'{value} mm'**
  String millimeters(String value);

  /// No description provided for @leafWet.
  ///
  /// In sr, this message translates to:
  /// **'Vlažan list'**
  String get leafWet;

  /// No description provided for @hours.
  ///
  /// In sr, this message translates to:
  /// **'{value} h'**
  String hours(int value);

  /// No description provided for @protectionValid.
  ///
  /// In sr, this message translates to:
  /// **'Zaštita važi'**
  String get protectionValid;

  /// No description provided for @protectionExpired.
  ///
  /// In sr, this message translates to:
  /// **'istekla'**
  String get protectionExpired;

  /// No description provided for @untilDate.
  ///
  /// In sr, this message translates to:
  /// **'do {date}'**
  String untilDate(String date);

  /// No description provided for @whatWasDone.
  ///
  /// In sr, this message translates to:
  /// **'Šta je urađeno?'**
  String get whatWasDone;

  /// No description provided for @otherWork.
  ///
  /// In sr, this message translates to:
  /// **'Ostali radovi'**
  String get otherWork;

  /// No description provided for @repeatLast.
  ///
  /// In sr, this message translates to:
  /// **'Ponovi isto kao prošli put'**
  String get repeatLast;

  /// No description provided for @lastTime.
  ///
  /// In sr, this message translates to:
  /// **'Poslednji put {date}'**
  String lastTime(String date);

  /// No description provided for @journalKindRezidba.
  ///
  /// In sr, this message translates to:
  /// **'Rezidba'**
  String get journalKindRezidba;

  /// No description provided for @journalKindZelenaRezidba.
  ///
  /// In sr, this message translates to:
  /// **'Zelena rezidba'**
  String get journalKindZelenaRezidba;

  /// No description provided for @journalKindVezivanje.
  ///
  /// In sr, this message translates to:
  /// **'Vezivanje'**
  String get journalKindVezivanje;

  /// No description provided for @journalKindDjubrenje.
  ///
  /// In sr, this message translates to:
  /// **'Đubrenje'**
  String get journalKindDjubrenje;

  /// No description provided for @journalKindZastita.
  ///
  /// In sr, this message translates to:
  /// **'Prskanje'**
  String get journalKindZastita;

  /// No description provided for @journalKindObradaZemljista.
  ///
  /// In sr, this message translates to:
  /// **'Obrada zemljišta'**
  String get journalKindObradaZemljista;

  /// No description provided for @journalKindKosenje.
  ///
  /// In sr, this message translates to:
  /// **'Košenje'**
  String get journalKindKosenje;

  /// No description provided for @journalKindNavodnjavanje.
  ///
  /// In sr, this message translates to:
  /// **'Navodnjavanje'**
  String get journalKindNavodnjavanje;

  /// No description provided for @journalKindBerba.
  ///
  /// In sr, this message translates to:
  /// **'Berba'**
  String get journalKindBerba;

  /// No description provided for @journalKindZapazanje.
  ///
  /// In sr, this message translates to:
  /// **'Zapažanje'**
  String get journalKindZapazanje;

  /// No description provided for @journalKindOstalo.
  ///
  /// In sr, this message translates to:
  /// **'Ostalo'**
  String get journalKindOstalo;

  /// No description provided for @sprayedWith.
  ///
  /// In sr, this message translates to:
  /// **'Čime je prskano?'**
  String get sprayedWith;

  /// No description provided for @productCopper.
  ///
  /// In sr, this message translates to:
  /// **'Bakar'**
  String get productCopper;

  /// No description provided for @productSulfur.
  ///
  /// In sr, this message translates to:
  /// **'Sumpor'**
  String get productSulfur;

  /// No description provided for @productCopperSulfur.
  ///
  /// In sr, this message translates to:
  /// **'Bakar + sumpor'**
  String get productCopperSulfur;

  /// No description provided for @productOther.
  ///
  /// In sr, this message translates to:
  /// **'Drugo'**
  String get productOther;

  /// No description provided for @howMuch.
  ///
  /// In sr, this message translates to:
  /// **'Koliko? (po hektaru)'**
  String get howMuch;

  /// No description provided for @less.
  ///
  /// In sr, this message translates to:
  /// **'Manje'**
  String get less;

  /// No description provided for @more.
  ///
  /// In sr, this message translates to:
  /// **'Više'**
  String get more;

  /// No description provided for @kgPerHa.
  ///
  /// In sr, this message translates to:
  /// **'kg/ha'**
  String get kgPerHa;

  /// No description provided for @totalForParcel.
  ///
  /// In sr, this message translates to:
  /// **'Za celu parcelu ({area} ha) to je {total} kg.'**
  String totalForParcel(String area, String total);

  /// No description provided for @copperThisYear.
  ///
  /// In sr, this message translates to:
  /// **'Bakar ove godine'**
  String get copperThisYear;

  /// No description provided for @copperOfLimit.
  ///
  /// In sr, this message translates to:
  /// **'{used} od {limit} kg/ha'**
  String copperOfLimit(String used, String limit);

  /// No description provided for @copperLeft.
  ///
  /// In sr, this message translates to:
  /// **'Svetlo zeleno je ovo prskanje. Ostaje još {left} kg/ha.'**
  String copperLeft(String left);

  /// No description provided for @today.
  ///
  /// In sr, this message translates to:
  /// **'Danas'**
  String get today;

  /// No description provided for @wholeParcel.
  ///
  /// In sr, this message translates to:
  /// **'Cela parcela'**
  String get wholeParcel;

  /// No description provided for @note.
  ///
  /// In sr, this message translates to:
  /// **'Beleška'**
  String get note;

  /// No description provided for @noteHint.
  ///
  /// In sr, this message translates to:
  /// **'Npr. prskano samo donji deo'**
  String get noteHint;

  /// No description provided for @save.
  ///
  /// In sr, this message translates to:
  /// **'Sačuvaj'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In sr, this message translates to:
  /// **'Sačuvano u dnevnik'**
  String get saved;

  /// No description provided for @doseWithUnit.
  ///
  /// In sr, this message translates to:
  /// **'{product}, {dose} kg/ha'**
  String doseWithUnit(String product, String dose);

  /// No description provided for @journalTitle.
  ///
  /// In sr, this message translates to:
  /// **'Dnevnik radova'**
  String get journalTitle;

  /// No description provided for @organicReport.
  ///
  /// In sr, this message translates to:
  /// **'Izveštaj za organsku kontrolu'**
  String get organicReport;

  /// No description provided for @organicReportHint.
  ///
  /// In sr, this message translates to:
  /// **'Godišnji pregled za štampu'**
  String get organicReportHint;

  /// No description provided for @journalEmpty.
  ///
  /// In sr, this message translates to:
  /// **'Još nema upisanih radova.'**
  String get journalEmpty;

  /// No description provided for @area.
  ///
  /// In sr, this message translates to:
  /// **'Površina'**
  String get area;

  /// No description provided for @rowsTimesLength.
  ///
  /// In sr, this message translates to:
  /// **'{rows} redova × {length} m'**
  String rowsTimesLength(int rows, String length);

  /// No description provided for @station.
  ///
  /// In sr, this message translates to:
  /// **'Stanica'**
  String get station;

  /// No description provided for @stationOk.
  ///
  /// In sr, this message translates to:
  /// **'Radi'**
  String get stationOk;

  /// No description provided for @stationOffline.
  ///
  /// In sr, this message translates to:
  /// **'Ne javlja se'**
  String get stationOffline;

  /// No description provided for @lastData.
  ///
  /// In sr, this message translates to:
  /// **'Podatak pre {minutes} min'**
  String lastData(int minutes);

  /// No description provided for @varieties.
  ///
  /// In sr, this message translates to:
  /// **'Sorte'**
  String get varieties;

  /// No description provided for @recentWork.
  ///
  /// In sr, this message translates to:
  /// **'Poslednji radovi'**
  String get recentWork;

  /// No description provided for @mapPlaceholder.
  ///
  /// In sr, this message translates to:
  /// **'Mapa parcele i položaj stanice'**
  String get mapPlaceholder;

  /// No description provided for @editParcel.
  ///
  /// In sr, this message translates to:
  /// **'Izmeni parcelu'**
  String get editParcel;

  /// No description provided for @comingSoon.
  ///
  /// In sr, this message translates to:
  /// **'Ovo stiže uskoro.'**
  String get comingSoon;

  /// No description provided for @language.
  ///
  /// In sr, this message translates to:
  /// **'Jezik'**
  String get language;

  /// No description provided for @sampleData.
  ///
  /// In sr, this message translates to:
  /// **'Primer podaci: zamišljen dan usred sezone. Stanica još nije povezana.'**
  String get sampleData;

  /// No description provided for @yesterday.
  ///
  /// In sr, this message translates to:
  /// **'Juče'**
  String get yesterday;

  /// No description provided for @pickDate.
  ///
  /// In sr, this message translates to:
  /// **'Izaberi datum'**
  String get pickDate;

  /// No description provided for @fertWhich.
  ///
  /// In sr, this message translates to:
  /// **'Koje đubrivo?'**
  String get fertWhich;

  /// No description provided for @fertManure.
  ///
  /// In sr, this message translates to:
  /// **'Stajnjak'**
  String get fertManure;

  /// No description provided for @fertChickenPellets.
  ///
  /// In sr, this message translates to:
  /// **'Kokošije, pelet'**
  String get fertChickenPellets;

  /// No description provided for @fertVermicompost.
  ///
  /// In sr, this message translates to:
  /// **'Glistenjak'**
  String get fertVermicompost;

  /// No description provided for @fertCompost.
  ///
  /// In sr, this message translates to:
  /// **'Kompost'**
  String get fertCompost;

  /// No description provided for @howMuchTonnes.
  ///
  /// In sr, this message translates to:
  /// **'Koliko? (tona po hektaru)'**
  String get howMuchTonnes;

  /// No description provided for @tPerHa.
  ///
  /// In sr, this message translates to:
  /// **'t/ha'**
  String get tPerHa;

  /// No description provided for @totalForParcelTonnes.
  ///
  /// In sr, this message translates to:
  /// **'Za celu parcelu ({area} ha) to je {total} t.'**
  String totalForParcelTonnes(String area, String total);

  /// No description provided for @nitrogenShare.
  ///
  /// In sr, this message translates to:
  /// **'Azot (N) u đubrivu'**
  String get nitrogenShare;

  /// No description provided for @nitrogenHint.
  ///
  /// In sr, this message translates to:
  /// **'Približna vrednost. Prepiši tačnu sa deklaracije ako je imaš.'**
  String get nitrogenHint;

  /// No description provided for @nitrogenAdded.
  ///
  /// In sr, this message translates to:
  /// **'Uneto azota: {n} kg N/ha'**
  String nitrogenAdded(String n);

  /// No description provided for @doseTonnes.
  ///
  /// In sr, this message translates to:
  /// **'{product}, {dose} t/ha'**
  String doseTonnes(String product, String dose);

  /// No description provided for @navWeather.
  ///
  /// In sr, this message translates to:
  /// **'Vreme'**
  String get navWeather;

  /// No description provided for @weatherTitle.
  ///
  /// In sr, this message translates to:
  /// **'Vreme u vinogradu'**
  String get weatherTitle;

  /// No description provided for @stationLine.
  ///
  /// In sr, this message translates to:
  /// **'Stanica {id} · podatak pre {minutes} min'**
  String stationLine(String id, int minutes);

  /// No description provided for @weatherToday.
  ///
  /// In sr, this message translates to:
  /// **'Vreme danas'**
  String get weatherToday;

  /// No description provided for @nowLabel.
  ///
  /// In sr, this message translates to:
  /// **'Sada'**
  String get nowLabel;

  /// No description provided for @minMax.
  ///
  /// In sr, this message translates to:
  /// **'Najniža / najviša'**
  String get minMax;

  /// No description provided for @degreesPair.
  ///
  /// In sr, this message translates to:
  /// **'{min}° / {max}°'**
  String degreesPair(String min, String max);

  /// No description provided for @degrees.
  ///
  /// In sr, this message translates to:
  /// **'{value}°'**
  String degrees(String value);

  /// No description provided for @rain24h.
  ///
  /// In sr, this message translates to:
  /// **'Kiša 24 h'**
  String get rain24h;

  /// No description provided for @leafWet24h.
  ///
  /// In sr, this message translates to:
  /// **'Vlažan list 24 h'**
  String get leafWet24h;

  /// No description provided for @hoursD.
  ///
  /// In sr, this message translates to:
  /// **'{value} h'**
  String hoursD(String value);

  /// No description provided for @moreWeather.
  ///
  /// In sr, this message translates to:
  /// **'Sve o vremenu'**
  String get moreWeather;

  /// No description provided for @warnings.
  ///
  /// In sr, this message translates to:
  /// **'Upozorenja'**
  String get warnings;

  /// No description provided for @warnWashedOff.
  ///
  /// In sr, this message translates to:
  /// **'Kiša je sprala zaštitu'**
  String get warnWashedOff;

  /// No description provided for @warnWashedOffBody.
  ///
  /// In sr, this message translates to:
  /// **'Od prskanja {date} palo je {mm} mm. Preko 25 mm zaštita više ne važi.'**
  String warnWashedOffBody(String date, String mm);

  /// No description provided for @warnRainWatch.
  ///
  /// In sr, this message translates to:
  /// **'Proveri zaštitu'**
  String get warnRainWatch;

  /// No description provided for @warnRainWatchBody.
  ///
  /// In sr, this message translates to:
  /// **'Od prskanja {date} palo je {mm} mm. Od 20 mm zaštita slabi, preko 25 mm je sprana.'**
  String warnRainWatchBody(String date, String mm);

  /// No description provided for @warnHeat.
  ///
  /// In sr, this message translates to:
  /// **'Vrućina: {day}'**
  String warnHeat(String day);

  /// No description provided for @warnHeatBody.
  ///
  /// In sr, this message translates to:
  /// **'Očekuje se do {t}°. Sumpor po vrućini ne prskati; ako je suvo, loza trpi.'**
  String warnHeatBody(String t);

  /// No description provided for @warnFrost.
  ///
  /// In sr, this message translates to:
  /// **'Mraz: {day}'**
  String warnFrost(String day);

  /// No description provided for @warnFrostBody.
  ///
  /// In sr, this message translates to:
  /// **'Noću do {t}°. Mladi lastari mogu da izmrznu.'**
  String warnFrostBody(String t);

  /// No description provided for @warnFrostBodyDormant.
  ///
  /// In sr, this message translates to:
  /// **'Noću do {t}°. Loza miruje, ali ovako jak mraz može da ošteti okca i stablo.'**
  String warnFrostBodyDormant(String t);

  /// No description provided for @warnFrostBodySwelling.
  ///
  /// In sr, this message translates to:
  /// **'Noću do {t}°. Nabubrela okca mogu da stradaju.'**
  String warnFrostBodySwelling(String t);

  /// No description provided for @warnFrostBodyAutumn.
  ///
  /// In sr, this message translates to:
  /// **'Noću do {t}°. Rani mraz može da ošteti lišće i nesazrelu lozu.'**
  String warnFrostBodyAutumn(String t);

  /// No description provided for @warnSprayDay.
  ///
  /// In sr, this message translates to:
  /// **'Danas je dobar dan za prskanje'**
  String get warnSprayDay;

  /// No description provided for @warnSprayDayBody.
  ///
  /// In sr, this message translates to:
  /// **'Vetar {wind} m/s, bez kiše danas i sutra.'**
  String warnSprayDayBody(String wind);

  /// No description provided for @warnSprayHot.
  ///
  /// In sr, this message translates to:
  /// **'Prskaj ujutru: posle podne do {t}°, a sumpor preko 30° može da ožeže list.'**
  String warnSprayHot(String t);

  /// No description provided for @warnNoSprayDay.
  ///
  /// In sr, this message translates to:
  /// **'Danas nije dan za prskanje'**
  String get warnNoSprayDay;

  /// No description provided for @warnNoSprayDayBody.
  ///
  /// In sr, this message translates to:
  /// **'Vetar {wind} m/s ili kiša danas ili sutra. Za prskanje vetar treba da je ispod 3 m/s.'**
  String warnNoSprayDayBody(String wind);

  /// No description provided for @rainSection.
  ///
  /// In sr, this message translates to:
  /// **'Kiša'**
  String get rainSection;

  /// No description provided for @days7.
  ///
  /// In sr, this message translates to:
  /// **'7 dana'**
  String get days7;

  /// No description provided for @days14.
  ///
  /// In sr, this message translates to:
  /// **'14 dana'**
  String get days14;

  /// No description provided for @days30.
  ///
  /// In sr, this message translates to:
  /// **'30 dana'**
  String get days30;

  /// No description provided for @sinceSeason.
  ///
  /// In sr, this message translates to:
  /// **'Od {date}'**
  String sinceSeason(String date);

  /// No description provided for @rainChart.
  ///
  /// In sr, this message translates to:
  /// **'Kiša po danima, poslednjih 30 dana'**
  String get rainChart;

  /// No description provided for @sinceSpray.
  ///
  /// In sr, this message translates to:
  /// **'Kiša od poslednjeg prskanja'**
  String get sinceSpray;

  /// No description provided for @sinceSprayShort.
  ///
  /// In sr, this message translates to:
  /// **'Kiša od prskanja'**
  String get sinceSprayShort;

  /// No description provided for @sprayOk.
  ///
  /// In sr, this message translates to:
  /// **'Zaštita drži'**
  String get sprayOk;

  /// No description provided for @sprayWatch.
  ///
  /// In sr, this message translates to:
  /// **'Zaštita slabi'**
  String get sprayWatch;

  /// No description provided for @sprayWashed.
  ///
  /// In sr, this message translates to:
  /// **'Zaštita sprana'**
  String get sprayWashed;

  /// No description provided for @sprayScaleHint.
  ///
  /// In sr, this message translates to:
  /// **'Do 20 mm zaštita drži. Od 20 mm slabi, preko 25 mm je sprana.'**
  String get sprayScaleHint;

  /// No description provided for @noSprayYet.
  ///
  /// In sr, this message translates to:
  /// **'Ove godine još nije prskano.'**
  String get noSprayYet;

  /// No description provided for @phasesSection.
  ///
  /// In sr, this message translates to:
  /// **'Fenofaze'**
  String get phasesSection;

  /// No description provided for @phasesHint.
  ///
  /// In sr, this message translates to:
  /// **'Dodirni fazu da vidiš kakvo je vreme bilo dok je trajala.'**
  String get phasesHint;

  /// No description provided for @phaseBudbreak.
  ///
  /// In sr, this message translates to:
  /// **'Pupanje'**
  String get phaseBudbreak;

  /// No description provided for @phaseFlowering.
  ///
  /// In sr, this message translates to:
  /// **'Cvetanje'**
  String get phaseFlowering;

  /// No description provided for @phaseFruitSet.
  ///
  /// In sr, this message translates to:
  /// **'Zametanje bobica'**
  String get phaseFruitSet;

  /// No description provided for @phaseVeraison.
  ///
  /// In sr, this message translates to:
  /// **'Šarak'**
  String get phaseVeraison;

  /// No description provided for @phaseHarvest.
  ///
  /// In sr, this message translates to:
  /// **'Berba'**
  String get phaseHarvest;

  /// No description provided for @phaseRange.
  ///
  /// In sr, this message translates to:
  /// **'{from} – {to}'**
  String phaseRange(String from, String to);

  /// No description provided for @phaseOngoing.
  ///
  /// In sr, this message translates to:
  /// **'od {from}, traje'**
  String phaseOngoing(String from);

  /// No description provided for @daysCount.
  ///
  /// In sr, this message translates to:
  /// **'{n, plural, one{{n} dan} other{{n} dana}}'**
  String daysCount(int n);

  /// No description provided for @phaseNow.
  ///
  /// In sr, this message translates to:
  /// **'SADA'**
  String get phaseNow;

  /// No description provided for @markPhase.
  ///
  /// In sr, this message translates to:
  /// **'Označi početak faze'**
  String get markPhase;

  /// No description provided for @markPhaseHint.
  ///
  /// In sr, this message translates to:
  /// **'Koja faza je počela danas?'**
  String get markPhaseHint;

  /// No description provided for @phaseMarked.
  ///
  /// In sr, this message translates to:
  /// **'Upisano u dnevnik: {phase}'**
  String phaseMarked(String phase);

  /// No description provided for @phaseStarted.
  ///
  /// In sr, this message translates to:
  /// **'Počela faza: {phase}'**
  String phaseStarted(String phase);

  /// No description provided for @weatherInPhase.
  ///
  /// In sr, this message translates to:
  /// **'Vreme u ovoj fazi'**
  String get weatherInPhase;

  /// No description provided for @statRain.
  ///
  /// In sr, this message translates to:
  /// **'Kiša'**
  String get statRain;

  /// No description provided for @statRainDays.
  ///
  /// In sr, this message translates to:
  /// **'Kišnih dana'**
  String get statRainDays;

  /// No description provided for @statTempMean.
  ///
  /// In sr, this message translates to:
  /// **'Prosečna temperatura'**
  String get statTempMean;

  /// No description provided for @statLeafWet.
  ///
  /// In sr, this message translates to:
  /// **'Vlažan list'**
  String get statLeafWet;

  /// No description provided for @statSun.
  ///
  /// In sr, this message translates to:
  /// **'Sunce'**
  String get statSun;

  /// No description provided for @statRadiation.
  ///
  /// In sr, this message translates to:
  /// **'Sunčevo zračenje'**
  String get statRadiation;

  /// No description provided for @statGdd.
  ///
  /// In sr, this message translates to:
  /// **'Toplotna suma'**
  String get statGdd;

  /// No description provided for @statHotDays.
  ///
  /// In sr, this message translates to:
  /// **'Dani preko 35°'**
  String get statHotDays;

  /// No description provided for @statEt0.
  ///
  /// In sr, this message translates to:
  /// **'Isparavanje (ET0)'**
  String get statEt0;

  /// No description provided for @kwh.
  ///
  /// In sr, this message translates to:
  /// **'{value} kWh/m²'**
  String kwh(String value);

  /// No description provided for @gddValue.
  ///
  /// In sr, this message translates to:
  /// **'{value} °C'**
  String gddValue(String value);

  /// No description provided for @tipBudbreak.
  ///
  /// In sr, this message translates to:
  /// **'Dok su lastari mladi, najveća opasnost je mraz.'**
  String get tipBudbreak;

  /// No description provided for @tipFlowering.
  ///
  /// In sr, this message translates to:
  /// **'Kiša i hladno u cvetanju smanjuju oplodnju, pa grozd bude rehuljav.'**
  String get tipFlowering;

  /// No description provided for @tipFruitSet.
  ///
  /// In sr, this message translates to:
  /// **'Do zatvaranja grozda bobice su najosetljivije na plamenjaču i pepelnicu.'**
  String get tipFruitSet;

  /// No description provided for @tipVeraison.
  ///
  /// In sr, this message translates to:
  /// **'U šarku je najvažnija kiša: mnogo kiše posle suše vodi pucanju bobica i sivoj truleži.'**
  String get tipVeraison;

  /// No description provided for @tipHarvest.
  ///
  /// In sr, this message translates to:
  /// **'Kiša pred berbu razvodnjava šećer i širi sivu trulež.'**
  String get tipHarvest;

  /// No description provided for @gddSection.
  ///
  /// In sr, this message translates to:
  /// **'Toplotna suma'**
  String get gddSection;

  /// No description provided for @gddExplain.
  ///
  /// In sr, this message translates to:
  /// **'Zbir toplih stepeni iznad 10 °C od 1. aprila. Što je veći, loza je dalje odmakla. Kad se skupi istorija, videće se poređenje sa prošlom godinom.'**
  String get gddExplain;

  /// No description provided for @gddTodayAdd.
  ///
  /// In sr, this message translates to:
  /// **'+{value} danas'**
  String gddTodayAdd(String value);

  /// No description provided for @forecastSection.
  ///
  /// In sr, this message translates to:
  /// **'Prognoza'**
  String get forecastSection;

  /// No description provided for @seasonSection.
  ///
  /// In sr, this message translates to:
  /// **'Sezona ukratko'**
  String get seasonSection;

  /// No description provided for @frostDays.
  ///
  /// In sr, this message translates to:
  /// **'Mrazni dani'**
  String get frostDays;

  /// No description provided for @frostLast.
  ///
  /// In sr, this message translates to:
  /// **'poslednji {date}, {t}°'**
  String frostLast(String date, String t);

  /// No description provided for @stationSection.
  ///
  /// In sr, this message translates to:
  /// **'Stanje stanice'**
  String get stationSection;

  /// No description provided for @battery.
  ///
  /// In sr, this message translates to:
  /// **'Baterija'**
  String get battery;

  /// No description provided for @batteryGood.
  ///
  /// In sr, this message translates to:
  /// **'Dobra'**
  String get batteryGood;

  /// No description provided for @batteryLow.
  ///
  /// In sr, this message translates to:
  /// **'Slaba'**
  String get batteryLow;

  /// No description provided for @solarPanel.
  ///
  /// In sr, this message translates to:
  /// **'Solarni panel'**
  String get solarPanel;

  /// No description provided for @solarCharging.
  ///
  /// In sr, this message translates to:
  /// **'Puni'**
  String get solarCharging;

  /// No description provided for @solarIdle.
  ///
  /// In sr, this message translates to:
  /// **'Ne puni (noć ili oblačno)'**
  String get solarIdle;

  /// No description provided for @volts.
  ///
  /// In sr, this message translates to:
  /// **'{value} V'**
  String volts(String value);

  /// No description provided for @lastDataLabel.
  ///
  /// In sr, this message translates to:
  /// **'Poslednji podatak'**
  String get lastDataLabel;

  /// No description provided for @minutesAgo.
  ///
  /// In sr, this message translates to:
  /// **'pre {minutes} min'**
  String minutesAgo(int minutes);

  /// No description provided for @hoursAgo.
  ///
  /// In sr, this message translates to:
  /// **'pre {hours} h'**
  String hoursAgo(int hours);

  /// No description provided for @daysAgo.
  ///
  /// In sr, this message translates to:
  /// **'pre {days} dana'**
  String daysAgo(int days);

  /// No description provided for @noDataYet.
  ///
  /// In sr, this message translates to:
  /// **'još nema podataka'**
  String get noDataYet;

  /// No description provided for @gaps30.
  ///
  /// In sr, this message translates to:
  /// **'Prekidi u 30 dana'**
  String get gaps30;

  /// No description provided for @gapsValue.
  ///
  /// In sr, this message translates to:
  /// **'{n}, najduži {h} h'**
  String gapsValue(int n, String h);

  /// No description provided for @noGaps.
  ///
  /// In sr, this message translates to:
  /// **'Nije bilo'**
  String get noGaps;

  /// No description provided for @hourlyDetails.
  ///
  /// In sr, this message translates to:
  /// **'Detalji po satu'**
  String get hourlyDetails;

  /// No description provided for @hourlyTitle.
  ///
  /// In sr, this message translates to:
  /// **'Poslednja 24 sata'**
  String get hourlyTitle;

  /// No description provided for @colHour.
  ///
  /// In sr, this message translates to:
  /// **'Sat'**
  String get colHour;

  /// No description provided for @colTemp.
  ///
  /// In sr, this message translates to:
  /// **'Temp.'**
  String get colTemp;

  /// No description provided for @colHumidity.
  ///
  /// In sr, this message translates to:
  /// **'Vlaga'**
  String get colHumidity;

  /// No description provided for @colDew.
  ///
  /// In sr, this message translates to:
  /// **'Rosa'**
  String get colDew;

  /// No description provided for @colRain.
  ///
  /// In sr, this message translates to:
  /// **'Kiša'**
  String get colRain;

  /// No description provided for @colLeaf.
  ///
  /// In sr, this message translates to:
  /// **'List'**
  String get colLeaf;

  /// No description provided for @colWind.
  ///
  /// In sr, this message translates to:
  /// **'Vetar'**
  String get colWind;

  /// No description provided for @colSun.
  ///
  /// In sr, this message translates to:
  /// **'Sunce'**
  String get colSun;

  /// No description provided for @hourlyLegend.
  ///
  /// In sr, this message translates to:
  /// **'Vlaga: vlažnost vazduha u %. Rosa: tačka rose u °C. List: minuta vlažnog lista u satu. Vetar u m/s. Sunce: zračenje u W/m².'**
  String get hourlyLegend;

  /// No description provided for @hourlySwipe.
  ///
  /// In sr, this message translates to:
  /// **'Povucite tabelu levo-desno za ostale kolone.'**
  String get hourlySwipe;

  /// No description provided for @loading.
  ///
  /// In sr, this message translates to:
  /// **'Učitavam podatke iz vinograda…'**
  String get loading;

  /// No description provided for @loadError.
  ///
  /// In sr, this message translates to:
  /// **'Server nije dostupan. Proverite da li Docker Desktop radi, pa pokušajte ponovo.'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In sr, this message translates to:
  /// **'Pokušaj ponovo'**
  String get retry;

  /// No description provided for @notSaved.
  ///
  /// In sr, this message translates to:
  /// **'Nije sačuvano: {error}'**
  String notSaved(String error);

  /// No description provided for @noForecast.
  ///
  /// In sr, this message translates to:
  /// **'Prognoza'**
  String get noForecast;

  /// No description provided for @forecastMissing.
  ///
  /// In sr, this message translates to:
  /// **'Prognoza trenutno nije dostupna. Proverite internet vezu računara.'**
  String get forecastMissing;

  /// No description provided for @forecastLearning.
  ///
  /// In sr, this message translates to:
  /// **'Prognoza se poredi sa stanicom. Upoređeno {days} od potrebnih {need} dana, zatim počinje ispravka temperature i vlažnosti.'**
  String forecastLearning(int days, int need);

  /// No description provided for @forecastCorrected.
  ///
  /// In sr, this message translates to:
  /// **'Temperatura je ispravljena prema stanici. Prosečna greška {err}°, bez ispravke {raw}°.'**
  String forecastCorrected(String err, String raw);

  /// No description provided for @forecastCorrectedHumidity.
  ///
  /// In sr, this message translates to:
  /// **'Vlažnost vazduha u prognozi je ispravljena prema stanici.'**
  String get forecastCorrectedHumidity;

  /// No description provided for @forecastNoCorrection.
  ///
  /// In sr, this message translates to:
  /// **'Prognoza je upoređena sa stanicom i ispravka sada nije potrebna. Prosečna greška temperature {raw}°.'**
  String forecastNoCorrection(String raw);

  /// No description provided for @phaseShoots.
  ///
  /// In sr, this message translates to:
  /// **'Lastari 10 cm'**
  String get phaseShoots;

  /// No description provided for @tipShoots.
  ///
  /// In sr, this message translates to:
  /// **'Lastari od 10 cm su osetljivi na plamenjaču: kiša od 10 mm pri 10 °C može da izazove prvu zarazu (pravilo 3-10).'**
  String get tipShoots;

  /// No description provided for @noPhasesYet.
  ///
  /// In sr, this message translates to:
  /// **'Još nema označenih faza ove sezone. Kada faza počne, označite je ovde ili na ekranu Vinograd.'**
  String get noPhasesYet;

  /// No description provided for @phasesThisSeason.
  ///
  /// In sr, this message translates to:
  /// **'Fenofaze, sezona {year}'**
  String phasesThisSeason(String year);

  /// No description provided for @phasesWhy.
  ///
  /// In sr, this message translates to:
  /// **'Novu fazu upišite u Upiši → Fenofaza. Ovde dodirnite datum da ga promenite ili obrišete. Od faza zavise procena bolesti i saveti.'**
  String get phasesWhy;

  /// No description provided for @phaseNotMarked.
  ///
  /// In sr, this message translates to:
  /// **'nije označeno'**
  String get phaseNotMarked;

  /// No description provided for @phaseMarkedOn.
  ///
  /// In sr, this message translates to:
  /// **'Upisano: {phase}, {date}'**
  String phaseMarkedOn(String phase, String date);

  /// No description provided for @phaseStartedOn.
  ///
  /// In sr, this message translates to:
  /// **'Počela je {date}. Izaberite drugi dan ako treba ispraviti.'**
  String phaseStartedOn(String date);

  /// No description provided for @phaseWhenStarted.
  ///
  /// In sr, this message translates to:
  /// **'Kada je počela?'**
  String get phaseWhenStarted;

  /// No description provided for @shootsHint.
  ///
  /// In sr, this message translates to:
  /// **'Označite dan kada su lastari dugi oko 10 cm (3 do 4 lista).'**
  String get shootsHint;

  /// No description provided for @otherDay.
  ///
  /// In sr, this message translates to:
  /// **'Drugi dan…'**
  String get otherDay;

  /// No description provided for @phaseRemove.
  ///
  /// In sr, this message translates to:
  /// **'Obriši oznaku'**
  String get phaseRemove;

  /// No description provided for @phaseRemoved.
  ///
  /// In sr, this message translates to:
  /// **'Obrisana oznaka: {phase}'**
  String phaseRemoved(String phase);

  /// No description provided for @areaNotEntered.
  ///
  /// In sr, this message translates to:
  /// **'Upišite redove i razmak'**
  String get areaNotEntered;

  /// No description provided for @noVarieties.
  ///
  /// In sr, this message translates to:
  /// **'Još nema upisanih sorti.'**
  String get noVarieties;

  /// No description provided for @cadastralMunicipalityShort.
  ///
  /// In sr, this message translates to:
  /// **'KO {name}'**
  String cadastralMunicipalityShort(String name);

  /// No description provided for @openInMaps.
  ///
  /// In sr, this message translates to:
  /// **'Otvori u Google mapama'**
  String get openInMaps;

  /// No description provided for @fixFields.
  ///
  /// In sr, this message translates to:
  /// **'Proverite polja označena crveno.'**
  String get fixFields;

  /// No description provided for @badNumber.
  ///
  /// In sr, this message translates to:
  /// **'Upišite broj, na primer 2,5'**
  String get badNumber;

  /// No description provided for @rowsUnit.
  ///
  /// In sr, this message translates to:
  /// **'redova'**
  String get rowsUnit;

  /// No description provided for @rowLength.
  ///
  /// In sr, this message translates to:
  /// **'Dužina jednog reda'**
  String get rowLength;

  /// No description provided for @rowSpacing.
  ///
  /// In sr, this message translates to:
  /// **'Razmak između redova'**
  String get rowSpacing;

  /// No description provided for @rowSpacingHint.
  ///
  /// In sr, this message translates to:
  /// **'na primer 2,5'**
  String get rowSpacingHint;

  /// No description provided for @vineSpacing.
  ///
  /// In sr, this message translates to:
  /// **'Razmak čokota u redu'**
  String get vineSpacing;

  /// No description provided for @optional.
  ///
  /// In sr, this message translates to:
  /// **'nije obavezno'**
  String get optional;

  /// No description provided for @removeVariety.
  ///
  /// In sr, this message translates to:
  /// **'Ukloni sortu'**
  String get removeVariety;

  /// No description provided for @addVariety.
  ///
  /// In sr, this message translates to:
  /// **'Nova sorta'**
  String get addVariety;

  /// No description provided for @addVarietyHint.
  ///
  /// In sr, this message translates to:
  /// **'na primer Tamjanika'**
  String get addVarietyHint;

  /// No description provided for @add.
  ///
  /// In sr, this message translates to:
  /// **'Dodaj'**
  String get add;

  /// No description provided for @cadastralMunicipality.
  ///
  /// In sr, this message translates to:
  /// **'Katastarska opština'**
  String get cadastralMunicipality;

  /// No description provided for @cadastralMunicipalityHint.
  ///
  /// In sr, this message translates to:
  /// **'na primer Sremski Karlovci'**
  String get cadastralMunicipalityHint;

  /// No description provided for @cadastralNumber.
  ///
  /// In sr, this message translates to:
  /// **'Broj katastarske parcele'**
  String get cadastralNumber;

  /// No description provided for @coordinates.
  ///
  /// In sr, this message translates to:
  /// **'Koordinate sa Google mapa'**
  String get coordinates;

  /// No description provided for @coordinatesHelp.
  ///
  /// In sr, this message translates to:
  /// **'Telefon: u Google mapama dugo pritisnite sredinu parcele i kopirajte brojeve iz polja za pretragu. Računar: desni klik na parcelu, pa klik na brojeve. Zatim ih nalepite ovde.'**
  String get coordinatesHelp;

  /// No description provided for @coordinatesInvalid.
  ///
  /// In sr, this message translates to:
  /// **'Ne prepoznajem koordinate. Primer: 45.17950, 19.93060'**
  String get coordinatesInvalid;

  /// No description provided for @checkOnMap.
  ///
  /// In sr, this message translates to:
  /// **'Proveri na mapi'**
  String get checkOnMap;

  /// No description provided for @cadastreNote.
  ///
  /// In sr, this message translates to:
  /// **'Granice parcela iz katastra za sada ne mogu da se preuzmu same, jer RGZ nema javni servis za to. Površinu prepišite iz lista nepokretnosti, a položaj iz Google mapa.'**
  String get cadastreNote;

  /// No description provided for @renameHolding.
  ///
  /// In sr, this message translates to:
  /// **'Promeni naziv poseda'**
  String get renameHolding;

  /// No description provided for @holdingName.
  ///
  /// In sr, this message translates to:
  /// **'Naziv poseda'**
  String get holdingName;

  /// No description provided for @planted.
  ///
  /// In sr, this message translates to:
  /// **'Zasađeno'**
  String get planted;

  /// No description provided for @ofCadastral.
  ///
  /// In sr, this message translates to:
  /// **'od {ha} ha parcela ({percent}%)'**
  String ofCadastral(String ha, String percent);

  /// No description provided for @rowsCount.
  ///
  /// In sr, this message translates to:
  /// **'{n, plural, one{{n} red} few{{n} reda} other{{n} redova}}'**
  String rowsCount(int n);

  /// No description provided for @vinesCount.
  ///
  /// In sr, this message translates to:
  /// **'{n, plural, one{{n} čokot} few{{n} čokota} other{{n} čokota}}'**
  String vinesCount(int n);

  /// No description provided for @vineyardsSection.
  ///
  /// In sr, this message translates to:
  /// **'Vinogradi'**
  String get vineyardsSection;

  /// No description provided for @addVineyard.
  ///
  /// In sr, this message translates to:
  /// **'Dodaj vinograd'**
  String get addVineyard;

  /// No description provided for @editVineyard.
  ///
  /// In sr, this message translates to:
  /// **'Vinograd'**
  String get editVineyard;

  /// No description provided for @deleteVineyard.
  ///
  /// In sr, this message translates to:
  /// **'Obriši vinograd'**
  String get deleteVineyard;

  /// No description provided for @deleteVineyardQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Obrisati vinograd „{name}“?'**
  String deleteVineyardQuestion(String name);

  /// No description provided for @deleteVineyardHint.
  ///
  /// In sr, this message translates to:
  /// **'Brišu se njegovi redovi i parcele. Dnevnik ostaje.'**
  String get deleteVineyardHint;

  /// No description provided for @deleteMainVineyardHint.
  ///
  /// In sr, this message translates to:
  /// **'Brišu se njegovi redovi i parcele. Stanica, dnevnik i fenofaze prelaze na vinograd „{other}“.'**
  String deleteMainVineyardHint(String other);

  /// No description provided for @cancel.
  ///
  /// In sr, this message translates to:
  /// **'Odustani'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In sr, this message translates to:
  /// **'Obriši'**
  String get delete;

  /// No description provided for @vineyardDeleted.
  ///
  /// In sr, this message translates to:
  /// **'Vinograd je obrisan'**
  String get vineyardDeleted;

  /// No description provided for @vineyardSaved.
  ///
  /// In sr, this message translates to:
  /// **'Vinograd je sačuvan'**
  String get vineyardSaved;

  /// No description provided for @noCadastralShort.
  ///
  /// In sr, this message translates to:
  /// **'Katastarske parcele nisu upisane'**
  String get noCadastralShort;

  /// No description provided for @vineyardName.
  ///
  /// In sr, this message translates to:
  /// **'Naziv vinograda'**
  String get vineyardName;

  /// No description provided for @vineyardNameHint.
  ///
  /// In sr, this message translates to:
  /// **'na primer Vinograd kod kuće'**
  String get vineyardNameHint;

  /// No description provided for @nameRequired.
  ///
  /// In sr, this message translates to:
  /// **'Upišite naziv.'**
  String get nameRequired;

  /// No description provided for @spacingSection.
  ///
  /// In sr, this message translates to:
  /// **'Razmaci'**
  String get spacingSection;

  /// No description provided for @vineSpacingHint.
  ///
  /// In sr, this message translates to:
  /// **'na primer 1,2'**
  String get vineSpacingHint;

  /// No description provided for @rowsSection.
  ///
  /// In sr, this message translates to:
  /// **'Redovi ({n})'**
  String rowsSection(int n);

  /// No description provided for @noRows.
  ///
  /// In sr, this message translates to:
  /// **'Još nema upisanih redova. Redove sa istim podacima upišite odjednom.'**
  String get noRows;

  /// No description provided for @rowSingle.
  ///
  /// In sr, this message translates to:
  /// **'Red {n}'**
  String rowSingle(int n);

  /// No description provided for @rowRange.
  ///
  /// In sr, this message translates to:
  /// **'Redovi {from}–{to}'**
  String rowRange(int from, int to);

  /// No description provided for @addRows.
  ///
  /// In sr, this message translates to:
  /// **'Dodaj redove'**
  String get addRows;

  /// No description provided for @editRows.
  ///
  /// In sr, this message translates to:
  /// **'Izmeni redove'**
  String get editRows;

  /// No description provided for @cadastralSection.
  ///
  /// In sr, this message translates to:
  /// **'Katastarske parcele'**
  String get cadastralSection;

  /// No description provided for @noCadastral.
  ///
  /// In sr, this message translates to:
  /// **'Upišite parcele na kojima je vinograd, sa površinom iz katastra, da bi se videlo koliko je zasađeno.'**
  String get noCadastral;

  /// No description provided for @addCadastral.
  ///
  /// In sr, this message translates to:
  /// **'Dodaj katastarsku parcelu'**
  String get addCadastral;

  /// No description provided for @cadastralParcel.
  ///
  /// In sr, this message translates to:
  /// **'Katastarska parcela'**
  String get cadastralParcel;

  /// No description provided for @cadastralUnnamed.
  ///
  /// In sr, this message translates to:
  /// **'Parcela bez broja'**
  String get cadastralUnnamed;

  /// No description provided for @removeCadastral.
  ///
  /// In sr, this message translates to:
  /// **'Ukloni parcelu'**
  String get removeCadastral;

  /// No description provided for @cadastralArea.
  ///
  /// In sr, this message translates to:
  /// **'Površina parcele'**
  String get cadastralArea;

  /// No description provided for @cadastralAreaHint.
  ///
  /// In sr, this message translates to:
  /// **'Iz lista nepokretnosti, u kvadratnim metrima (1 ar = 100 m², 1 ha = 10.000 m²).'**
  String get cadastralAreaHint;

  /// No description provided for @areaM2.
  ///
  /// In sr, this message translates to:
  /// **'{m2} m²'**
  String areaM2(String m2);

  /// No description provided for @sizeRows.
  ///
  /// In sr, this message translates to:
  /// **'Redova'**
  String get sizeRows;

  /// No description provided for @sizeVines.
  ///
  /// In sr, this message translates to:
  /// **'Čokota'**
  String get sizeVines;

  /// No description provided for @sizeLength.
  ///
  /// In sr, this message translates to:
  /// **'Dužina (prosečan red)'**
  String get sizeLength;

  /// No description provided for @sizeWidth.
  ///
  /// In sr, this message translates to:
  /// **'Širina (redovi × razmak)'**
  String get sizeWidth;

  /// No description provided for @sizePlanted.
  ///
  /// In sr, this message translates to:
  /// **'Zasađeno'**
  String get sizePlanted;

  /// No description provided for @sizeCadastral.
  ///
  /// In sr, this message translates to:
  /// **'Površina parcela'**
  String get sizeCadastral;

  /// No description provided for @plantedShare.
  ///
  /// In sr, this message translates to:
  /// **'Vinograd zauzima {percent}% površine parcela.'**
  String plantedShare(String percent);

  /// No description provided for @sizeHow.
  ///
  /// In sr, this message translates to:
  /// **'Upišite razmak između redova i redove; dužina, širina i površina se računaju same.'**
  String get sizeHow;

  /// No description provided for @rowNeedsLengthOrVines.
  ///
  /// In sr, this message translates to:
  /// **'Upišite dužinu reda ili broj čokota.'**
  String get rowNeedsLengthOrVines;

  /// No description provided for @rowNeedsVineSpacing.
  ///
  /// In sr, this message translates to:
  /// **'Bez dužine reda treba upisati razmak čokota u redu (na prethodnom ekranu).'**
  String get rowNeedsVineSpacing;

  /// No description provided for @rowCountInvalid.
  ///
  /// In sr, this message translates to:
  /// **'Upišite koliko redova dodajete (1 do 1000).'**
  String get rowCountInvalid;

  /// No description provided for @rowRangeInvalid.
  ///
  /// In sr, this message translates to:
  /// **'Redovi moraju biti od 1 do {n}, a „od“ ne veći od „do“.'**
  String rowRangeInvalid(int n);

  /// No description provided for @computedLength.
  ///
  /// In sr, this message translates to:
  /// **'Dužina reda: {m} m'**
  String computedLength(String m);

  /// No description provided for @computedVines.
  ///
  /// In sr, this message translates to:
  /// **'{n, plural, one{U redu je oko {n} čokot} few{U redu su oko {n} čokota} other{U redu je oko {n} čokota}}'**
  String computedVines(int n);

  /// No description provided for @howManyRows.
  ///
  /// In sr, this message translates to:
  /// **'Koliko redova'**
  String get howManyRows;

  /// No description provided for @howManyRowsHint.
  ///
  /// In sr, this message translates to:
  /// **'Redovi sa istim podacima upisuju se odjednom; kasnije svaki može da se izmeni.'**
  String get howManyRowsHint;

  /// No description provided for @fromRow.
  ///
  /// In sr, this message translates to:
  /// **'Od reda'**
  String get fromRow;

  /// No description provided for @toRow.
  ///
  /// In sr, this message translates to:
  /// **'Do reda'**
  String get toRow;

  /// No description provided for @rangeHint.
  ///
  /// In sr, this message translates to:
  /// **'Izmena važi za sve redove od–do. Za jedan red upišite isti broj u oba polja.'**
  String get rangeHint;

  /// No description provided for @variety.
  ///
  /// In sr, this message translates to:
  /// **'Sorta'**
  String get variety;

  /// No description provided for @varietyInRows.
  ///
  /// In sr, this message translates to:
  /// **'Sorta u ovim redovima'**
  String get varietyInRows;

  /// No description provided for @rowSize.
  ///
  /// In sr, this message translates to:
  /// **'Dužina reda'**
  String get rowSize;

  /// No description provided for @vinesPerRow.
  ///
  /// In sr, this message translates to:
  /// **'Broj čokota u redu'**
  String get vinesPerRow;

  /// No description provided for @lengthOrVinesHint.
  ///
  /// In sr, this message translates to:
  /// **'Dovoljno je jedno: dužina se računa iz broja čokota × {spacing} m, i obrnuto.'**
  String lengthOrVinesHint(String spacing);

  /// No description provided for @lengthOrVinesNoSpacing.
  ///
  /// In sr, this message translates to:
  /// **'Upišite dužinu reda. Ako upišete razmak čokota, dovoljan je i broj čokota.'**
  String get lengthOrVinesNoSpacing;

  /// No description provided for @orientationSection.
  ///
  /// In sr, this message translates to:
  /// **'Pravac reda'**
  String get orientationSection;

  /// No description provided for @orientationUnknown.
  ///
  /// In sr, this message translates to:
  /// **'ne znam'**
  String get orientationUnknown;

  /// No description provided for @orientNs.
  ///
  /// In sr, this message translates to:
  /// **'sever–jug'**
  String get orientNs;

  /// No description provided for @orientNesw.
  ///
  /// In sr, this message translates to:
  /// **'severoistok–jugozapad'**
  String get orientNesw;

  /// No description provided for @orientEw.
  ///
  /// In sr, this message translates to:
  /// **'istok–zapad'**
  String get orientEw;

  /// No description provided for @orientSenw.
  ///
  /// In sr, this message translates to:
  /// **'jugoistok–severozapad'**
  String get orientSenw;

  /// No description provided for @orientNsShort.
  ///
  /// In sr, this message translates to:
  /// **'S–J'**
  String get orientNsShort;

  /// No description provided for @orientNeswShort.
  ///
  /// In sr, this message translates to:
  /// **'SI–JZ'**
  String get orientNeswShort;

  /// No description provided for @orientEwShort.
  ///
  /// In sr, this message translates to:
  /// **'I–Z'**
  String get orientEwShort;

  /// No description provided for @orientSenwShort.
  ///
  /// In sr, this message translates to:
  /// **'JI–SZ'**
  String get orientSenwShort;

  /// No description provided for @elevationSection.
  ///
  /// In sr, this message translates to:
  /// **'Nadmorska visina'**
  String get elevationSection;

  /// No description provided for @elevStart.
  ///
  /// In sr, this message translates to:
  /// **'Početak reda'**
  String get elevStart;

  /// No description provided for @elevEnd.
  ///
  /// In sr, this message translates to:
  /// **'Kraj reda'**
  String get elevEnd;

  /// No description provided for @elevationHint.
  ///
  /// In sr, this message translates to:
  /// **'U metrima; nije obavezno. Na Google mapama: sloj „Teren“ ili aplikacija za GPS.'**
  String get elevationHint;

  /// No description provided for @deleteRows.
  ///
  /// In sr, this message translates to:
  /// **'Obriši ove redove'**
  String get deleteRows;

  /// No description provided for @apply.
  ///
  /// In sr, this message translates to:
  /// **'Primeni'**
  String get apply;

  /// No description provided for @sprayWhere.
  ///
  /// In sr, this message translates to:
  /// **'Gde ste prskali?'**
  String get sprayWhere;

  /// No description provided for @sprayArea.
  ///
  /// In sr, this message translates to:
  /// **'Poprskano {area} ha'**
  String sprayArea(String area);

  /// No description provided for @sprayAreaLabel.
  ///
  /// In sr, this message translates to:
  /// **'Poprskana površina'**
  String get sprayAreaLabel;

  /// No description provided for @sprayAreaMissing.
  ///
  /// In sr, this message translates to:
  /// **'Upišite poprskanu površinu, da bi se izračunala doza po hektaru.'**
  String get sprayAreaMissing;

  /// No description provided for @waterTitle.
  ///
  /// In sr, this message translates to:
  /// **'Koliko vode?'**
  String get waterTitle;

  /// No description provided for @waterPerHa.
  ///
  /// In sr, this message translates to:
  /// **'To je {value} L vode po hektaru.'**
  String waterPerHa(String value);

  /// No description provided for @waterHint.
  ///
  /// In sr, this message translates to:
  /// **'Ukupno za ovo prskanje. Ako ste rezervoar punili više puta, saberite.'**
  String get waterHint;

  /// No description provided for @tankTitle.
  ///
  /// In sr, this message translates to:
  /// **'Šta je u rezervoaru?'**
  String get tankTitle;

  /// No description provided for @tankEmpty.
  ///
  /// In sr, this message translates to:
  /// **'Dodajte bar jedan preparat.'**
  String get tankEmpty;

  /// No description provided for @addPreparation.
  ///
  /// In sr, this message translates to:
  /// **'Dodaj preparat'**
  String get addPreparation;

  /// No description provided for @amountLabel.
  ///
  /// In sr, this message translates to:
  /// **'Koliko ste stavili'**
  String get amountLabel;

  /// No description provided for @removeItem.
  ///
  /// In sr, this message translates to:
  /// **'Ukloni iz rezervoara'**
  String get removeItem;

  /// No description provided for @sprayConcentration.
  ///
  /// In sr, this message translates to:
  /// **'{value} % u vodi'**
  String sprayConcentration(String value);

  /// No description provided for @sprayCopper.
  ///
  /// In sr, this message translates to:
  /// **'bakar {value} kg/ha'**
  String sprayCopper(String value);

  /// No description provided for @sprayNitrogen.
  ///
  /// In sr, this message translates to:
  /// **'azot {value} kg/ha'**
  String sprayNitrogen(String value);

  /// No description provided for @sprayWaterLine.
  ///
  /// In sr, this message translates to:
  /// **'Voda {water} L ({perHa} L/ha), {area} ha'**
  String sprayWaterLine(String water, String perHa, String area);

  /// No description provided for @andMore.
  ///
  /// In sr, this message translates to:
  /// **'{first} i još {count}'**
  String andMore(String first, String count);

  /// No description provided for @pickPreparation.
  ///
  /// In sr, this message translates to:
  /// **'Izaberite preparat'**
  String get pickPreparation;

  /// No description provided for @editLibrary.
  ///
  /// In sr, this message translates to:
  /// **'Uredi spisak preparata'**
  String get editLibrary;

  /// No description provided for @suggestedAmount.
  ///
  /// In sr, this message translates to:
  /// **'Količina je predlog iz spiska preparata. Proverite etiketu.'**
  String get suggestedAmount;

  /// No description provided for @noDiseaseProtection.
  ///
  /// In sr, this message translates to:
  /// **'Ovo prskanje se ne računa kao zaštita od bolesti (nema preparata označenog za plamenjaču, pepelnicu ili sivu trulež).'**
  String get noDiseaseProtection;

  /// No description provided for @catDisease.
  ///
  /// In sr, this message translates to:
  /// **'Zaštita od bolesti'**
  String get catDisease;

  /// No description provided for @catPest.
  ///
  /// In sr, this message translates to:
  /// **'Zaštita od štetočina'**
  String get catPest;

  /// No description provided for @catFoliar.
  ///
  /// In sr, this message translates to:
  /// **'Folijarna prihrana i biostimulatori'**
  String get catFoliar;

  /// No description provided for @catHomemade.
  ///
  /// In sr, this message translates to:
  /// **'Domaći biljni preparati'**
  String get catHomemade;

  /// No description provided for @catOther.
  ///
  /// In sr, this message translates to:
  /// **'Ostalo'**
  String get catOther;

  /// No description provided for @preparationsTitle.
  ///
  /// In sr, this message translates to:
  /// **'Preparati'**
  String get preparationsTitle;

  /// No description provided for @preparationsIntro.
  ///
  /// In sr, this message translates to:
  /// **'Sve što ide u prskalicu: zaštita, folijarna prihrana i domaći preparati. Alge i aminokiseline su folijarna prihrana: upisuju se u isto prskanje (npr. sa bakrom ili sumporom), a azot iz njih se računa u prihranu. Đubriva koja idu u zemlju (stajnjak, kompost, pelet) su na kraju spiska i upisuju se kao đubrenje.'**
  String get preparationsIntro;

  /// No description provided for @newPreparation.
  ///
  /// In sr, this message translates to:
  /// **'Novi preparat'**
  String get newPreparation;

  /// No description provided for @editPreparation.
  ///
  /// In sr, this message translates to:
  /// **'Preparat'**
  String get editPreparation;

  /// No description provided for @prepName.
  ///
  /// In sr, this message translates to:
  /// **'Naziv'**
  String get prepName;

  /// No description provided for @prepNameHint.
  ///
  /// In sr, this message translates to:
  /// **'Npr. Kopriva ili naziv sa etikete'**
  String get prepNameHint;

  /// No description provided for @prepCategory.
  ///
  /// In sr, this message translates to:
  /// **'Vrsta'**
  String get prepCategory;

  /// No description provided for @prepUnit.
  ///
  /// In sr, this message translates to:
  /// **'Jedinica'**
  String get prepUnit;

  /// No description provided for @unitKg.
  ///
  /// In sr, this message translates to:
  /// **'kg (prašak)'**
  String get unitKg;

  /// No description provided for @unitL.
  ///
  /// In sr, this message translates to:
  /// **'L (tečnost)'**
  String get unitL;

  /// No description provided for @prepActive.
  ///
  /// In sr, this message translates to:
  /// **'Aktivna materija ili sastav'**
  String get prepActive;

  /// No description provided for @prepCopper.
  ///
  /// In sr, this message translates to:
  /// **'Bakar (Cu) u preparatu'**
  String get prepCopper;

  /// No description provided for @prepCopperHelp.
  ///
  /// In sr, this message translates to:
  /// **'Metalni bakar sa etikete. Npr. 50 % za bakar-hidroksid 50 WP; za tečne 250 g/L je 25 %. Od ovoga se računa bakar po hektaru.'**
  String get prepCopperHelp;

  /// No description provided for @prepN.
  ///
  /// In sr, this message translates to:
  /// **'Azot (N) u preparatu'**
  String get prepN;

  /// No description provided for @prepDose.
  ///
  /// In sr, this message translates to:
  /// **'Uobičajena doza po hektaru'**
  String get prepDose;

  /// No description provided for @prepConc.
  ///
  /// In sr, this message translates to:
  /// **'Uobičajena koncentracija'**
  String get prepConc;

  /// No description provided for @prepConcHelp.
  ///
  /// In sr, this message translates to:
  /// **'Npr. 1 kg na 200 L vode je 0,5 %. Ako je upisana, aplikacija iz vode predloži koliko da stavite; inače iz doze po hektaru.'**
  String get prepConcHelp;

  /// No description provided for @prepPhi.
  ///
  /// In sr, this message translates to:
  /// **'Karenca'**
  String get prepPhi;

  /// No description provided for @daysUnit.
  ///
  /// In sr, this message translates to:
  /// **'dana'**
  String get daysUnit;

  /// No description provided for @prepTargets.
  ///
  /// In sr, this message translates to:
  /// **'Računa se kao zaštita od'**
  String get prepTargets;

  /// No description provided for @prepTargetsHelp.
  ///
  /// In sr, this message translates to:
  /// **'Ako ništa nije označeno (prihrana, domaći preparati), prskanje ovim preparatom ne menja savet o zaštiti.'**
  String get prepTargetsHelp;

  /// No description provided for @prepRecipe.
  ///
  /// In sr, this message translates to:
  /// **'Recept ili napomena'**
  String get prepRecipe;

  /// No description provided for @prepRecipeHint.
  ///
  /// In sr, this message translates to:
  /// **'Kako se pravi, koliko stoji, kako se razblažuje…'**
  String get prepRecipeHint;

  /// No description provided for @prepDelete.
  ///
  /// In sr, this message translates to:
  /// **'Obriši preparat'**
  String get prepDelete;

  /// No description provided for @prepDeleteQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Obrisati „{name}“?'**
  String prepDeleteQuestion(String name);

  /// No description provided for @prepDeleteHint.
  ///
  /// In sr, this message translates to:
  /// **'Ranija prskanja ostaju u dnevniku.'**
  String get prepDeleteHint;

  /// No description provided for @prepSaved.
  ///
  /// In sr, this message translates to:
  /// **'Preparat je sačuvan.'**
  String get prepSaved;

  /// No description provided for @prepDeleted.
  ///
  /// In sr, this message translates to:
  /// **'Preparat je obrisan.'**
  String get prepDeleted;

  /// No description provided for @organicOnly.
  ///
  /// In sr, this message translates to:
  /// **'Upisujte samo preparate dozvoljene u organskoj proizvodnji.'**
  String get organicOnly;

  /// No description provided for @waterTotal.
  ///
  /// In sr, this message translates to:
  /// **'Ukupno vode'**
  String get waterTotal;

  /// No description provided for @vineyardsCount.
  ///
  /// In sr, this message translates to:
  /// **'{n, plural, one{{n} vinograd} few{{n} vinograda} other{{n} vinograda}}'**
  String vineyardsCount(int n);

  /// No description provided for @mapHint.
  ///
  /// In sr, this message translates to:
  /// **'Nacrtaj granicu vinograda da bi se video na mapi.'**
  String get mapHint;

  /// No description provided for @stationOnMap.
  ///
  /// In sr, this message translates to:
  /// **'stanica'**
  String get stationOnMap;

  /// No description provided for @varietiesNotEntered.
  ///
  /// In sr, this message translates to:
  /// **'Sorte nisu upisane'**
  String get varietiesNotEntered;

  /// No description provided for @varietyShare.
  ///
  /// In sr, this message translates to:
  /// **'{name} {percent}%'**
  String varietyShare(String name, String percent);

  /// No description provided for @rowsDirection.
  ///
  /// In sr, this message translates to:
  /// **'Redovi {dir} · razmak {rows} × {vines} m'**
  String rowsDirection(String dir, String rows, String vines);

  /// No description provided for @colorVarieties.
  ///
  /// In sr, this message translates to:
  /// **'Sorte'**
  String get colorVarieties;

  /// No description provided for @colorElevation.
  ///
  /// In sr, this message translates to:
  /// **'Nadmorska visina'**
  String get colorElevation;

  /// No description provided for @noVarietyLegend.
  ///
  /// In sr, this message translates to:
  /// **'Sorta nije upisana'**
  String get noVarietyLegend;

  /// No description provided for @missingLegend.
  ///
  /// In sr, this message translates to:
  /// **'Prazno mesto (izvađen čokot) · {n}'**
  String missingLegend(int n);

  /// No description provided for @elevationLegend.
  ///
  /// In sr, this message translates to:
  /// **'{low} m → {high} m nadmorske visine'**
  String elevationLegend(String low, String high);

  /// No description provided for @noElevationYet.
  ///
  /// In sr, this message translates to:
  /// **'Visina se upisuje sama kad se redovi nacrtaju na mapi.'**
  String get noElevationYet;

  /// No description provided for @tapRowHint.
  ///
  /// In sr, this message translates to:
  /// **'Dodirni red da ga urediš. Za više redova uključi „Označi više“.'**
  String get tapRowHint;

  /// No description provided for @selectFirstHint.
  ///
  /// In sr, this message translates to:
  /// **'Dodirni prvi red koji označavaš.'**
  String get selectFirstHint;

  /// No description provided for @selectLastHint.
  ///
  /// In sr, this message translates to:
  /// **'Sad dodirni poslednji red.'**
  String get selectLastHint;

  /// No description provided for @selectMany.
  ///
  /// In sr, this message translates to:
  /// **'Označi više'**
  String get selectMany;

  /// No description provided for @addPassage.
  ///
  /// In sr, this message translates to:
  /// **'Prolaz'**
  String get addPassage;

  /// No description provided for @removePassage.
  ///
  /// In sr, this message translates to:
  /// **'Ukloni prolaz'**
  String get removePassage;

  /// No description provided for @addRow.
  ///
  /// In sr, this message translates to:
  /// **'Dodaj red'**
  String get addRow;

  /// No description provided for @drawBoundary.
  ///
  /// In sr, this message translates to:
  /// **'Nacrtaj granicu'**
  String get drawBoundary;

  /// No description provided for @redrawBoundary.
  ///
  /// In sr, this message translates to:
  /// **'Nacrtaj granicu ponovo'**
  String get redrawBoundary;

  /// No description provided for @factPlanted.
  ///
  /// In sr, this message translates to:
  /// **'Zasađeno'**
  String get factPlanted;

  /// No description provided for @factRowsVines.
  ///
  /// In sr, this message translates to:
  /// **'Redova / čokota'**
  String get factRowsVines;

  /// No description provided for @factMissing.
  ///
  /// In sr, this message translates to:
  /// **'Prazna mesta za dosađivanje'**
  String get factMissing;

  /// No description provided for @factRowLengths.
  ///
  /// In sr, this message translates to:
  /// **'Dužina redova'**
  String get factRowLengths;

  /// No description provided for @rowLengthsValue.
  ///
  /// In sr, this message translates to:
  /// **'{min}–{max} m, ukupno {total} m'**
  String rowLengthsValue(String min, String max, String total);

  /// No description provided for @factElevation.
  ///
  /// In sr, this message translates to:
  /// **'Nadmorska visina'**
  String get factElevation;

  /// No description provided for @factHeadlands.
  ///
  /// In sr, this message translates to:
  /// **'Uvratine'**
  String get factHeadlands;

  /// No description provided for @headlandsValue.
  ///
  /// In sr, this message translates to:
  /// **'početak {start} m, kraj {end} m'**
  String headlandsValue(String start, String end);

  /// No description provided for @factPassage.
  ///
  /// In sr, this message translates to:
  /// **'Prolaz preko redova'**
  String get factPassage;

  /// No description provided for @passageValue.
  ///
  /// In sr, this message translates to:
  /// **'{at} m od početka, širok {width} m'**
  String passageValue(String at, String width);

  /// No description provided for @vineyardSettings.
  ///
  /// In sr, this message translates to:
  /// **'Podešavanja vinograda'**
  String get vineyardSettings;

  /// No description provided for @rowOf.
  ///
  /// In sr, this message translates to:
  /// **'Red {n} od {total}'**
  String rowOf(int n, int total);

  /// No description provided for @rowFromMap.
  ///
  /// In sr, this message translates to:
  /// **'Pravac {dir} · sa mape {len} m'**
  String rowFromMap(String dir, String len);

  /// No description provided for @rowParts.
  ///
  /// In sr, this message translates to:
  /// **'u {n} dela'**
  String rowParts(int n);

  /// No description provided for @lengthMeters.
  ///
  /// In sr, this message translates to:
  /// **'Dužina (m)'**
  String get lengthMeters;

  /// No description provided for @emptyPlaces.
  ///
  /// In sr, this message translates to:
  /// **'Prazna mesta'**
  String get emptyPlaces;

  /// No description provided for @vinesOfPlaces.
  ///
  /// In sr, this message translates to:
  /// **'{vines} čokota od {places} mesta'**
  String vinesOfPlaces(String vines, String places);

  /// No description provided for @toReplant.
  ///
  /// In sr, this message translates to:
  /// **'{n} za dosađivanje'**
  String toReplant(int n);

  /// No description provided for @placesNote.
  ///
  /// In sr, this message translates to:
  /// **'Mesta se računaju iz dužine reda i razmaka čokota ({spacing} m). Kad čokot izvadiš, dužina ostaje ista, samo dodaš prazno mesto.'**
  String placesNote(String spacing);

  /// No description provided for @rowElevation.
  ///
  /// In sr, this message translates to:
  /// **'{start} → {end} m, nagib {slope}%'**
  String rowElevation(String start, String end, String slope);

  /// No description provided for @elevationAuto.
  ///
  /// In sr, this message translates to:
  /// **'Visina se uzima sama iz karte terena.'**
  String get elevationAuto;

  /// No description provided for @sameAsPrevious.
  ///
  /// In sr, this message translates to:
  /// **'Kao prethodni'**
  String get sameAsPrevious;

  /// No description provided for @previousRow.
  ///
  /// In sr, this message translates to:
  /// **'Prethodni red'**
  String get previousRow;

  /// No description provided for @nextRow.
  ///
  /// In sr, this message translates to:
  /// **'Sledeći red'**
  String get nextRow;

  /// No description provided for @varietyForSelected.
  ///
  /// In sr, this message translates to:
  /// **'Sorta za sve označene'**
  String get varietyForSelected;

  /// No description provided for @newVariety.
  ///
  /// In sr, this message translates to:
  /// **'Nova sorta'**
  String get newVariety;

  /// No description provided for @newVineyard.
  ///
  /// In sr, this message translates to:
  /// **'Novi vinograd'**
  String get newVineyard;

  /// No description provided for @newBoundary.
  ///
  /// In sr, this message translates to:
  /// **'Nova granica'**
  String get newBoundary;

  /// No description provided for @boundaryStep.
  ///
  /// In sr, this message translates to:
  /// **'1. Granica zasada'**
  String get boundaryStep;

  /// No description provided for @modeWalk.
  ///
  /// In sr, this message translates to:
  /// **'Obiđi peške'**
  String get modeWalk;

  /// No description provided for @modeSatellite.
  ///
  /// In sr, this message translates to:
  /// **'Satelit'**
  String get modeSatellite;

  /// No description provided for @modeManual.
  ///
  /// In sr, this message translates to:
  /// **'Bez mape'**
  String get modeManual;

  /// No description provided for @walkTipFirst.
  ///
  /// In sr, this message translates to:
  /// **'Stani kod prvog čokota prvog reda i dodirni „Ovde sam“.'**
  String get walkTipFirst;

  /// No description provided for @walkTipSecond.
  ///
  /// In sr, this message translates to:
  /// **'Sad idi na kraj prvog reda, do poslednjeg čokota.'**
  String get walkTipSecond;

  /// No description provided for @walkTipMore.
  ///
  /// In sr, this message translates to:
  /// **'Idi duž krajeva redova do poslednjeg reda, pa nazad duž početaka. Dodaj tačku gde god se linija lomi.'**
  String get walkTipMore;

  /// No description provided for @pointsCount.
  ///
  /// In sr, this message translates to:
  /// **'{n, plural, one{{n} tačka} few{{n} tačke} other{{n} tačaka}}'**
  String pointsCount(int n);

  /// No description provided for @boundaryArea.
  ///
  /// In sr, this message translates to:
  /// **'površina {ha} ha'**
  String boundaryArea(String ha);

  /// No description provided for @walkWait.
  ///
  /// In sr, this message translates to:
  /// **'Na svakoj tački postoj 5 do 10 sekundi.'**
  String get walkWait;

  /// No description provided for @hereIAm.
  ///
  /// In sr, this message translates to:
  /// **'Ovde sam'**
  String get hereIAm;

  /// No description provided for @measuring.
  ///
  /// In sr, this message translates to:
  /// **'Merim…'**
  String get measuring;

  /// No description provided for @gpsAccuracy.
  ///
  /// In sr, this message translates to:
  /// **'GPS ±{m} m'**
  String gpsAccuracy(String m);

  /// No description provided for @gpsDenied.
  ///
  /// In sr, this message translates to:
  /// **'Aplikacija nema dozvolu za položaj. Dozvoli je u podešavanjima telefona ili pregledača.'**
  String get gpsDenied;

  /// No description provided for @gpsUnavailable.
  ///
  /// In sr, this message translates to:
  /// **'Položaj nije dostupan. Proveri da li je uključen GPS.'**
  String get gpsUnavailable;

  /// No description provided for @undoPoint.
  ///
  /// In sr, this message translates to:
  /// **'Vrati tačku'**
  String get undoPoint;

  /// No description provided for @startOver.
  ///
  /// In sr, this message translates to:
  /// **'Počni iznova'**
  String get startOver;

  /// No description provided for @satelliteTip.
  ///
  /// In sr, this message translates to:
  /// **'Dodiruj uglove zasada na satelitskom snimku, redom.'**
  String get satelliteTip;

  /// No description provided for @manualTip.
  ///
  /// In sr, this message translates to:
  /// **'Bez granice: upiši broj redova i dužinu prvog i poslednjeg, ostale redove aplikacija izjednači između njih. Na mapu ga možeš smestiti kasnije.'**
  String get manualTip;

  /// No description provided for @rowCountField.
  ///
  /// In sr, this message translates to:
  /// **'Broj redova'**
  String get rowCountField;

  /// No description provided for @firstRowLength.
  ///
  /// In sr, this message translates to:
  /// **'Prvi red'**
  String get firstRowLength;

  /// No description provided for @lastRowLength.
  ///
  /// In sr, this message translates to:
  /// **'Poslednji red'**
  String get lastRowLength;

  /// No description provided for @cadastralLater.
  ///
  /// In sr, this message translates to:
  /// **'Katastarsku parcelu (KO, broj, površina) upisuješ posle u podešavanjima vinograda, samo radi evidencije.'**
  String get cadastralLater;

  /// No description provided for @rowsStep.
  ///
  /// In sr, this message translates to:
  /// **'2. Redovi'**
  String get rowsStep;

  /// No description provided for @directionFromFirstRow.
  ///
  /// In sr, this message translates to:
  /// **'Pravac redova je uzet iz prvog reda: {dir} ({deg}°). Uvratine ne trebaju, jer si stajao kod čokota.'**
  String directionFromFirstRow(String dir, String deg);

  /// No description provided for @directionLater.
  ///
  /// In sr, this message translates to:
  /// **'Pravac redova biće uzet iz prvog reda.'**
  String get directionLater;

  /// No description provided for @exactDirection.
  ///
  /// In sr, this message translates to:
  /// **'Tačan pravac: {deg}°'**
  String exactDirection(String deg);

  /// No description provided for @headlandStart.
  ///
  /// In sr, this message translates to:
  /// **'Uvratina na početku'**
  String get headlandStart;

  /// No description provided for @headlandEnd.
  ///
  /// In sr, this message translates to:
  /// **'Uvratina na kraju'**
  String get headlandEnd;

  /// No description provided for @hasPassage.
  ///
  /// In sr, this message translates to:
  /// **'Ima prolaz preko redova'**
  String get hasPassage;

  /// No description provided for @passageAt.
  ///
  /// In sr, this message translates to:
  /// **'Prolaz od početka reda'**
  String get passageAt;

  /// No description provided for @passageWidth.
  ///
  /// In sr, this message translates to:
  /// **'Širina prolaza'**
  String get passageWidth;

  /// No description provided for @planResult.
  ///
  /// In sr, this message translates to:
  /// **'Staje {rows}, od {min} do {max} m, ukupno {total} m i oko {vines}.'**
  String planResult(String rows, String min, String max, String total, String vines);

  /// No description provided for @elevationFromTerrain.
  ///
  /// In sr, this message translates to:
  /// **'Nadmorska visina se upisuje sama iz karte terena.'**
  String get elevationFromTerrain;

  /// No description provided for @needThreePoints.
  ///
  /// In sr, this message translates to:
  /// **'Treba bar 3 tačke.'**
  String get needThreePoints;

  /// No description provided for @makeVineyard.
  ///
  /// In sr, this message translates to:
  /// **'Napravi vinograd'**
  String get makeVineyard;

  /// No description provided for @saveBoundary.
  ///
  /// In sr, this message translates to:
  /// **'Sačuvaj novu granicu'**
  String get saveBoundary;

  /// No description provided for @varietiesLater.
  ///
  /// In sr, this message translates to:
  /// **'Sorte se posle dodele na šemi, za više redova odjednom.'**
  String get varietiesLater;

  /// No description provided for @redrawNote.
  ///
  /// In sr, this message translates to:
  /// **'Redovi se prave ponovo; sorte i prazna mesta ostaju po rednom broju reda.'**
  String get redrawNote;

  /// No description provided for @rowsDeleted.
  ///
  /// In sr, this message translates to:
  /// **'Redovi su obrisani'**
  String get rowsDeleted;

  /// No description provided for @whereDone.
  ///
  /// In sr, this message translates to:
  /// **'Gde je rađeno?'**
  String get whereDone;

  /// No description provided for @placesNone.
  ///
  /// In sr, this message translates to:
  /// **'Izaberite bar jednu sortu.'**
  String get placesNone;

  /// No description provided for @wholeHolding.
  ///
  /// In sr, this message translates to:
  /// **'Ceo posed'**
  String get wholeHolding;

  /// No description provided for @allVineyards.
  ///
  /// In sr, this message translates to:
  /// **'Svi vinogradi'**
  String get allVineyards;

  /// No description provided for @allVarieties.
  ///
  /// In sr, this message translates to:
  /// **'Sve sorte'**
  String get allVarieties;

  /// No description provided for @worksInVineyard.
  ///
  /// In sr, this message translates to:
  /// **'Radovi u ovom vinogradu'**
  String get worksInVineyard;

  /// No description provided for @noWorksInVineyard.
  ///
  /// In sr, this message translates to:
  /// **'U ovom vinogradu još nema upisanih radova.'**
  String get noWorksInVineyard;

  /// No description provided for @editEntry.
  ///
  /// In sr, this message translates to:
  /// **'Izmeni'**
  String get editEntry;

  /// No description provided for @deleteEntryQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Obrisati upis?'**
  String get deleteEntryQuestion;

  /// No description provided for @deleteOnlyHere.
  ///
  /// In sr, this message translates to:
  /// **'Samo iz vinograda „{name}“'**
  String deleteOnlyHere(String name);

  /// No description provided for @deleteOnlyHereHint.
  ///
  /// In sr, this message translates to:
  /// **'U ostalim vinogradima upis ostaje.'**
  String get deleteOnlyHereHint;

  /// No description provided for @deleteEverywhere.
  ///
  /// In sr, this message translates to:
  /// **'Svuda'**
  String get deleteEverywhere;

  /// No description provided for @deleteEverywhereHint.
  ///
  /// In sr, this message translates to:
  /// **'Upis se briše iz dnevnika.'**
  String get deleteEverywhereHint;

  /// No description provided for @entryDeleted.
  ///
  /// In sr, this message translates to:
  /// **'Upis je obrisan'**
  String get entryDeleted;

  /// No description provided for @phasesByVariety.
  ///
  /// In sr, this message translates to:
  /// **'Fenofaze po sortama, {year}'**
  String phasesByVariety(String year);

  /// No description provided for @phaseNotMarkedShort.
  ///
  /// In sr, this message translates to:
  /// **'+ datum'**
  String get phaseNotMarkedShort;

  /// No description provided for @fixInVineyard.
  ///
  /// In sr, this message translates to:
  /// **'Ispravi u podacima vinograda'**
  String get fixInVineyard;

  /// No description provided for @adviceByVariety.
  ///
  /// In sr, this message translates to:
  /// **'Po sortama'**
  String get adviceByVariety;

  /// No description provided for @protectedUntilShort.
  ///
  /// In sr, this message translates to:
  /// **'zaštićeno do {date}'**
  String protectedUntilShort(String date);

  /// No description provided for @varietyPhase.
  ///
  /// In sr, this message translates to:
  /// **'{variety}: {phase}'**
  String varietyPhase(String variety, String phase);

  /// No description provided for @phaseEntry.
  ///
  /// In sr, this message translates to:
  /// **'Fenofaza'**
  String get phaseEntry;

  /// No description provided for @whichPhaseStarted.
  ///
  /// In sr, this message translates to:
  /// **'Koja faza je počela?'**
  String get whichPhaseStarted;

  /// No description provided for @phaseWhere.
  ///
  /// In sr, this message translates to:
  /// **'U kom vinogradu i sorti?'**
  String get phaseWhere;

  /// No description provided for @phaseReplaces.
  ///
  /// In sr, this message translates to:
  /// **'Menja se ranije upisan datum: {list}'**
  String phaseReplaces(String list);

  /// No description provided for @removePassageQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Ukloniti prolaz?'**
  String get removePassageQuestion;

  /// No description provided for @deleteRowsQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Obrisati izabrane redove ({rows})?'**
  String deleteRowsQuestion(String rows);

  /// No description provided for @startOverQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Obrisati sve postavljene tačke i početi iznova?'**
  String get startOverQuestion;

  /// No description provided for @removeItemQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Ukloniti „{name}“ iz rezervoara?'**
  String removeItemQuestion(String name);

  /// No description provided for @removeVarietyQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Ukloniti sortu „{name}“?'**
  String removeVarietyQuestion(String name);

  /// No description provided for @removeCadastralQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Ukloniti ovu katastarsku parcelu?'**
  String get removeCadastralQuestion;

  /// No description provided for @phaseRemoveQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Obrisati datum: {title}?'**
  String phaseRemoveQuestion(String title);

  /// No description provided for @plantsInRow.
  ///
  /// In sr, this message translates to:
  /// **'Sadnice u redu (mesta)'**
  String get plantsInRow;

  /// No description provided for @plantsFromLength.
  ///
  /// In sr, this message translates to:
  /// **'Računaj iz dužine reda (razmak {spacing} m)'**
  String plantsFromLength(String spacing);

  /// No description provided for @plantsManualNote.
  ///
  /// In sr, this message translates to:
  /// **'Broj sadnica je upisan ručno. Prazna mesta se oduzimaju od tog broja.'**
  String get plantsManualNote;

  /// No description provided for @plantedYear.
  ///
  /// In sr, this message translates to:
  /// **'Godina sadnje'**
  String get plantedYear;

  /// No description provided for @plantedYearHint.
  ///
  /// In sr, this message translates to:
  /// **'na primer 2015'**
  String get plantedYearHint;

  /// No description provided for @badPlantedYear.
  ///
  /// In sr, this message translates to:
  /// **'Upišite godinu, na primer 2015'**
  String get badPlantedYear;

  /// No description provided for @catFertilizer.
  ///
  /// In sr, this message translates to:
  /// **'Đubriva (u zemlju)'**
  String get catFertilizer;

  /// No description provided for @newFertilizer.
  ///
  /// In sr, this message translates to:
  /// **'Novo đubrivo'**
  String get newFertilizer;

  /// No description provided for @editFertilizer.
  ///
  /// In sr, this message translates to:
  /// **'Đubrivo'**
  String get editFertilizer;

  /// No description provided for @fertNameHint.
  ///
  /// In sr, this message translates to:
  /// **'Npr. Kompostirani stajnjak'**
  String get fertNameHint;

  /// No description provided for @fertNoneYet.
  ///
  /// In sr, this message translates to:
  /// **'Još nema upisanih đubriva. Dodajte đubrivo koje koristite.'**
  String get fertNoneYet;

  /// No description provided for @fertEditComposition.
  ///
  /// In sr, this message translates to:
  /// **'Sastav i podaci'**
  String get fertEditComposition;

  /// No description provided for @fertHowMuch.
  ///
  /// In sr, this message translates to:
  /// **'Koliko ste stavili ukupno?'**
  String get fertHowMuch;

  /// No description provided for @fertAmount.
  ///
  /// In sr, this message translates to:
  /// **'Količina'**
  String get fertAmount;

  /// No description provided for @unitTonnes.
  ///
  /// In sr, this message translates to:
  /// **'t'**
  String get unitTonnes;

  /// No description provided for @fertPerHa.
  ///
  /// In sr, this message translates to:
  /// **'To je {dose} po hektaru, na {area} ha.'**
  String fertPerHa(String dose, String area);

  /// No description provided for @fertNoArea.
  ///
  /// In sr, this message translates to:
  /// **'Površina nije poznata, pa se ne računa količina po hektaru.'**
  String get fertNoArea;

  /// No description provided for @fertAddedPerHa.
  ///
  /// In sr, this message translates to:
  /// **'Uneto po hektaru'**
  String get fertAddedPerHa;

  /// No description provided for @fertNoComposition.
  ///
  /// In sr, this message translates to:
  /// **'Sastav nije upisan. Dodirnite „Sastav i podaci“ da ga upišete.'**
  String get fertNoComposition;

  /// No description provided for @fertComposition.
  ///
  /// In sr, this message translates to:
  /// **'Sastav, % (sa deklaracije ili iz analize)'**
  String get fertComposition;

  /// No description provided for @fertCompositionHelp.
  ///
  /// In sr, this message translates to:
  /// **'Na deklaraciji se fosfor i kalijum pišu kao P₂O₅ i K₂O, a kalcijum i magnezijum kao CaO i MgO. Prazno znači da nije poznato.'**
  String get fertCompositionHelp;

  /// No description provided for @fertUsualDose.
  ///
  /// In sr, this message translates to:
  /// **'Uobičajena količina po hektaru'**
  String get fertUsualDose;

  /// No description provided for @nutN.
  ///
  /// In sr, this message translates to:
  /// **'Azot (N)'**
  String get nutN;

  /// No description provided for @nutP.
  ///
  /// In sr, this message translates to:
  /// **'Fosfor (P₂O₅)'**
  String get nutP;

  /// No description provided for @nutK.
  ///
  /// In sr, this message translates to:
  /// **'Kalijum (K₂O)'**
  String get nutK;

  /// No description provided for @nutCa.
  ///
  /// In sr, this message translates to:
  /// **'Kalcijum (CaO)'**
  String get nutCa;

  /// No description provided for @nutMg.
  ///
  /// In sr, this message translates to:
  /// **'Magnezijum (MgO)'**
  String get nutMg;

  /// No description provided for @nutS.
  ///
  /// In sr, this message translates to:
  /// **'Sumpor (S)'**
  String get nutS;

  /// No description provided for @nutOM.
  ///
  /// In sr, this message translates to:
  /// **'Organska materija'**
  String get nutOM;

  /// No description provided for @fertSaved.
  ///
  /// In sr, this message translates to:
  /// **'Đubrivo je sačuvano.'**
  String get fertSaved;

  /// No description provided for @fertDelete.
  ///
  /// In sr, this message translates to:
  /// **'Obriši đubrivo'**
  String get fertDelete;

  /// No description provided for @fertDeleteHint.
  ///
  /// In sr, this message translates to:
  /// **'Ranija đubrenja ostaju u dnevniku.'**
  String get fertDeleteHint;

  /// No description provided for @outlookTitle.
  ///
  /// In sr, this message translates to:
  /// **'Naredni dani (procena iz prognoze)'**
  String get outlookTitle;

  /// No description provided for @outlookWarning.
  ///
  /// In sr, this message translates to:
  /// **'Upozorenje iz prognoze'**
  String get outlookWarning;

  /// No description provided for @outlookActBy.
  ///
  /// In sr, this message translates to:
  /// **'Uradite najkasnije: {day}'**
  String outlookActBy(String day);

  /// No description provided for @outlookCalm.
  ///
  /// In sr, this message translates to:
  /// **'Prognoza ne pokazuje nove uslove za bolesti.'**
  String get outlookCalm;

  /// No description provided for @outlookSame.
  ///
  /// In sr, this message translates to:
  /// **'Rizik je povišen, ali prognoza ne donosi ništa novo. Važi današnji savet.'**
  String get outlookSame;

  /// No description provided for @outlookUnavailable.
  ///
  /// In sr, this message translates to:
  /// **'Vremenska prognoza trenutno nije dostupna, pa rizik za naredne dane nije izračunat.'**
  String get outlookUnavailable;

  /// No description provided for @outlookPlace.
  ///
  /// In sr, this message translates to:
  /// **'Iz prognoze: {disease}, {day}'**
  String outlookPlace(String disease, String day);

  /// No description provided for @outlookPlaceProtected.
  ///
  /// In sr, this message translates to:
  /// **'Iz prognoze: {disease}, {day} (zaštita važi)'**
  String outlookPlaceProtected(String disease, String day);

  /// No description provided for @sprayWindowTitle.
  ///
  /// In sr, this message translates to:
  /// **'Najbolji termin za prskanje'**
  String get sprayWindowTitle;

  /// No description provided for @sprayWindowToday.
  ///
  /// In sr, this message translates to:
  /// **'Danas'**
  String get sprayWindowToday;

  /// No description provided for @sprayWindowTomorrow.
  ///
  /// In sr, this message translates to:
  /// **'Sutra'**
  String get sprayWindowTomorrow;

  /// No description provided for @sprayWindowTime.
  ///
  /// In sr, this message translates to:
  /// **'{day} od {from} do {to} h'**
  String sprayWindowTime(String day, int from, int to);

  /// No description provided for @symptomsTitle.
  ///
  /// In sr, this message translates to:
  /// **'Ima li bolesti?'**
  String get symptomsTitle;

  /// No description provided for @symptomsHint.
  ///
  /// In sr, this message translates to:
  /// **'Označite samo ono što ste gledali. I „Nema“ je važno: po tome se vidi da li je upozorenje bilo potrebno.'**
  String get symptomsHint;

  /// No description provided for @signDowny.
  ///
  /// In sr, this message translates to:
  /// **'žute uljane pege na listu, bela prevlaka na naličju'**
  String get signDowny;

  /// No description provided for @signPowdery.
  ///
  /// In sr, this message translates to:
  /// **'siva pepeljasta prevlaka na listu ili bobicama'**
  String get signPowdery;

  /// No description provided for @signGrey.
  ///
  /// In sr, this message translates to:
  /// **'trule bobice sa sivom plesni'**
  String get signGrey;

  /// No description provided for @amountNone.
  ///
  /// In sr, this message translates to:
  /// **'Nema'**
  String get amountNone;

  /// No description provided for @amountFew.
  ///
  /// In sr, this message translates to:
  /// **'Malo'**
  String get amountFew;

  /// No description provided for @amountMany.
  ///
  /// In sr, this message translates to:
  /// **'Mnogo'**
  String get amountMany;

  /// No description provided for @whereSeen.
  ///
  /// In sr, this message translates to:
  /// **'Gde ste gledali? Ostavite samo te sorte.'**
  String get whereSeen;

  /// No description provided for @accuracyTitle.
  ///
  /// In sr, this message translates to:
  /// **'Tačnost predviđanja'**
  String get accuracyTitle;

  /// No description provided for @accuracyIntro.
  ///
  /// In sr, this message translates to:
  /// **'Ono što ste videli u vinogradu poredi se sa rizikom koji je aplikacija pokazala 3 do 21 dan ranije, jer se bolest vidi tek posle inkubacije.'**
  String get accuracyIntro;

  /// No description provided for @accuracyEmpty.
  ///
  /// In sr, this message translates to:
  /// **'Još nema upisanih pregleda. U „Upiši“ izaberite „Zapažanje“ i označite šta ste videli.'**
  String get accuracyEmpty;

  /// No description provided for @accuracyManual.
  ///
  /// In sr, this message translates to:
  /// **'Pragovi se ne menjaju sami. Ovo služi da se posle dovoljno pregleda zajedno odluči o izmeni.'**
  String get accuracyManual;

  /// No description provided for @accuracySeason.
  ///
  /// In sr, this message translates to:
  /// **'Sezona {year}.'**
  String accuracySeason(String year);

  /// No description provided for @accuracyScore.
  ///
  /// In sr, this message translates to:
  /// **'Pogođeno {hits} · Propušteno {missed} · Lažna uzbuna {alarms}'**
  String accuracyScore(String hits, String missed, String alarms);

  /// No description provided for @hintFew.
  ///
  /// In sr, this message translates to:
  /// **'Premalo pregleda za zaključak.'**
  String get hintFew;

  /// No description provided for @hintOk.
  ///
  /// In sr, this message translates to:
  /// **'Predviđanje se dobro slaže sa viđenim.'**
  String get hintOk;

  /// No description provided for @hintStrict.
  ///
  /// In sr, this message translates to:
  /// **'Aplikacija propušta ovu bolest. Vredi razmotriti niži prag.'**
  String get hintStrict;

  /// No description provided for @hintLoose.
  ///
  /// In sr, this message translates to:
  /// **'Aplikacija upozorava češće nego što treba. Vredi razmotriti viši prag.'**
  String get hintLoose;

  /// No description provided for @verdictHit.
  ///
  /// In sr, this message translates to:
  /// **'Pogođeno: najviši rizik je bio {level}, od {date}.'**
  String verdictHit(String level, String date);

  /// No description provided for @verdictMissed.
  ///
  /// In sr, this message translates to:
  /// **'Propušteno: pre toga je rizik bio nizak.'**
  String get verdictMissed;

  /// No description provided for @verdictFalseAlarm.
  ///
  /// In sr, this message translates to:
  /// **'Lažna uzbuna: najviši rizik je bio {level}, od {date}, a bolesti nema.'**
  String verdictFalseAlarm(String level, String date);

  /// No description provided for @verdictQuiet.
  ///
  /// In sr, this message translates to:
  /// **'Tačno: rizik je bio nizak i bolesti nema.'**
  String get verdictQuiet;

  /// No description provided for @verdictProtected.
  ///
  /// In sr, this message translates to:
  /// **'Ne računa se: rizika je bilo, ali je prskanje tada štitilo.'**
  String get verdictProtected;

  /// No description provided for @verdictTooEarly.
  ///
  /// In sr, this message translates to:
  /// **'Rano je za ocenu: pogledajte ponovo od {date}.'**
  String verdictTooEarly(String date);

  /// No description provided for @verdictOngoing.
  ///
  /// In sr, this message translates to:
  /// **'Ne računa se: ista pojava kao pri prošlom pregledu.'**
  String get verdictOngoing;

  /// No description provided for @verdictNoData.
  ///
  /// In sr, this message translates to:
  /// **'Nema ocene: stanica tada nije imala dovoljno merenja.'**
  String get verdictNoData;

  /// No description provided for @pushTitle.
  ///
  /// In sr, this message translates to:
  /// **'Upozorenja na telefon'**
  String get pushTitle;

  /// No description provided for @pushOfferBody.
  ///
  /// In sr, this message translates to:
  /// **'Kad se očekuje mraz ili zaraza, na ovaj uređaj stiže obaveštenje, i kad je aplikacija zatvorena.'**
  String get pushOfferBody;

  /// No description provided for @pushEnable.
  ///
  /// In sr, this message translates to:
  /// **'Uključi obaveštenja'**
  String get pushEnable;

  /// No description provided for @pushHide.
  ///
  /// In sr, this message translates to:
  /// **'Ne na ovom uređaju'**
  String get pushHide;

  /// No description provided for @pushInstall.
  ///
  /// In sr, this message translates to:
  /// **'Na iPhone-u obaveštenja rade samo iz aplikacije na početnom ekranu. U Safari-ju dodirnite Share (kvadrat sa strelicom), pa „Add to Home Screen“, i otvorite Vinograd sa nove ikonice.'**
  String get pushInstall;

  /// No description provided for @pushDenied.
  ///
  /// In sr, this message translates to:
  /// **'Obaveštenja su zabranjena za ovu aplikaciju. Dozvolite ih u podešavanjima telefona ili pregledača, pa ponovo otvorite aplikaciju.'**
  String get pushDenied;

  /// No description provided for @pushOn.
  ///
  /// In sr, this message translates to:
  /// **'Obaveštenja na ovom uređaju su uključena'**
  String get pushOn;

  /// No description provided for @pushOff.
  ///
  /// In sr, this message translates to:
  /// **'Obaveštenja na ovom uređaju su isključena'**
  String get pushOff;

  /// No description provided for @pushOnBody.
  ///
  /// In sr, this message translates to:
  /// **'Stižu kad se očekuje mraz ili zaraza, od 6 do 22 h. Isto upozorenje se ne ponavlja; novo stiže samo ako se rizik poveća, rok skrati ili opasnost sasvim približi.'**
  String get pushOnBody;

  /// No description provided for @pushHelp.
  ///
  /// In sr, this message translates to:
  /// **'Ako probno ne stigne: u podešavanjima telefona uključite obaveštenja za ceo pregledač (npr. Chrome). Ako ni to ne pomogne, u meniju pregledača izaberite „Dodaj na početni ekran“, otvorite Vinograd sa nove ikonice i uključite ih tamo.'**
  String get pushHelp;

  /// No description provided for @pushTest.
  ///
  /// In sr, this message translates to:
  /// **'Pošalji probno obaveštenje'**
  String get pushTest;

  /// No description provided for @pushDisable.
  ///
  /// In sr, this message translates to:
  /// **'Isključi na ovom uređaju'**
  String get pushDisable;

  /// No description provided for @pushFailed.
  ///
  /// In sr, this message translates to:
  /// **'Nije uspelo'**
  String get pushFailed;

  /// No description provided for @pushOk.
  ///
  /// In sr, this message translates to:
  /// **'U redu'**
  String get pushOk;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'sr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {

  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'sr': {
  switch (locale.scriptCode) {
    case 'Latn': return AppLocalizationsSrLatn();
   }
  break;
   }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'sr': return AppLocalizationsSr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
