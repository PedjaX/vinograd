/// Čitanje koordinata kako ih daju Google mape.
library;

/// Prepoznaje:
/// - „45.25510, 19.84520" (desni klik na mapu, pa klik na brojeve),
/// - „45°15'18.4"N 19°50'42.7"E" (podaci o mestu),
/// - link sa „@45.2551,19.8452" ili „?q=45.2551,19.8452".
/// Vraća null ako u tekstu nema ispravnih koordinata.
(double, double)? parseLatLon(String input) {
  final s = input.trim();
  if (s.isEmpty) return null;

  (double, double)? ok(double lat, double lon) =>
      lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180 && !(lat == 0 && lon == 0) ? (lat, lon) : null;

  // Stepeni, minuti, sekunde; strane sveta N, S, E, W kao na Google mapama.
  const deg = r'''(\d{1,3})\s*°\s*(\d{1,2})\s*['′]\s*(\d+(?:[.,]\d+)?)\s*(?:"|″|'')?\s*''';
  final dms = RegExp('$deg([NS])[\\s,;]*$deg([EW])', caseSensitive: false).firstMatch(s);
  if (dms != null) {
    double part(int i) => double.parse(dms.group(i)!.replaceAll(',', '.'));
    var lat = part(1) + part(2) / 60 + part(3) / 3600;
    var lon = part(5) + part(6) / 60 + part(7) / 3600;
    if (dms.group(4)!.toUpperCase() == 'S') lat = -lat;
    if (dms.group(8)!.toUpperCase() == 'W') lon = -lon;
    return ok(lat, lon);
  }

  const n = r'(-?\d{1,3}(?:\.\d+)?)';
  final m = RegExp('@$n,$n').firstMatch(s) ??
      RegExp('[?&](?:q|query|ll)=$n(?:,|%2C)\\s*$n').firstMatch(s) ??
      RegExp('^$n\\s*[,; ]\\s*$n\$').firstMatch(s);
  if (m == null) return null;
  return ok(double.parse(m.group(1)!), double.parse(m.group(2)!));
}

/// Koordinate za prikaz i za Google mape: „45.25510, 19.84520".
String formatLatLon(double lat, double lon) => '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}';

/// Link koji otvara tačku u Google mapama (telefon otvara aplikaciju Mape).
Uri googleMapsUri(double lat, double lon) =>
    Uri.parse('https://www.google.com/maps/search/?api=1&query=${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}');
