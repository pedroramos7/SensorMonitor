import 'dart:async';
import 'package:sensor_monitor/domain/models/sensor.dart';
import 'package:sensor_monitor/domain/repositories/sensor_repository.dart';

class ControlledSensorRepository implements SensorRepository {
  final requests = <Completer<List<Sensor>>>[];
  @override
  Future<List<Sensor>> fetchSensors() {
    final request = Completer<List<Sensor>>();
    requests.add(request);
    return request.future;
  }
}
