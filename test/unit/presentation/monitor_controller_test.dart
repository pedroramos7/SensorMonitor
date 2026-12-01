import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_monitor/domain/models/sensor.dart';
import 'package:sensor_monitor/presentation/controllers/monitor_controller.dart';
import '../../fakes/controlled_sensor_repository.dart';
import '../../fixtures/sensor_fixtures.dart';

Future<void> loadSensors(
  MonitorController controller,
  ControlledSensorRepository repository,
  List<Sensor> sensors,
) async {
  final pending = controller.simulateUpdate();
  repository.requests.last.complete(sensors);
  await pending;
}

void main() {
  test(
      'starts initial, then emits loading and empty for a completed empty response',
      () async {
    final repository = ControlledSensorRepository();
    final controller = MonitorController(repository);
    addTearDown(controller.dispose);
    expect(controller.state, isA<MonitorInitial>());
    final states = <MonitorState>[];
    controller.addListener(() => states.add(controller.state));
    final pending = controller.simulateUpdate();
    expect(controller.state, isA<MonitorLoading>());
    repository.requests.single.complete([]);
    await pending;
    expect(states.map((state) => state.runtimeType),
        [MonitorLoading, MonitorEmpty]);
    expect(controller.state.sensors, isEmpty);
  });

  test('empty refresh removes previous sensors and a later refresh can recover',
      () async {
    final repository = ControlledSensorRepository();
    final controller = MonitorController(repository);
    addTearDown(controller.dispose);
    await loadSensors(controller, repository, SensorFixtures.initial);
    final previousState = controller.state;
    final pending = controller.simulateUpdate();
    expect(controller.state.sensors, SensorFixtures.initial);
    repository.requests.single.complete([]);
    await pending;
    expect(controller.state, isA<MonitorEmpty>());
    expect(controller.state.sensors, isEmpty);
    expect(previousState.sensors, SensorFixtures.initial);
    final retry = controller.simulateUpdate();
    expect(controller.state, isA<MonitorLoading>());
    repository.requests.last.complete(SensorFixtures.updated);
    await retry;
    expect(controller.state, isA<MonitorSuccess>());
    expect(controller.state.sensors, SensorFixtures.updated);
  });

  test(
      'monitor notifies loading then success, preserving immutable old readings',
      () async {
    final repository = ControlledSensorRepository();
    final controller = MonitorController(repository);
    addTearDown(controller.dispose);
    await loadSensors(controller, repository, SensorFixtures.initial);
    final previousState = controller.state;
    final original = previousState.sensors;
    expect(() => original.clear(), throwsUnsupportedError);
    final states = <MonitorState>[];
    controller.addListener(() => states.add(controller.state));
    final future = controller.simulateUpdate();
    expect(controller.state, isA<MonitorLoading>());
    expect(controller.state.sensors, original);
    repository.requests.single.complete(SensorFixtures.updated);
    await future;
    expect(states.map((state) => state.runtimeType),
        [MonitorLoading, MonitorSuccess]);
    expect(controller.state.sensors, SensorFixtures.updated);
    expect(previousState.sensors, SensorFixtures.initial);
    expect(states.first.sensors, SensorFixtures.initial);
  });

  test('duplicate monitor refreshes start one request', () async {
    final repository = ControlledSensorRepository();
    final controller = MonitorController(repository);
    addTearDown(controller.dispose);
    final pending = controller.simulateUpdate();
    await controller.simulateUpdate();
    expect(repository.requests.length, 1);
    repository.requests.single.complete(SensorFixtures.initial);
    await pending;
  });

  test('monitor failure retains data and retry can recover', () async {
    final repository = ControlledSensorRepository();
    final controller = MonitorController(repository);
    addTearDown(controller.dispose);
    await loadSensors(controller, repository, SensorFixtures.initial);
    final original = controller.state.sensors;
    final first = controller.simulateUpdate();
    repository.requests[0].completeError(StateError('BLE unavailable'));
    await first;
    expect(controller.state, isA<MonitorFailure>());
    expect(controller.state.sensors, original);
    final retry = controller.simulateUpdate();
    repository.requests[1].complete(SensorFixtures.updated);
    await retry;
    expect(controller.state, isA<MonitorSuccess>());
    expect(controller.state.sensors, SensorFixtures.updated);
  });

  test('monitor completion after disposal does not notify', () async {
    final repository = ControlledSensorRepository();
    final controller = MonitorController(repository);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final pending = controller.simulateUpdate();
    controller.dispose();
    repository.requests.single.complete(SensorFixtures.initial);
    await pending;
    expect(notifications, 1);
  });
}
