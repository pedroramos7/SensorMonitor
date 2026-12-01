import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import '../data_sources/simulated_ble_source.dart';
import '../models/sensor_response.dart';
import 'api_client.dart';

class MockApiClient implements ApiClient {
  MockApiClient({
    this.latency = const Duration(milliseconds: 900),
    this.sensorLatency = const Duration(seconds: 1),
    Set<String> failFirstFor = const {'SENSOR_003'},
    Future<String> Function()? loadSensorsJson,
    Random? random,
  })  : _failFirstFor = Set.unmodifiable(failFirstFor),
        _loadSensorsJson = loadSensorsJson ?? _loadAsset,
        _random = random ?? Random();

  final Duration latency, sensorLatency;
  final Set<String> _failFirstFor;
  final Future<String> Function() _loadSensorsJson;
  final Random _random;
  final Set<String> _attempted = {};

  static Future<String> _loadAsset() =>
      rootBundle.loadString('assets/mock/sensors.json', cache: false);

  @override
  Future<ApiResponse> getSensors() async {
    await Future<void>.delayed(sensorLatency);
    final payload =
        jsonDecode(await _loadSensorsJson()) as Map<String, dynamic>;
    final entries = (payload['sensors'] as List).cast<Map<String, dynamic>>();
    if (entries.isEmpty) {
      return const ApiResponse(
          statusCode: 404, body: '{"error":"No sensors found"}');
    }
    final source = SimulatedBleSource(
      sensors: entries
          .map((json) => SensorResponse.fromJson(json).toDomain())
          .toList(),
      random: _random,
      latency: Duration.zero,
    );
    final sensors = await source.nextFrame();
    return ApiResponse(
        statusCode: 200,
        body: jsonEncode({
          'sensors': [
            for (final sensor in sensors)
              {
                'id': sensor.id,
                'pressure': sensor.pressure,
                'temperature': sensor.temperature,
                'rssi': sensor.rssi,
                'batteryLevel': sensor.batteryLevel,
              }
          ],
        }));
  }

  @override
  Future<ApiResponse> getSerialNumber(String sensorId) async {
    await Future<void>.delayed(latency);
    final payload =
        jsonDecode(await _loadSensorsJson()) as Map<String, dynamic>;
    final entries = (payload['sensors'] as List).cast<Map<String, dynamic>>();
    final matches = entries.where((json) => json['id'] == sensorId);
    if (matches.isEmpty) {
      return const ApiResponse(
          statusCode: 404, body: '{"error":"Sensor not found"}');
    }
    final firstAttempt = _attempted.add(sensorId);
    if (firstAttempt && _failFirstFor.contains(sensorId)) {
      return const ApiResponse(
          statusCode: 503, body: '{"error":"Service unavailable"}');
    }
    return ApiResponse(
        statusCode: 200,
        body: jsonEncode({
          'sensorId': sensorId,
          'serialNumber': matches.single['serialNumber'],
        }));
  }
}
