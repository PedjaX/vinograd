/// Podaci koje aplikacija prikazuje. Šifre su iste kao u backend-u
/// (backend/internal/journal), a nazivi dolaze iz prevoda (l10n/labels.dart).
library;

/// Vrste radova (journal.Kind na serveru).
class Kinds {
  static const pruning = 'rezidba';
  static const greenPruning = 'zelena_rezidba';
  static const tying = 'vezivanje';
  static const fertilizing = 'djubrenje';
  static const protection = 'zastita';
  static const soilWork = 'obrada_zemljista';
  static const mowing = 'kosenje';
  static const irrigation = 'navodnjavanje';
  static const harvest = 'berba';
  static const observation = 'zapazanje';
  static const other = 'ostalo';

  /// Velike pločice na ekranu „Upiši".
  static const main = [protection, pruning, greenPruning, fertilizing, harvest, observation];

  /// Ostali radovi, u listi.
  static const rest = [tying, soilWork, mowing, irrigation, other];
}

/// Šifre preparata iz saveta i iz starih upisa (pre biblioteke preparata).
class Products {
  static const copper = 'bakar';
  static const sulfur = 'sumpor';
  static const copperSulfur = 'bakar_sumpor';
  static const other = 'drugo';

  static const all = [copper, sulfur, copperSulfur, other];

  static bool hasCopper(String? p) => p == copper || p == copperSulfur;

  /// Protiv čega štiti stari upis sa šifrom.
  static List<String> targetsOf(String? p) => switch (p) {
        copper => const [Targets.downy],
        sulfur => const [Targets.powdery],
        copperSulfur => const [Targets.downy, Targets.powdery],
        _ => const [],
      };
}

/// Vrste preparata u biblioteci (šifre kao journal.Category na serveru).
/// Sve što ide u prskalicu upisuje se u jedno prskanje, bez obzira na vrstu.
class PrepCategories {
  /// Zaštita od bolesti: bakar, sumpor, bikarbonat, biološki.
  static const disease = 'bolesti';

  /// Zaštita od štetočina.
  static const pest = 'stetocine';

  /// Folijarna prihrana i biostimulatori: alge, aminokiseline.
  static const foliar = 'prihrana';

  /// Domaći biljni preparati: kopriva, rastavić.
  static const homemade = 'domaci';
  static const other = 'ostalo';

  /// Đubriva koja idu u zemlju (stajnjak, kompost, pelet): upisuju se kao đubrenje.
  static const fertilizer = 'djubrivo';

  static const all = [disease, pest, foliar, homemade, other, fertilizer];

  /// Ono što ide u prskalicu.
  static const sprayable = [disease, pest, foliar, homemade, other];
}

/// Sastav đubriva u %: hraniva kako se pišu na deklaraciji (fosfor i kalijum
/// kao P₂O₅ i K₂O, kalcijum i magnezijum kao CaO i MgO) i organska materija.
mixin Composition {
  double get nPct;
  double get pPct;
  double get kPct;
  double get caPct;
  double get mgPct;
  double get sPct;
  double get omPct;

  /// Hraniva sa oznakom, redom kao na deklaraciji (bez organske materije).
  List<(String, double)> get nutrients =>
      [('N', nPct), ('P₂O₅', pPct), ('K₂O', kPct), ('CaO', caPct), ('MgO', mgPct), ('S', sPct)];
}

/// Bolesti protiv kojih se preparat računa kao zaštita.
class Targets {
  static const downy = 'downy_mildew';
  static const powdery = 'powdery_mildew';
  static const grey = 'grey_mould';
  static const all = [downy, powdery, grey];
}

/// Preparat iz biblioteke. Brojevi su predlog za unos; prava doza je na etiketi.
class Preparation with Composition {
  const Preparation({
    this.id,
    this.code = '',
    required this.name,
    this.category = PrepCategories.other,
    this.unit = 'kg',
    this.activeSubstance = '',
    this.copperPct = 0,
    this.nPct = 0,
    this.doseHa = 0,
    this.concentrationPct = 0,
    this.phiDays = 0,
    this.targets = const [],
    this.recipe = '',
    this.pPct = 0,
    this.kPct = 0,
    this.caPct = 0,
    this.mgPct = 0,
    this.sPct = 0,
    this.omPct = 0,
  });

