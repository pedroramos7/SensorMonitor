import 'dart:math';
import 'package:sensor_monitor/domain/models/sensor.dart';

class SimulatedBleSource {
  SimulatedBleSource(
      {Random? random,
      List<Sensor>? sensors,
      this.latency = const Duration(seconds: 1)})
      : _random = random ?? Random(),
        _sensors = sensors == null ? null : List.unmodifiable(sensors);
  final Duration latency;
  final Random _random;
  final List<Sensor>? _sensors;
  static const ids = ['SENSOR_001', 'SENSOR_002', 'SENSOR_003', 'SENSOR_004'];

  List<Sensor> initialFrame() =>
      _sensors ??
      List.generate(
          ids.length,
          (i) => Sensor(
              id: ids[i],
              pressure: 2.4 + i * .05,
              temperature: 28.0 + i * 2,
              rssi: i == 2 ? -89 : -55 - i * 4,
              batteryLevel: i == 3 ? 18 : 96 - i * 11));

  Future<List<Sensor>> nextFrame() async {
    await Future<void>.delayed(latency);
    final initial = initialFrame();
    return List.generate(
        initial.length,
        (i) => Sensor(
            id: initial[i].id,
            pressure: 2.1 + _random.nextInt(61) / 100,
            temperature: 26 + _random.nextInt(151) / 10,
            rssi: -50 - _random.nextInt(46),
            batteryLevel: initial[i].lowBattery
                ? 10 + _random.nextInt(11)
                : 60 + _random.nextInt(41)));
  }
}
