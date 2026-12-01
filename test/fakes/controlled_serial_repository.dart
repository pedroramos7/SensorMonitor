import 'dart:async';
import 'package:sensor_monitor/domain/repositories/serial_repository.dart';
import '../fixtures/sensor_fixtures.dart';

class ControlledSerialRepository implements SerialRepository {
  final requests = <String, List<Completer<String>>>{};
  int callsFor(String id) => requests[id]?.length ?? 0;
  @override
  Future<String> getSerialNumber(String id) {
    final request = Completer<String>();
    requests.putIfAbsent(id, () => []).add(request);
    return request.future;
  }

  void succeed(String id, String serial) => requests[id]!.last.complete(serial);
  void fail(String id, Object error) => requests[id]!.last.completeError(error);
  void completePending() {
    for (final entry in requests.entries) {
      for (final request in entry.value) {
        if (!request.isCompleted) {
          request.complete(SensorFixtures.serials[entry.key]!);
        }
      }
    }
  }
}
