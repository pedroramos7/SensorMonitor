import 'dart:convert';
import '../../domain/repositories/serial_repository.dart';
import '../../domain/exceptions/serial_lookup_exception.dart';
import '../api/api_client.dart';
import '../models/serial_number_response.dart';

class ApiSerialRepository implements SerialRepository {
  ApiSerialRepository(this.client);
  final ApiClient client;

  @override
  Future<String> getSerialNumber(String sensorId) async {
    try {
      final response = await client.getSerialNumber(sensorId);
      if (response.statusCode == 404) {
        throw const SerialLookupException('Sensor not found.');
      }
      if (response.statusCode != 200) {
        throw const SerialLookupException(
            'Serial service unavailable. Try again.');
      }
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object.');
      }
      final dto = SerialNumberResponse.fromJson(json);
      if (dto.sensorId != sensorId) {
        throw const SerialLookupException('Invalid serial response.');
      }
      return dto.serialNumber;
    } on FormatException {
      throw const SerialLookupException('Invalid serial response.');
    } on ApiClientException {
      throw const SerialLookupException(
          'Serial service unavailable. Try again.');
    }
  }
}