  /// null: još nije sačuvan.
  final int? id;

  /// Šifra iz saveta (bakar, sumpor, ...) za ugrađene preparate.
  final String code;
  final String name;
  final String category;

  /// kg ili L.
  final String unit;
  final String activeSubstance;

  /// Metalni bakar i azot, % preparata.
  final double copperPct;
  @override
  final double nPct;

  /// Ostatak sastava đubriva, % (vidi [Composition]).
  @override
  final double pPct, kPct, caPct, mgPct, sPct, omPct;

  /// Uobičajena doza po hektaru i koncentracija u rezervoaru (0: nije upisano).
  final double doseHa;
  final double concentrationPct;
  final int phiDays;
  final List<String> targets;

  /// Recept (domaći preparati) ili napomena.
  final String recipe;

  bool get liquid => unit == 'L';
  bool get isFertilizer => category == PrepCategories.fertilizer;

  /// Isti preparat sa brojem [id] (šifra se zadržava samo ako se traži).
  Preparation withId(int id, {bool keepCode = true}) => Preparation(
        id: id,
        code: keepCode ? code : '',
        name: name,
        category: category,
        unit: unit,
        activeSubstance: activeSubstance,
        copperPct: copperPct,
        nPct: nPct,
        doseHa: doseHa,
        concentrationPct: concentrationPct,
        phiDays: phiDays,
        targets: targets,
        recipe: recipe,
        pPct: pPct,
        kPct: kPct,
        caPct: caPct,
        mgPct: mgPct,
        sPct: sPct,
        omPct: omPct,
      );

  /// Koliko staviti: po koncentraciji iz vode, inače po dozi iz površine.
  double suggestAmount({required double waterL, required double areaHa}) {
    if (concentrationPct > 0 && waterL > 0) return waterL * concentrationPct / 100;
    if (doseHa > 0 && areaHa > 0) return doseHa * areaHa;
    return 0;
  }
}

/// Jedan preparat u prskanju: koliko je stavljeno u rezervoar i šta to znači po hektaru.
class SprayItem with Composition {
  const SprayItem({
    this.productId,
    this.code,
    required this.name,
    this.category = '',
    this.unit = 'kg',
    this.amount = 0,
    this.doseHa = 0,
    this.concentrationPct = 0,
    this.copperPct = 0,
    this.nPct = 0,
    this.phiDays = 0,
    this.targets = const [],
    this.activeSubstance = '',
    this.pPct = 0,
    this.kPct = 0,
    this.caPct = 0,
    this.mgPct = 0,
    this.sPct = 0,
    this.omPct = 0,
  });

  factory SprayItem.of(Preparation p, {required double amount, required double areaHa, required double waterL}) =>
      SprayItem(
        productId: p.id,
        name: p.name,
        category: p.category,
        unit: p.unit,
        amount: amount,
        doseHa: areaHa > 0 ? amount / areaHa : 0,
        concentrationPct: waterL > 0 ? amount / waterL * 100 : 0,
        copperPct: p.copperPct,
        nPct: p.nPct,
        phiDays: p.phiDays,
        targets: p.targets,
        activeSubstance: p.activeSubstance,
        pPct: p.pPct,
        kPct: p.kPct,
        caPct: p.caPct,
        mgPct: p.mgPct,
        sPct: p.sPct,
        omPct: p.omPct,
      );

  /// Ista stavka sa količinom pomnoženom sa [k] (doza po hektaru ostaje).
  SprayItem scaled(double k) => SprayItem(
        productId: productId,
        code: code,
        name: name,
        category: category,
        unit: unit,
        amount: amount * k,
        doseHa: doseHa,
        concentrationPct: concentrationPct,
        copperPct: copperPct,
        nPct: nPct,
        phiDays: phiDays,
        targets: targets,
        activeSubstance: activeSubstance,
        pPct: pPct,
        kPct: kPct,
        caPct: caPct,
        mgPct: mgPct,
        sPct: sPct,
        omPct: omPct,
      );

