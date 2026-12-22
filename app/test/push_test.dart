import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/app_state.dart';
import 'package:vinograd/data/push.dart';
import 'package:vinograd/data/repository.dart';
import 'package:vinograd/main.dart';

class _Fake implements PushPlatform {
  _Fake(this.now, {this.testError});
  PushState now;
  final String? testError;
  int tests = 0;

  @override
  bool hidden = false;
  @override
  void hide() => hidden = true;
  @override
  Future<PushState> state(String lang) async => now;
  @override
  Future<PushState> enable(String lang) async => now = PushState.on;
  @override
  Future<PushState> disable() async => now = PushState.off;
  @override
  Future<PushState> test() async {
    tests++;
    await Future<void>.delayed(const Duration(milliseconds: 100)); // ekran se u međuvremenu iscrta
    if (testError != null) throw testError!;
    return now;
  }
}

void main() {
  Future<void> open(WidgetTester tester, PushPlatform? push) async {
    tester.view.physicalSize = const Size(400, 4600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        VineyardApp(state: AppState(repository: VineyardRepository(now: DateTime(2026, 6, 11, 8)), push: push)));
    await tester.pumpAndSettle();
  }

  testWidgets('uključivanje šalje probno, isključivanje ne nudi ponovo', (tester) async {
    final p = _Fake(PushState.off);
    await open(tester, p);
    await tester.tap(find.text('Uključi obaveštenja'));
    await tester.pumpAndSettle();
    expect(p.tests, 1);
    expect(find.text('Upozorenja na telefon'), findsNothing);

    await tester.tap(find.text('Obaveštenja na ovom uređaju su uključena'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Isključi na ovom uređaju'));
    await tester.pumpAndSettle();
    expect(p.now, PushState.off);
    // List sada nudi ponovno uključivanje; na vrhu ekrana ponude nema.
    expect(find.text('Uključi obaveštenja'), findsOneWidget);
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.text('Uključi obaveštenja'), findsNothing);
    expect(find.text('Obaveštenja na ovom uređaju su isključena'), findsOneWidget);
  });

  testWidgets('dozvola poništena u podešavanjima: posle povratka opet nudi uključivanje', (tester) async {
    final p = _Fake(PushState.on);
    await open(tester, p);
    expect(find.text('Uključi obaveštenja'), findsNothing);
    p.now = PushState.off;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(find.text('Uključi obaveštenja'), findsOneWidget);
  });

  testWidgets('greška pri probnom obaveštenju se vidi', (tester) async {
    await open(tester, _Fake(PushState.off, testError: 'nema veze'));
    await tester.tap(find.text('Uključi obaveštenja'));
    await tester.pumpAndSettle();
    expect(find.text('Nije uspelo'), findsOneWidget);
    expect(find.text('nema veze'), findsOneWidget);
  });

  testWidgets('iPhone bez ikonice: uputstvo umesto dugmeta; može da se skloni', (tester) async {
    await open(tester, _Fake(PushState.install));
    expect(find.textContaining('Add to Home Screen'), findsOneWidget);
    expect(find.text('Uključi obaveštenja'), findsNothing);
    await tester.tap(find.text('Ne na ovom uređaju'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Add to Home Screen'), findsNothing);
  });

  testWidgets('bez podrške se ništa ne prikazuje', (tester) async {
    for (final p in [null, _Fake(PushState.unsupported)]) {
      await open(tester, p);
      expect(find.textContaining('baveštenja'), findsNothing);
    }
  });
}
