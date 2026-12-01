import '../../domain/models/sensor.dart';

class SensorResponse {
  const SensorResponse(
      this.id, this.pressure, this.temperature, this.rssi, this.batteryLevel);
  final String id;
  final double pressure, temperature;
  final int rssi, batteryLevel;

  factory SensorResponse.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final pressure = json['pressure'];
    final temperature = json['temperature'];
    final rssi = json['rssi'];
    final battery = json['batteryLevel'];
    if (id is! String ||
        id.trim().isEmpty ||
        pressure is! num ||
        !pressure.isFinite ||
        pressure < 0 ||
        temperature is! num ||
        !temperature.isFinite ||
        rssi is! int ||
        battery is! int ||
        battery < 0 ||
        battery > 100) {
      throw const FormatException('Invalid sensor response.');
    }
    return SensorResponse(
        id, pressure.toDouble(), temperature.toDouble(), rssi, battery);
  }

  Sensor toDomain() => Sensor(
      id: id,
      pressure: pressure,
      temperature: temperature,
      rssi: rssi,
      batteryLevel: batteryLevel);
}
