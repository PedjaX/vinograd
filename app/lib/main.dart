import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'data/push_stub.dart' if (dart.library.js_interop) 'data/push_web.dart';
import 'data/remote_repository.dart';
import 'data/repository.dart';
import 'l10n/gen/app_localizations.dart';
import 'screens/home_shell.dart';
import 'theme.dart';

/// `--dart-define=SAMPLE=true`: primer podaci (probna verzija bez servera).
/// `--dart-define=API_URL=http://...`: adresa servera; inače web aplikacija
/// pita server sa kog je učitana, a ostale platforme http://localhost:8080.
const _sample = bool.fromEnvironment('SAMPLE');
const _apiUrl = String.fromEnvironment('API_URL');

void main() {
  final VineyardRepository repo;
  if (_sample) {
    repo = SampleRepository(demo: true);
  } else {
    final base = _apiUrl.isNotEmpty
        ? Uri.parse(_apiUrl.endsWith('/') ? _apiUrl : '$_apiUrl/')
        : (kIsWeb ? Uri.base.resolve('/') : Uri.parse('http://localhost:8080/'));
    repo = RemoteRepository(base)..startAutoRefresh();
  }
  runApp(VineyardApp(state: AppState(repository: repo, push: _sample ? null : browserPush())));
}

class VineyardApp extends StatelessWidget {
  const VineyardApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          locale: state.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const HomeShell(),
        ),
      ),
    );
  }
}
