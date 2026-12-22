import 'package:flutter/widgets.dart';

import 'data/push.dart';
import 'data/repository.dart';

/// Podrazumevani jezik: srpski, latinica.
const Locale kDefaultLocale = Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn');

const List<Locale> kAppLocales = [kDefaultLocale, Locale('en')];

class AppState extends ChangeNotifier {
  AppState({required this.repository, Locale? locale, PushPlatform? push})
      : _locale = locale ?? kDefaultLocale,
        push = PushController(push) {
    repository.addListener(notifyListeners);
    this.push.load(_locale.toLanguageTag());
  }

  final VineyardRepository repository;

  /// Obaveštenja na ovom uređaju.
  final PushController push;
  Locale _locale;

  Locale get locale => _locale;

  /// Izabrana kartica u glavnom meniju (Danas, Vreme, Upiši, Dnevnik, Parcela).
  int _tab = 0;
  int get tab => _tab;
  set tab(int value) {
    if (value == _tab) return;
    _tab = value;
    notifyListeners();
  }

  set locale(Locale value) {
    if (value == _locale) return;
    _locale = value;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
