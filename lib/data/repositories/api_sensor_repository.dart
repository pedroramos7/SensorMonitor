import 'dart:convert';
import '../../domain/exceptions/sensor_lookup_exception.dart';
import '../../domain/models/sensor.dart';
import '../../domain/repositories/sensor_repository.dart';
import '../api/api_client.dart';
import '../models/sensor_response.dart';

class ApiSensorRepository implements SensorRepository {
  ApiSensorRepository(this.client);
  final ApiClient client;

  @override
  Future<List<Sensor>> fetchSensors() async {
    try {
      final response = await client.getSensors();
      if (response.statusCode == 404) return const [];
      if (response.statusCode != 200) {
        throw const SensorLookupException('Sensor service unavailable.');
      }
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic> || json['sensors'] is! List) {
        throw const FormatException('Expected a sensor list.');
      }
      final ids = <String>{};
      return (json['sensors'] as List).map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Expected a sensor object.');
        }
        final sensor = SensorResponse.fromJson(item).toDomain();
        if (!ids.add(sensor.id)) {
          throw const FormatException('Duplicate sensor ID.');
        }
        return sensor;
      }).toList();
    } on FormatException {
      throw const SensorLookupException('Invalid sensor response.');
    } on ApiClientException {
      throw const SensorLookupException('Sensor service unavailable.');
    }
  }
}