  final int? productId;

  /// Stari upisi (pre biblioteke): bakar, sumpor, bakar_sumpor, drugo.
  final String? code;
  final String name;
  final String category;
  final String unit;

  /// Ukupno stavljeno, kg ili L.
  final double amount;
  final double doseHa;
  final double concentrationPct;
  final double copperPct;
  @override
  final double nPct;
  final int phiDays;
  final List<String> targets;
  final String activeSubstance;

  /// Ostatak sastava đubriva, % (vidi [Composition]).
  @override
  final double pPct, kPct, caPct, mgPct, sPct, omPct;

  bool get isFertilizer => category == PrepCategories.fertilizer;

  /// Metalni bakar po hektaru.
  double get copperKgHa => doseHa * copperPct / 100;
  double get nitrogenKgHa => doseHa * nPct / 100;
}

/// Organsko đubrivo: uobičajena količina, korak i udeo azota.
class Fertilizer {
  const Fertilizer(this.code, this.defaultTHa, this.stepTHa, this.nPercent);

  final String code;
  final double defaultTHa;
  final double stepTHa;
  final double nPercent;

  static const manure = Fertilizer('stajnjak', 20, 5, 0.5);
  static const chickenPellets = Fertilizer('kokosije_pelet', 1.5, 0.5, 4);
  static const vermicompost = Fertilizer('glistenjak', 3, 1, 1.5);
  static const compost = Fertilizer('kompost', 10, 5, 1);
  static const other = Fertilizer('drugo_djubrivo', 1, 0.5, 0);

  static const all = [manure, chickenPellets, vermicompost, compost, other];

  static bool isFertilizer(String? code) => all.any((f) => f.code == code);
}

/// Fenofaze vinove loze koje korisnik označava u dnevniku (zapažanje).
/// Redosled je redosled u sezoni.
class Phases {
  static const budbreak = 'pupanje';

  /// Lastari dugi oko 10 cm (pravilo 3-10 za plamenjaču).
  static const shoots = 'lastari';
  static const flowering = 'cvetanje';
  static const fruitSet = 'zametanje';
  static const veraison = 'sarak';
  static const harvest = 'berba';

  static const all = [budbreak, shoots, flowering, fruitSet, veraison, harvest];
}

enum RiskLevel { low, medium, high }

/// Tekst sa servera: ključ za prevod i već preveden tekst za prikaz.
class Message {
  const Message(this.key, this.display);
  final String key;
  final String display;
}

class DiseaseRisk {
  const DiseaseRisk(this.disease, this.level);
  final String disease;
  final RiskLevel level;
}

/// Šta danas uraditi i zašto.
class TodayStatus {
  const TodayStatus({
    required this.date,
    required this.temperatureC,
    required this.actionTitle,
    required this.actionReason,
    required this.why,
    required this.actionKind,
    this.actionProduct,
    required this.risks,
    this.rainDate,
    required this.rainMm,
    required this.leafWetHours,
    this.protectedUntil,
    this.places = const [],
    this.outlook,
    this.window,
    this.windowNote,
    this.backup,
    this.sky = '',
    this.night = false,
  });

  final DateTime date;

  /// Vreme sada: clear, partly, cloudy, fog, rain, snow, storm ('' nepoznato).
  final String sky;

  /// Sunce je zašlo (mesec umesto sunca).
  final bool night;

  /// null: stanica nije poslala merenje u poslednjih 30 dana.
  final double? temperatureC;
  final Message actionTitle;
  final Message actionReason;
  final List<Message> why;
  final String actionKind;
  final String? actionProduct;
  final List<DiseaseRisk> risks;

  /// Sledeća kiša iz prognoze (null: prognoza nije dostupna).
  final DateTime? rainDate;
  final double rainMm;
  final int leafWetHours;

  /// null: zaštita je istekla.
  final DateTime? protectedUntil;

