import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_monitor/data/api/mock_api_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('sensor-list mock returns 404 when its JSON has no sensors', () async {
    final client = MockApiClient(
      sensorLatency: Duration.zero,
      loadSensorsJson: () async => '{"sensors":[]}',
    );
    final response = await client.getSensors();
    expect(response.statusCode, 404);
    expect(jsonDecode(response.body), {'error': 'No sensors found'});
  });

  test('mock client returns a status code and an encoded JSON body', () async {
    final client = MockApiClient(latency: Duration.zero);
    final response = await client.getSerialNumber('SENSOR_001');
    expect(response.statusCode, 200);
    expect(jsonDecode(response.body), {
      'sensorId': 'SENSOR_001',
      'serialNumber': 'SN-2026-0001',
    });
  });

  test('mock 503 response has JSON and retry returns the stable serial',
      () async {
    final client = MockApiClient(latency: Duration.zero);
    const sensorId = 'SENSOR_003';
    final failure = await client.getSerialNumber(sensorId);
    expect(failure.statusCode, 503);
    expect(jsonDecode(failure.body), {'error': 'Service unavailable'});
    final retry = await client.getSerialNumber(sensorId);
    final subsequent = await client.getSerialNumber(sensorId);
    expect(retry.statusCode, 200);
    expect(jsonDecode(retry.body)['serialNumber'], 'SN-2026-0003');
    expect(subsequent.body, retry.body);
  });

  test('unknown sensor returns a JSON 404 response', () async {
    final response =
        await MockApiClient(latency: Duration.zero).getSerialNumber('UNKNOWN');
    expect(response.statusCode, 404);
    expect(jsonDecode(response.body), {'error': 'Sensor not found'});
  });

  test(
      'every sensor request generates readings without serials and follows JSON membership',
      () async {
    final entries = <Map<String, dynamic>>[
      {
        'id': 'SENSOR_A',
        'pressure': 3.8,
        'temperature': 28,
        'rssi': -55,
        'batteryLevel': 90,
        'serialNumber': 'SN-A'
      },
    ];
    final client = MockApiClient(
      latency: Duration.zero,
      sensorLatency: Duration.zero,
      failFirstFor: const {},
      loadSensorsJson: () async => jsonEncode({'sensors': entries}),
    );
    final first = await client.getSensors();
    expect(first.statusCode, 200);
    expect(jsonDecode(first.body)['sensors'].single['id'], 'SENSOR_A');
    entries.add({
      'id': 'SENSOR_B',
      'pressure': 3.8,
      'temperature': 30,
      'rssi': -60,
      'batteryLevel': 80,
      'serialNumber': 'SN-B'
    });
    final updated = await client.getSensors();
    expect(updated.statusCode, 200);
    final sensors = jsonDecode(updated.body)['sensors'] as List;
    expect(sensors.map((json) => json['id']), ['SENSOR_A', 'SENSOR_B']);
    for (final response in [first, updated]) {
      final readings = jsonDecode(response.body)['sensors'] as List;
      for (final sensor in readings) {
        expect(
            (sensor as Map).keys,
            unorderedEquals([
              'id',
              'pressure',
              'temperature',
              'rssi',
              'batteryLevel',
            ]));
        expect(sensor['pressure'], inInclusiveRange(2.1, 2.7));
        expect(sensor['temperature'], inInclusiveRange(26, 41));
        expect(sensor['rssi'], inInclusiveRange(-95, -50));
        expect(sensor['batteryLevel'], inInclusiveRange(0, 100));
      }
    }
    final serial = await client.getSerialNumber('SENSOR_B');
    expect(jsonDecode(serial.body),
        {'sensorId': 'SENSOR_B', 'serialNumber': 'SN-B'});
    entries.clear();
    expect((await client.getSensors()).statusCode, 404);
  });
}
