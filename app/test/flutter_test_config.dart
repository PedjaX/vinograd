import 'dart:async';

import 'package:vinograd/widgets/sat_map.dart';

/// U testovima nema mreže: satelitski snimak se ne učitava.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  MapTiles.enabled = false;
  await testMain();
}