  /// Savet za svaku sortu u svakom vinogradu (prazno: sorte nisu upisane).
  final List<PlaceAdvice> places;

  /// Rizik za naredne dane iz vremenske prognoze, odvojen od današnjeg
  /// (null: prognoza nije dostupna).
  final Outlook? outlook;

  /// Najbolji termin za prskanje iz današnjeg saveta; null kad nema šta da se
  /// prska, kad termina nema ili se ne zna.
  final SprayWindow? window;

  /// Zašto nema dobrog termina.
  final Message? windowNote;

  /// Problem sa noćnom rezervnom kopijom baze (null: sve je u redu).
  final BackupProblem? backup;
}

/// Rizik od bolesti za naredne dane, procenjen iz vremenske prognoze.
class Outlook {
  const Outlook({required this.days, this.warning, this.note});
  final List<OutlookDay> days;

  /// null: ne očekuje se ništa novo za šta se treba pripremiti.
  final OutlookWarning? warning;

  /// Zašto nema prognoze rizika (loza miruje).
  final Message? note;
}

class OutlookDay {
  const OutlookDay(this.date, this.risks);
  final DateTime date;
  final List<DiseaseRisk> risks;
}

/// Najhitnija očekivana zaraza i organska mera koja je sprečava.
class OutlookWarning {
  const OutlookWarning({
    required this.date,
    required this.actBy,
    required this.disease,
    required this.level,
    required this.actionKind,
    required this.actionTitle,
    required this.actionReason,
    required this.why,
    this.window,
    this.windowNote,
  });

  /// Dan kada se očekuju uslovi za zarazu.
  final DateTime date;

  /// Poslednji dobar dan za meru.
  final DateTime actBy;
  final String disease;
  final RiskLevel level;

  /// spray, canopy ili monitor (zaštita još važi).
  final String actionKind;
  final Message actionTitle;
  final Message actionReason;
  final List<Message> why;

  /// Najbolji termin za prskanje; null kad ga nema ili se ne zna.
  final SprayWindow? window;

  /// Zašto nema dobrog termina.
  final Message? windowNote;

  bool get protected => actionKind == 'monitor';
}

/// Termin za prskanje po lokalnom vremenu vinograda.
class SprayWindow {
  const SprayWindow(this.from, this.to, this.conditions);
  final DateTime from;
  final DateTime to;
  final Message conditions;
}

/// Upozorenje servera da rezervna kopija baze ili slanje na Google Drive nije uspelo.
class BackupProblem {
  const BackupProblem(this.title, this.text);
  final Message title;
  final Message text;
}

/// Savet za jednu sortu u jednom vinogradu: njena fenofaza i njena zaštita.
class PlaceAdvice {
  const PlaceAdvice({
    required this.place,
    required this.vineyardName,
    required this.phase,
    required this.actionTitle,
    required this.actionReason,
    required this.actionKind,
    this.actionProduct,
    required this.risks,
    this.protectedUntil,
    this.outlook,
  });

  final Place place;
  final String vineyardName;
  final String phase;
  final Message actionTitle;
  final Message actionReason;
  final String actionKind;
  final String? actionProduct;
  final List<DiseaseRisk> risks;
  final DateTime? protectedUntil;
  final Outlook? outlook;
}

/// Jedna sorta u jednom vinogradu: gde je rad urađen.
class Place {
  const Place(this.vineyardId, this.variety);
  final int vineyardId;

  /// Naziv sorte ('' za vinograd bez upisanih sorti).
  final String variety;

  @override
  bool operator ==(Object other) =>
      other is Place && other.vineyardId == vineyardId && other.variety.toLowerCase() == variety.toLowerCase();

  @override
  int get hashCode => Object.hash(vineyardId, variety.toLowerCase());
}

/// Jedan upis u dnevnik.
/// Koliko je bolesti viđeno (journal.Amount na serveru).
class Amounts {
  static const none = 'none';
  static const few = 'few';
  static const many = 'many';
  static const all = [none, few, many];
}

