import 'package:flutter/foundation.dart';

/// Obaveštenja na ovom uređaju. Imena su ista kao u web/push.js.
enum PushState {
  /// Pregledač ili server ih nema: ništa se ne prikazuje.
  unsupported,

  /// iPhone: prvo treba dodati aplikaciju na početni ekran.
  install,

  /// Zabranjena u podešavanjima telefona.
  denied,
  off,
  on,
}

abstract class PushPlatform {
  Future<PushState> state(String lang);
  Future<PushState> enable(String lang);
  Future<PushState> disable();

  /// Pošalji probno obaveštenje na ovaj uređaj.
  Future<PushState> test();

  /// Korisnik je sklonio ponudu na ovom uređaju.
  bool get hidden;
  void hide();
}

class PushController extends ChangeNotifier {
  PushController(this._platform);

  final PushPlatform? _platform;

  PushState _state = PushState.unsupported;
  PushState get state => _state;

  bool _busy = false;
  bool get busy => _busy;

  /// Ponudi uključivanje na vrhu ekrana Danas.
  bool get offer => _state != PushState.unsupported && _state != PushState.on && !_platform!.hidden;

  void hide() {
    _platform?.hide();
    notifyListeners();
  }

  /// Vraća grešku za prikaz, ili null.
  Future<String?> _run(Future<PushState> Function(PushPlatform) f) async {
    final p = _platform;
    if (p == null || _busy) return null;
    _busy = true;
    notifyListeners();
    try {
      _state = await f(p);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Error: ', '');
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String?> load(String lang) => _run((p) => p.state(lang));
  Future<String?> enable(String lang) => _run((p) => p.enable(lang));
  Future<String?> disable() => _run((p) => p.disable());
  Future<String?> test() => _run((p) => p.test());
}
