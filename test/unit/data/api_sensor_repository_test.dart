import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_monitor/data/api/api_client.dart';
import 'package:sensor_monitor/data/repositories/api_sensor_repository.dart';
import 'package:sensor_monitor/domain/exceptions/sensor_lookup_exception.dart';
import '../../fakes/response_api_client.dart';
import '../../fixtures/sensor_fixtures.dart';

Map<String, dynamic> sensorJson(String id) => {
      'id': id,
      'pressure': 2.4,
      'temperature': 28,
      'rssi': -55,
      'batteryLevel': 96,
    };

void main() {
  test('requests the sensor list and maps every returned sensor', () async {
    final client = ResponseApiClient(ApiResponse(
      statusCode: 200,
      body: jsonEncode({
        'sensors': [sensorJson('SENSOR_001'), sensorJson('NEW')]
      }),
    ));
    final repository = ApiSensorRepository(client);
    final sensors = await repository.fetchSensors();
    expect(client.sensorRequests, 1);
    expect(client.serialRequests, 0);
    expect(sensors.length, 2);
    expect(sensors.first, SensorFixtures.initial.first);
    expect(sensors.last.id, 'NEW');
  });

  test('maps sensor-list 404 to no sensors without parsing its body', () async {
    final client = ResponseApiClient(
      const ApiResponse(statusCode: 404, body: 'Not found'),
    );
    expect(await ApiSensorRepository(client).fetchSensors(), isEmpty);
    expect(client.sensorRequests, 1);
    expect(client.serialRequests, 0);
  });

  test('accepts an empty list', () async {
    final repository = ApiSensorRepository(ResponseApiClient(
      const ApiResponse(statusCode: 200, body: '{"sensors":[]}'),
    ));
    expect(await repository.fetchSensors(), isEmpty);
  });

  final invalidResponses = <String, String>{
    'malformed JSON': 'not JSON',
    'missing list': '{}',
    'non-object body': '[]',
    'non-list sensors': '{"sensors":{}}',
    'non-object sensor': '{"sensors":[null]}',
    'duplicate IDs': jsonEncode({
      'sensors': [sensorJson('A'), sensorJson('A')]
    }),
    'blank ID': jsonEncode({
      'sensors': [sensorJson(' ')]
    }),
    'invalid reading': jsonEncode({
      'sensors': [
        {...sensorJson('A'), 'pressure': '2.4'}
      ]
    }),
    'negative pressure': jsonEncode({
      'sensors': [
        {...sensorJson('A'), 'pressure': -1}
      ]
    }),
    'invalid battery': jsonEncode({
      'sensors': [
        {...sensorJson('A'), 'batteryLevel': 101}
      ]
    }),
  };
  for (final entry in invalidResponses.entries) {
    test('rejects ${entry.key} with a controlled error', () async {
      final repository = ApiSensorRepository(ResponseApiClient(
        ApiResponse(statusCode: 200, body: entry.value),
      ));
      await expectLater(
          repository.fetchSensors(),
          throwsA(
            isA<SensorLookupException>().having(
                (e) => e.message, 'message', 'Invalid sensor response.'),
          ));
    });
  }

  test('maps non-success status to a service error', () async {
    final repository = ApiSensorRepository(ResponseApiClient(
      const ApiResponse(statusCode: 503, body: '{}'),
    ));
    await expectLater(
        repository.fetchSensors(), throwsA(isA<SensorLookupException>()));
  });

  test('maps connection failure to a service error', () async {
    final repository = ApiSensorRepository(ResponseApiClient(
      const ApiResponse(statusCode: 200, body: '{}'),
      failConnection: true,
    ));
    await expectLater(
        repository.fetchSensors(), throwsA(isA<SensorLookupException>()));
  });
}