/// Jedna bolest koju je korisnik tražio pri obilasku. „none": pregledano, nema.
class Symptom {
  const Symptom(this.disease, this.amount);
  final String disease;
  final String amount;
}

/// Poređenje viđenih simptoma sa rizikom koji je aplikacija ranije računala.
class AccuracyReport {
  const AccuracyReport({this.year = 0, this.diseases = const [], this.places = const []});

  /// Sezona (0: još nema upisanih pregleda).
  final int year;
  final List<AccuracyScore> diseases;
  final List<PlaceAccuracy> places;
}

/// Zbir za jednu bolest; [hint] (few, ok, strict, loose) samo za ceo posed.
class AccuracyScore {
  const AccuracyScore(this.disease, {this.hits = 0, this.missed = 0, this.falseAlarms = 0, this.hint = ''});
  final String disease;
  final int hits, missed, falseAlarms;
  final String hint;
}

/// Jedna sorta u vinogradu, najnoviji pregled prvi.
class PlaceAccuracy {
  const PlaceAccuracy(
      {required this.place, required this.vineyardName, this.diseases = const [], this.checks = const []});
  final Place place;
  final String vineyardName;
  final List<AccuracyScore> diseases;
  final List<AccuracyCheck> checks;
}

/// Jedna bolest iz jednog pregleda. [verdict]: šifre advice.Verdict* sa servera.
class AccuracyCheck {
  const AccuracyCheck(
      {required this.date,
      required this.symptom,
      required this.verdict,
      this.level = RiskLevel.low,
      this.riskFrom,
      this.recheckOn});
  final DateTime date;
  final Symptom symptom;
  final String verdict;
  final RiskLevel level;
  final DateTime? riskFrom;
  final DateTime? recheckOn;
}

class JournalEntry {
  const JournalEntry({
    this.id,
    required this.kind,
    required this.date,
    this.product,
    this.doseKgHa,
    this.nShare,
    this.note,
    this.phase,
    this.items = const [],
    this.areaHa,
    this.waterL,
    this.places = const [],
    this.symptoms = const [],
  });

  /// Broj upisa na serveru (null dok nije sačuvan).
  final String? id;
  final String kind;
  final DateTime date;
  final String? product;

  /// Za đubrivo: kg/ha (t/ha × 1000).
  final double? doseKgHa;
  final double? nShare;
  final String? note;

  /// Fenofaza koja je tog dana počela (samo za zapažanje).
  final String? phase;

  /// Prskanje: svi preparati iz rezervoara, poprskana površina i ukupno vode.
  final List<SprayItem> items;
  final double? areaHa;
  final double? waterL;

  /// Sorte u vinogradima gde je rađeno. Prazno: ceo posed (stari upisi).
  final List<Place> places;

  /// Zapažanje: bolesti koje su gledane i koliko ih ima.
  final List<Symptom> symptoms;

  /// Važi li upis za sortu u vinogradu (upis bez mesta važi svuda).
  bool covers(Place p) => places.isEmpty || places.contains(p);

  /// Važi li upis za bilo koju sortu vinograda (upis bez mesta važi svuda).
  bool inVineyard(int id) => places.isEmpty || places.any((p) => p.vineyardId == id);

  /// Bakar po hektaru u ovom upisu (stari upisi: doza je već kg bakra/ha).
  double get copperKgHa {
    if (items.isNotEmpty) return items.fold(0.0, (a, i) => a + i.copperKgHa);
    return Products.hasCopper(product) ? (doseKgHa ?? 0) : 0;
  }

  /// Uneti azot, kg N/ha.
  double? get nitrogenKgHa => doseKgHa != null && nShare != null ? doseKgHa! * nShare! : null;

  /// Kopija kao novi upis (bez broja), npr. „ponovi poslednje".
  JournalEntry copyWith({DateTime? date}) => JournalEntry(
        kind: kind,
        date: date ?? this.date,
        product: product,
        doseKgHa: doseKgHa,
        nShare: nShare,
        note: note,
        phase: phase,
        items: items,
        areaHa: areaHa,
        waterL: waterL,
        places: places,
        symptoms: symptoms,
      );

