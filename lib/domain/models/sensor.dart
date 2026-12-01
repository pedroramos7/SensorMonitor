import 'package:equatable/equatable.dart';

class Sensor extends Equatable {
  const Sensor(
      {required this.id,
      required this.pressure,
      required this.temperature,
      required this.rssi,
      required this.batteryLevel});
  final String id;
  final double pressure;
  final double temperature;
  final int rssi;
  final int batteryLevel;
  bool get lowBattery => batteryLevel <= 20;
  bool get weakSignal => rssi <= -85;
  @override
  List<Object> get props => [id, pressure, temperature, rssi, batteryLevel];
}
