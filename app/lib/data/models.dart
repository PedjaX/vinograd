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

/// Preparati za zaštitu dozvoljeni u organskoj proizvodnji.
class Products {
  static const copper = 'bakar';
  static const sulfur = 'sumpor';
  static const copperSulfur = 'bakar_sumpor';
  static const other = 'drugo';

  static const all = [copper, sulfur, copperSulfur, other];

  static bool hasCopper(String? p) => p == copper || p == copperSulfur;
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
  });

  final DateTime date;
  final double temperatureC;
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
}

/// Jedan upis u dnevnik.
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
      );
}

class Parcel {
  const Parcel({
    required this.name,
    required this.rows,
    required this.rowLengthM,
    required this.rowSpacingM,
    this.vineSpacingM = 0,
    required this.varieties,
    this.cadastralMunicipality = '',
    this.cadastralNumber = '',
    this.lat,
    this.lon,
    required this.stationOnline,
    required this.lastDataMinutes,
    required this.copperUsedKgHa,
    required this.copperLimitKgHa,
  });

  final String name;
  final int rows;
  final double rowLengthM;
  final double rowSpacingM;

  /// Razmak između čokota u redu (0: nije upisan).
  final double vineSpacingM;
  final List<String> varieties;

  /// Katastarska opština i broj parcele.
  final String cadastralMunicipality;
  final String cadastralNumber;

  /// Položaj parcele (sa Google mapa); null: nije upisan.
  final double? lat;
  final double? lon;

  final bool stationOnline;
  final int lastDataMinutes;
  final double copperUsedKgHa;
  final double copperLimitKgHa;

  /// Površina iz broja redova, dužine reda i razmaka.
  double get areaHa => rows * rowLengthM * rowSpacingM / 10000;

  /// Približan broj čokota (0: razmak u redu nije upisan).
  int get vines => vineSpacingM > 0 && rows > 0 ? rows * (rowLengthM / vineSpacingM + 1e-9).floor() : 0;

  bool get hasLocation => lat != null && lon != null;

  /// Izmenjena parcela; podaci o stanici i bakru ostaju isti.
  Parcel edited({
    required String name,
    required int rows,
    required double rowLengthM,
    required double rowSpacingM,
    required double vineSpacingM,
    required List<String> varieties,
    required String cadastralMunicipality,
    required String cadastralNumber,
    required double? lat,
    required double? lon,
  }) =>
      Parcel(
        name: name,
        rows: rows,
        rowLengthM: rowLengthM,
        rowSpacingM: rowSpacingM,
        vineSpacingM: vineSpacingM,
        varieties: varieties,
        cadastralMunicipality: cadastralMunicipality,
        cadastralNumber: cadastralNumber,
        lat: lat,
        lon: lon,
        stationOnline: stationOnline,
        lastDataMinutes: lastDataMinutes,
        copperUsedKgHa: copperUsedKgHa,
        copperLimitKgHa: copperLimitKgHa,
      );
}