  /// Isti upis (sa istim brojem) za druga mesta.
  JournalEntry withPlaces(List<Place> places, {double? areaHa, double? waterL, List<SprayItem>? items}) => JournalEntry(
        id: id,
        kind: kind,
        date: date,
        product: product,
        doseKgHa: doseKgHa,
        nShare: nShare,
        note: note,
        phase: phase,
        items: items ?? this.items,
        areaHa: areaHa ?? this.areaHa,
        waterL: waterL ?? this.waterL,
        places: places,
        symptoms: symptoms,
      );
}

/// Sažetak celog poseda za ekrane Danas, Upiši i Vinograd.
class Parcel {
  const Parcel({
    required this.name,
    required this.areaHa,
    this.cadastralAreaHa = 0,
    this.vines = 0,
    this.rowCount = 0,
    this.vineyardCount = 1,
    required this.varieties,
    required this.stationOnline,
    required this.lastDataMinutes,
    required this.copperUsedKgHa,
    required this.copperLimitKgHa,
    this.position,
  });

  /// Položaj stanice (za mapu); null: nepoznat.
  final GeoPoint? position;

  /// Naziv poseda.
  final String name;

  /// Zasađeno: dužina redova × razmak između redova.
  final double areaHa;

  /// Zbir površina katastarskih parcela (0: nije upisano).
  final double cadastralAreaHa;
  final int vines;
  final int rowCount;
  final int vineyardCount;
  final List<String> varieties;
  final bool stationOnline;
  final int lastDataMinutes;
  final double copperUsedKgHa;
  final double copperLimitKgHa;
}

/// Pravac reda (osa reda): šifre su iste kao na serveru.
class Orientations {
  static const northSouth = 'ns';
  static const northeastSouthwest = 'nesw';
  static const eastWest = 'ew';
  static const southeastNorthwest = 'senw';

  static const all = [northSouth, northeastSouthwest, eastWest, southeastNorthwest];
}

/// Tačka na Zemlji (WGS84), decimalni stepeni.
class GeoPoint {
  const GeoPoint(this.lat, this.lon);
  final double lat;
  final double lon;

  @override
  bool operator ==(Object other) => other is GeoPoint && other.lat == lat && other.lon == lon;
  @override
  int get hashCode => Object.hash(lat, lon);
  @override
  String toString() => 'GeoPoint($lat, $lon)';
}

/// Deo reda na mapi: od početka do kraja (red sa prolazom ima dva dela).
typedef RowPart = (GeoPoint, GeoPoint);

/// Način unosa granice vinograda.
class BoundaryModes {
  static const walk = 'walk'; // obilazak telefonom
  static const satellite = 'satellite'; // crtanje na satelitskom snimku
  static const manual = 'manual'; // bez mape: broj redova i dužine
}

/// Jedan red čokota. Dovoljna je dužina ili broj čokota; drugo se računa iz razmaka čokota.
class VineRow {
  const VineRow({
    this.variety = '',
    this.lengthM = 0,
    this.vines,
    this.orientation = '',
    this.elevStartM,
    this.elevEndM,
    this.missing = 0,
    this.line = const [],
  });

  final String variety;

  /// 0: broj čokota × razmak čokota.
  final double lengthM;

  /// null: dužina / razmak čokota.
  final int? vines;
  final String orientation;

  /// Nadmorska visina početka i kraja reda, m (iz karte terena kad je red na mapi).
  final double? elevStartM;
  final double? elevEndM;

  /// Prazna mesta: izvađeni čokoti. Dužina reda ostaje ista.
  final int missing;

  /// Delovi reda na mapi; prazno: red nije nacrtan na mapi.
  final List<RowPart> line;

  double lengthFor(double vineSpacingM) => lengthM > 0 || vines == null ? lengthM : vines! * vineSpacingM;

  /// Mesta za čokote: upisan broj čokota, inače dužina / razmak čokota.
  int placesFor(double vineSpacingM) =>
      vines ?? (vineSpacingM > 0 && lengthM > 0 ? (lengthM / vineSpacingM + 1e-9).floor() : 0);

