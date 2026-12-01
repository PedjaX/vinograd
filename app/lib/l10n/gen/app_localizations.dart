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
  /// **'Parcela'**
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
  /// **'Zaštita'**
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
  /// **'Primer podaci, stanica još nije povezana.'**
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
