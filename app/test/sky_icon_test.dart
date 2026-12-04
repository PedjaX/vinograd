import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/widgets/common.dart';

void main() {
  test('ikonica vremena prati stanje neba, nepoznato nije sunce', () {
    expect(skyIcon('clear').$1, Icons.wb_sunny_rounded);
    expect(skyIcon('clear', night: true).$1, Icons.nightlight_round);
    expect(skyIcon('cloudy').$1, Icons.cloud_rounded);
    expect(skyIcon('rain').$1, Icons.water_drop_rounded);
    expect(skyIcon('storm').$1, Icons.thunderstorm_rounded);
    expect(skyIcon('').$1, Icons.thermostat_rounded);
  });
}
