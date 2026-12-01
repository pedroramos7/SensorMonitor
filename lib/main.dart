import 'package:flutter/material.dart';
import 'package:sensor_monitor/app.dart';
import 'package:sensor_monitor/data/api/mock_api_client.dart';
import 'package:sensor_monitor/data/repositories/api_sensor_repository.dart';
import 'package:sensor_monitor/data/repositories/api_serial_repository.dart';

void main() {
  final client = MockApiClient();
  runApp(SensorApp(
    sensors: ApiSensorRepository(client),
    serials: ApiSerialRepository(client),
  ));
}
