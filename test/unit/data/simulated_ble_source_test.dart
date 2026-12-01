import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_monitor/data/data_sources/simulated_ble_source.dart';

void main() {
  test('100 BLE updates preserve IDs and valid reading ranges', () async {
    final source =
        SimulatedBleSource(random: Random(42), latency: Duration.zero);
    final ids = source.initialFrame().map((sensor) => sensor.id).toList();
    expect(ids.toSet().length, 4);
    for (var i = 0; i < 100; i++) {
      final sensors = await source.nextFrame();
      expect(sensors.map((sensor) => sensor.id), ids);
      for (final sensor in sensors) {
        expect(sensor.pressure, inInclusiveRange(2.1, 2.7));
        expect(sensor.temperature, inInclusiveRange(26, 41));
        expect(sensor.rssi, inInclusiveRange(-95, -50));
        expect(sensor.batteryLevel, inInclusiveRange(0, 100));
      }
    }
  });
}
