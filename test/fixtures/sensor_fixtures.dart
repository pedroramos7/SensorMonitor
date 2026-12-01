import 'package:sensor_monitor/domain/models/sensor.dart';

abstract final class SensorFixtures {
  static const initial = [
    Sensor(
        id: 'SENSOR_001',
        pressure: 2.40,
        temperature: 28.0,
        rssi: -55,
        batteryLevel: 96),
    Sensor(
        id: 'SENSOR_002',
        pressure: 2.45,
        temperature: 30.0,
        rssi: -59,
        batteryLevel: 85),
    Sensor(
        id: 'SENSOR_003',
        pressure: 2.50,
        temperature: 32.0,
        rssi: -89,
        batteryLevel: 74),
    Sensor(
        id: 'SENSOR_004',
        pressure: 2.55,
        temperature: 34.0,
        rssi: -67,
        batteryLevel: 18),
  ];
  static const updated = [
    Sensor(
        id: 'SENSOR_001',
        pressure: 2.61,
        temperature: 37.2,
        rssi: -57,
        batteryLevel: 95),
    Sensor(
        id: 'SENSOR_002',
        pressure: 2.62,
        temperature: 38.3,
        rssi: -61,
        batteryLevel: 84),
    Sensor(
        id: 'SENSOR_003',
        pressure: 2.63,
        temperature: 39.4,
        rssi: -90,
        batteryLevel: 73),
    Sensor(
        id: 'SENSOR_004',
        pressure: 2.64,
        temperature: 40.5,
        rssi: -69,
        batteryLevel: 17),
  ];
  static const serials = {
    'SENSOR_001': 'SN-2026-0001',
    'SENSOR_002': 'SN-2026-0002',
    'SENSOR_003': 'SN-2026-0003',
    'SENSOR_004': 'SN-2026-0004',
  };
}