  /// Čokoti u redu: mesta bez praznih.
  int vinesFor(double vineSpacingM) => (placesFor(vineSpacingM) - missing).clamp(0, 1 << 30);

  VineRow copyWith({
    String? variety,
    double? lengthM,
    int? Function()? vines,
    int? missing,
    double? Function()? elevStartM,
    double? Function()? elevEndM,
  }) =>
      VineRow(
        variety: variety ?? this.variety,
        lengthM: lengthM ?? this.lengthM,
        vines: vines != null ? vines() : this.vines,
        orientation: orientation,
        elevStartM: elevStartM != null ? elevStartM() : this.elevStartM,
        elevEndM: elevEndM != null ? elevEndM() : this.elevEndM,
        missing: missing ?? this.missing,
        line: line,
      );

  /// Isti podaci (za spajanje uzastopnih redova u grupu).
  bool same(VineRow o) =>
      variety == o.variety &&
      lengthM == o.lengthM &&
      vines == o.vines &&
      orientation == o.orientation &&
      elevStartM == o.elevStartM &&
      elevEndM == o.elevEndM &&
      missing == o.missing &&
      line.isEmpty &&
      o.line.isEmpty;
}

/// Katastarska parcela na kojoj leži vinograd.
class CadastralParcel {
  const CadastralParcel({this.municipality = '', this.number = '', this.areaM2 = 0, this.lat, this.lon});

  final String municipality;
  final String number;

  /// Površina iz katastra (0: nije upisana).
  final double areaM2;
  final double? lat;
  final double? lon;

  bool get hasLocation => lat != null && lon != null;
}

/// Jedan vinograd: redovi i katastarske parcele na kojima leži.
class Vineyard {
  const Vineyard({
    this.id,
    required this.name,
    this.cadastral = const [],
    this.rowSpacingM = 0,
    this.vineSpacingM = 0,
    this.varieties = const [],
    this.rows = const [],
    this.main = false,
    this.boundary = const [],
    this.boundaryMode = '',
    this.rowBearingDeg,
    this.headlandStartM = 0,
    this.headlandEndM = 0,
    this.passageAtM,
    this.passageWidthM,
    this.plantedYear,
  });

  /// null: još nije sačuvan.
  final int? id;
  final String name;
  final List<CadastralParcel> cadastral;

  /// Razmak između redova i uobičajeni razmak čokota u redu, m.
  final double rowSpacingM;
  final double vineSpacingM;
  final List<String> varieties;
  final List<VineRow> rows;

  /// Vinograd sa stanicom: dnevnik pripada njemu, ne može da se obriše.
  final bool main;

  /// Granica zasada (ne katastarske parcele); prazno: nije nacrtana.
  final List<GeoPoint> boundary;

  /// Kako je granica uneta: [BoundaryModes].
  final String boundaryMode;

  /// Pravac reda od početka ka kraju, stepeni od severa.
  final double? rowBearingDeg;

  /// Uvratine: prostor za okretanje na početku i kraju redova.
  final double headlandStartM;
  final double headlandEndM;

  /// Prolaz preko redova: udaljenost od početka redova i širina.
  final double? passageAtM;
  final double? passageWidthM;

  /// Godina sadnje; null: nije uneta.
  final int? plantedYear;

  bool get hasPassage => passageAtM != null && passageWidthM != null;

  /// Redovi su nacrtani na mapi.
  bool get onMap => rows.any((r) => r.line.isNotEmpty);

  /// Prazna mesta u svim redovima.
  int get missing => rows.fold(0, (a, r) => a + r.missing);

  double get rowsLengthM => rows.fold(0.0, (a, r) => a + r.lengthFor(vineSpacingM));
  double get areaHa => rowsLengthM * rowSpacingM / 10000;
  double get cadastralAreaHa => cadastral.fold(0.0, (a, c) => a + c.areaM2) / 10000;

  /// Širina: broj redova × razmak između redova.
  double get widthM => rows.length * rowSpacingM;
  double get avgRowLengthM => rows.isEmpty ? 0 : rowsLengthM / rows.length;
  int get vines => rows.fold(0, (a, r) => a + r.vinesFor(vineSpacingM));

