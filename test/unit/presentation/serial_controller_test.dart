import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_monitor/presentation/controllers/serial_controller.dart';
import 'package:sensor_monitor/domain/exceptions/serial_lookup_exception.dart';
import '../../fakes/controlled_serial_repository.dart';

void main() {
  test(
      'serial controller emits loading and success and retains successful metadata',
      () async {
    final repository = ControlledSerialRepository();
    final controller =
        SerialController(sensorId: 'SENSOR_001', repository: repository);
    addTearDown(controller.dispose);
    final states = <SerialState>[];
    controller.addListener(() => states.add(controller.state));
    final pending = controller.load();
    await controller.load();
    expect(repository.requests['SENSOR_001']!.length, 1);
    repository.requests['SENSOR_001']!.single.complete('SN-2026-0001');
    await pending;
    await controller.load();
    expect(
        states, [const SerialLoading(), const SerialSuccess('SN-2026-0001')]);
    expect(repository.requests['SENSOR_001']!.length, 1);
  });

  test('known failure emits loading/error and retry emits loading/new serial',
      () async {
    final repository = ControlledSerialRepository();
    final controller =
        SerialController(sensorId: 'SENSOR_003', repository: repository);
    addTearDown(controller.dispose);
    final states = <SerialState>[];
    controller.addListener(() => states.add(controller.state));
    final first = controller.load();
    repository.fail(
        'SENSOR_003', const SerialLookupException('Service unavailable.'));
    await first;
    final retry = controller.load();
    repository.succeed('SENSOR_003', 'SN-2026-0003');
    await retry;
    expect(states, [
      const SerialLoading(),
      const SerialFailure('Service unavailable.'),
      const SerialLoading(),
      const SerialSuccess('SN-2026-0003')
    ]);
    expect(repository.callsFor('SENSOR_003'), 2);
  });

  test('each serial controller loads independently', () async {
    final repository = ControlledSerialRepository();
    final first =
        SerialController(sensorId: 'SENSOR_001', repository: repository);
    final second =
        SerialController(sensorId: 'SENSOR_002', repository: repository);
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    final a = first.load();
    final b = second.load();
    repository.requests['SENSOR_002']!.single.complete('SN-2');
    await b;
    expect(first.state, const SerialLoading());
    expect(second.state, const SerialSuccess('SN-2'));
    repository.requests['SENSOR_001']!.single.complete('SN-1');
    await a;
  });

  test('serial completion after disposal is ignored', () async {
    final repository = ControlledSerialRepository();
    final controller =
        SerialController(sensorId: 'SENSOR_001', repository: repository);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final pending = controller.load();
    controller.dispose();
    repository.requests['SENSOR_001']!.single.complete('SN-1');
    await pending;
    expect(notifications, 1);
  });

  test('unexpected serial error is shown as safe generic failure', () async {
    final repository = ControlledSerialRepository();
    final controller =
        SerialController(sensorId: 'SENSOR_001', repository: repository);
    addTearDown(controller.dispose);
    final pending = controller.load();
    repository.requests['SENSOR_001']!.single
        .completeError(StateError('Internal detail'));
    await pending;
    expect(controller.state,
        const SerialFailure('Unable to load serial number. Try again.'));
  });
}
