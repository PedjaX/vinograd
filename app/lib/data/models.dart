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
  });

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

/// Jedan red čokota. Dovoljna je dužina ili broj čokota; drugo se računa iz razmaka čokota.
class VineRow {
  const VineRow({
    this.variety = '',
    this.lengthM = 0,
    this.vines,
    this.orientation = '',
    this.elevStartM,
    this.elevEndM,
  });

  final String variety;

  /// 0: broj čokota × razmak čokota.
  final double lengthM;

  /// null: dužina / razmak čokota.
  final int? vines;
  final String orientation;

  /// Nadmorska visina početka i kraja reda, m.
  final double? elevStartM;
  final double? elevEndM;

  double lengthFor(double vineSpacingM) => lengthM > 0 || vines == null ? lengthM : vines! * vineSpacingM;

  int vinesFor(double vineSpacingM) =>
      vines ?? (vineSpacingM > 0 && lengthM > 0 ? (lengthM / vineSpacingM + 1e-9).floor() : 0);

  /// Isti podaci (za spajanje uzastopnih redova u grupu).
  bool same(VineRow o) =>
      variety == o.variety &&
      lengthM == o.lengthM &&
      vines == o.vines &&
      orientation == o.orientation &&
      elevStartM == o.elevStartM &&
      elevEndM == o.elevEndM;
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

  double get rowsLengthM => rows.fold(0.0, (a, r) => a + r.lengthFor(vineSpacingM));
  double get areaHa => rowsLengthM * rowSpacingM / 10000;
  double get cadastralAreaHa => cadastral.fold(0.0, (a, c) => a + c.areaM2) / 10000;

  /// Širina: broj redova × razmak između redova.
  double get widthM => rows.length * rowSpacingM;
  double get avgRowLengthM => rows.isEmpty ? 0 : rowsLengthM / rows.length;
  int get vines => rows.fold(0, (a, r) => a + r.vinesFor(vineSpacingM));

  /// Sorte iz spiska i iz redova, bez ponavljanja.
  List<String> get allVarieties {
    final out = <String>[];
    for (final v in [...varieties, ...rows.map((r) => r.variety)]) {
      if (v.isNotEmpty && !out.any((x) => x.toLowerCase() == v.toLowerCase())) out.add(v);
    }
    return out;
  }

  Vineyard copyWith({
    String? name,
    List<CadastralParcel>? cadastral,
    double? rowSpacingM,
    double? vineSpacingM,
    List<String>? varieties,
    List<VineRow>? rows,
  }) =>
      Vineyard(
        id: id,
        name: name ?? this.name,
        cadastral: cadastral ?? this.cadastral,
        rowSpacingM: rowSpacingM ?? this.rowSpacingM,
        vineSpacingM: vineSpacingM ?? this.vineSpacingM,
        varieties: varieties ?? this.varieties,
        rows: rows ?? this.rows,
        main: main,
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
  List<String> get varieties {
    final out = <String>[];
    for (final v in vineyards.expand((v) => v.allVarieties)) {
      if (!out.any((x) => x.toLowerCase() == v.toLowerCase())) out.add(v);
    }
    return out;
  }
}
