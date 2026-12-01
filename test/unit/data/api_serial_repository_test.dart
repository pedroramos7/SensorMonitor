import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_monitor/data/api/api_client.dart';
import 'package:sensor_monitor/data/repositories/api_serial_repository.dart';
import 'package:sensor_monitor/domain/exceptions/serial_lookup_exception.dart';
import '../../fakes/response_api_client.dart';

Matcher lookupError(String message) => isA<SerialLookupException>()
    .having((error) => error.message, 'message', message);

void main() {
  for (final body in [
    '{invalid json',
    '[]',
    'null',
    '{"sensorId":"SENSOR_001","serialNumber":123}',
    '{"sensorId":1,"serialNumber":"SN-2026-0001"}',
  ]) {
    test('repository maps invalid JSON payload to domain error: $body',
        () async {
      final repository = ApiSerialRepository(ResponseApiClient(
        ApiResponse(statusCode: 200, body: body),
      ));
      await expectLater(repository.getSerialNumber('SENSOR_001'),
          throwsA(lookupError('Invalid serial response.')));
    });
  }

  for (final status in [401, 500, 503]) {
    test('repository maps status $status before parsing success payload',
        () async {
      final repository = ApiSerialRepository(ResponseApiClient(
        ApiResponse(statusCode: status, body: '{"error":"Backend detail"}'),
      ));
      await expectLater(repository.getSerialNumber('SENSOR_001'),
          throwsA(lookupError('Serial service unavailable. Try again.')));
    });
  }

  test('repository maps connection failure into domain error', () async {
    final repository = ApiSerialRepository(ResponseApiClient(
      const ApiResponse(statusCode: 200, body: '{}'),
      failConnection: true,
    ));
    await expectLater(repository.getSerialNumber('SENSOR_001'),
        throwsA(lookupError('Serial service unavailable. Try again.')));
  });

  test('repository forwards the sensor ID and maps JSON to a serial string',
      () async {
    const id = 'sensor /?';
    final client = ResponseApiClient(ApiResponse(
      statusCode: 200,
      body: jsonEncode({'sensorId': id, 'serialNumber': 'SN-TEST'}),
    ));
    expect(await ApiSerialRepository(client).getSerialNumber(id), 'SN-TEST');
    expect(client.requestedSensorId, id);
    expect(client.serialRequests, 1);
    expect(client.sensorRequests, 0);
  });
  for (final payload in [
    {'sensorId': 'SENSOR_002', 'serialNumber': 'OTHER-SENSOR'},
    {'sensorId': 'SENSOR_001'},
    {'sensorId': 'SENSOR_001', 'serialNumber': '  '},
  ]) {
    test(
        'repository validates response association and required fields: $payload',
        () async {
      final repository = ApiSerialRepository(ResponseApiClient(
          ApiResponse(statusCode: 200, body: jsonEncode(payload))));
      await expectLater(
          repository.getSerialNumber('SENSOR_001'),
          throwsA(isA<SerialLookupException>().having((error) => error.message,
              'message', 'Invalid serial response.')));
    });
  }

  test('repository translates 404 into sensor-not-found domain error',
      () async {
    final repository = ApiSerialRepository(ResponseApiClient(
        const ApiResponse(statusCode: 404, body: '{"error":"Not found"}')));
    await expectLater(
        repository.getSerialNumber('UNKNOWN'),
        throwsA(isA<SerialLookupException>()
            .having((error) => error.message, 'message', 'Sensor not found.')));
  });
}