  /// Mesta za upis: svaka sorta (ili ceo vinograd ako sorte nisu upisane).
  List<Place> get places => id == null
      ? const []
      : allVarieties.isEmpty
          ? [Place(id!, '')]
          : [for (final v in allVarieties) Place(id!, v)];

  /// Zasađena površina jedne sorte, ha ('' : ceo vinograd bez sorti).
  double varietyAreaHa(String variety) {
    if (variety.isEmpty && allVarieties.isEmpty) return areaHa;
    final m = rows
        .where((r) => r.variety.toLowerCase() == variety.toLowerCase())
        .fold(0.0, (a, r) => a + r.lengthFor(vineSpacingM));
    return m * rowSpacingM / 10000;
  }

  /// Sorte iz spiska i iz redova, bez ponavljanja.
  List<String> get allVarieties {
    final out = <String>[];
    for (final v in [...varieties, ...rows.map((r) => r.variety)]) {
      if (v.isNotEmpty && !out.any((x) => x.toLowerCase() == v.toLowerCase())) out.add(v);
    }
    return out;
  }

  Vineyard copyWith({
    int? Function()? id,
    String? name,
    List<CadastralParcel>? cadastral,
    double? rowSpacingM,
    double? vineSpacingM,
    List<String>? varieties,
    List<VineRow>? rows,
    List<GeoPoint>? boundary,
    String? boundaryMode,
    double? Function()? rowBearingDeg,
    double? headlandStartM,
    double? headlandEndM,
    double? Function()? passageAtM,
    double? Function()? passageWidthM,
    int? Function()? plantedYear,
    bool? main,
  }) =>
      Vineyard(
        id: id != null ? id() : this.id,
        name: name ?? this.name,
        cadastral: cadastral ?? this.cadastral,
        rowSpacingM: rowSpacingM ?? this.rowSpacingM,
        vineSpacingM: vineSpacingM ?? this.vineSpacingM,
        varieties: varieties ?? this.varieties,
        rows: rows ?? this.rows,
        main: main ?? this.main,
        boundary: boundary ?? this.boundary,
        boundaryMode: boundaryMode ?? this.boundaryMode,
        rowBearingDeg: rowBearingDeg != null ? rowBearingDeg() : this.rowBearingDeg,
        headlandStartM: headlandStartM ?? this.headlandStartM,
        headlandEndM: headlandEndM ?? this.headlandEndM,
        passageAtM: passageAtM != null ? passageAtM() : this.passageAtM,
        passageWidthM: passageWidthM != null ? passageWidthM() : this.passageWidthM,
        plantedYear: plantedYear != null ? plantedYear() : this.plantedYear,
      );
}

/// Ceo posed: naziv i svi vinogradi.
class Holding {
  const Holding({required this.name, required this.vineyards});
  final String name;
  final List<Vineyard> vineyards;

  double get areaHa => vineyards.fold(0.0, (a, v) => a + v.areaHa);
  double get cadastralAreaHa => vineyards.fold(0.0, (a, v) => a + v.cadastralAreaHa);
  int get vines => vineyards.fold(0, (a, v) => a + v.vines);
  int get rowCount => vineyards.fold(0, (a, v) => a + v.rows.length);

  /// Sve sorte u svim vinogradima: mesta za upis rada.
  List<Place> get places => [for (final v in vineyards) ...v.places];

  Vineyard? vineyard(int id) => vineyards.where((v) => v.id == id).firstOrNull;

  /// Površina izabranih mesta, ha.
  double areaOf(Iterable<Place> places) =>
      places.fold(0.0, (a, p) => a + (vineyard(p.vineyardId)?.varietyAreaHa(p.variety) ?? 0));

  List<String> get varieties {
    final out = <String>[];
    for (final v in vineyards.expand((v) => v.allVarieties)) {
      if (!out.any((x) => x.toLowerCase() == v.toLowerCase())) out.add(v);
    }
    return out;
  }
}
