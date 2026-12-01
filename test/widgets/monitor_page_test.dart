import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sensor_monitor/domain/models/sensor.dart';
import 'package:sensor_monitor/presentation/widgets/sensor_card.dart';
import 'package:sensor_monitor/domain/exceptions/serial_lookup_exception.dart';
import 'package:sensor_monitor/presentation/controllers/monitor_controller.dart';
import 'package:sensor_monitor/presentation/monitor_page.dart';
import '../fakes/controlled_sensor_repository.dart';
import '../fakes/controlled_serial_repository.dart';
import '../fixtures/sensor_fixtures.dart';
import '../robots/monitor_robot.dart';

void main() {
  late ControlledSensorRepository sensors;
  late ControlledSerialRepository serials;
  setUp(() {
    sensors = ControlledSensorRepository();
    serials = ControlledSerialRepository();
  });

  testWidgets('initial values render while each serial lookup has a skeleton',
      (tester) async {
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    robot.expectReadings(SensorFixtures.initial);
    for (final id in SensorFixtures.serials.keys) {
      robot.expectSerialLoading(id);
    }
    serials.completePending();
    await tester.pumpAndSettle();
    for (final entry in SensorFixtures.serials.entries) {
      robot.expectSerial(entry.key, entry.value);
    }
    robot.expectNoLayoutErrors();
  });

  testWidgets(
      'refresh shows full skeletons then restores cached serials with new readings',
      (tester) async {
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    serials.completePending();
    await tester.pumpAndSettle();
    await robot.refresh();
    robot.expectFullLoading(4);
    robot.expectRefreshEnabled(false);
    expect(sensors.requests.length, 1);
    for (final entry in SensorFixtures.serials.entries) {
      robot.expectSerialLoading(entry.key);
      expect(find.text(entry.value), findsNothing);
    }
    sensors.requests.single.complete(SensorFixtures.updated);
    await tester.pumpAndSettle();
    robot.expectReadings(SensorFixtures.updated);
    robot.expectReadingsLoading(0);
    robot.expectRefreshEnabled(true);
    for (final entry in SensorFixtures.serials.entries) {
      robot.expectSerial(entry.key, entry.value);
      expect(serials.callsFor(entry.key), 1);
    }
  });

  testWidgets(
      'serial completion and pending lookups remain independent during reading refresh',
      (tester) async {
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    serials.succeed('SENSOR_001', SensorFixtures.serials['SENSOR_001']!);
    await tester.pump();
    await robot.refresh();
    robot.expectFullLoading(4);
    robot.expectSerialLoading('SENSOR_001');
    serials.succeed('SENSOR_002', SensorFixtures.serials['SENSOR_002']!);
    await tester.pump();
    robot.expectSerialLoading('SENSOR_002');
    robot.expectSerialLoading('SENSOR_003');
    sensors.requests.single.complete(SensorFixtures.updated);
    await tester.pumpAndSettle();
    robot.expectReadings(SensorFixtures.updated);
    robot.expectSerial('SENSOR_001', SensorFixtures.serials['SENSOR_001']!);
    robot.expectSerial('SENSOR_002', SensorFixtures.serials['SENSOR_002']!);
    robot.expectSerialLoading('SENSOR_003');
    robot.expectSerialLoading('SENSOR_004');
    for (final id in SensorFixtures.serials.keys) {
      expect(serials.callsFor(id), 1);
    }
    serials.completePending();
    await tester.pumpAndSettle();
  });

  testWidgets('retry replaces only the failed serial field with a skeleton',
      (tester) async {
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    serials.fail(
        'SENSOR_003', const SerialLookupException('Service unavailable.'));
    serials.completePending();
    await tester.pumpAndSettle();
    robot.expectSerialError('SENSOR_003', 'Service unavailable.');
    await robot.retrySerial('SENSOR_003');
    robot.expectSerialLoading('SENSOR_003');
    robot.expectReadings(SensorFixtures.initial);
    robot.expectSerial('SENSOR_001', SensorFixtures.serials['SENSOR_001']!);
    serials.succeed('SENSOR_003', SensorFixtures.serials['SENSOR_003']!);
    await tester.pumpAndSettle();
    robot.expectSerial('SENSOR_003', SensorFixtures.serials['SENSOR_003']!);
    expect(serials.callsFor('SENSOR_003'), 2);
    expect(serials.callsFor('SENSOR_001'), 1);
  });

  testWidgets('failed refresh shows one snackbar and retains visible readings',
      (tester) async {
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    serials.completePending();
    await tester.pumpAndSettle();
    await robot.refresh();
    sensors.requests.single.completeError(StateError('BLE unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to refresh readings. Please try again.'),
        findsOneWidget);
    robot.expectReadings(SensorFixtures.initial);
    robot.expectRefreshEnabled(true);
  });

  testWidgets(
      'failure recovered before the next frame does not show a stale snackbar',
      (tester) async {
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    serials.completePending();
    await tester.pumpAndSettle();
    final controller =
        tester.element(find.byType(MonitorPage)).read<MonitorController>();
    final failed = controller.simulateUpdate();
    sensors.requests[0].completeError(StateError('BLE unavailable'));
    await failed;
    final recovered = controller.simulateUpdate();
    sensors.requests[1].complete(SensorFixtures.updated);
    await recovered;
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    robot.expectReadings(SensorFixtures.updated);
  });

  testWidgets('unmounting the page disposes providers with pending requests',
      (tester) async {
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    await robot.refresh();
    await tester.pumpWidget(const SizedBox.shrink());
    sensors.requests.single.completeError(StateError('Late response'));
    serials.completePending();
    await tester.pumpAndSettle();
    robot.expectNoLayoutErrors();
  });

  testWidgets(
      'adds, reorders, removes, and re-adds cards without reloading retained serials',
      (tester) async {
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    serials.completePending();
    await tester.pumpAndSettle();
    const added = Sensor(
        id: 'SENSOR_005',
        pressure: 2.8,
        temperature: 25.5,
        rssi: -60,
        batteryLevel: 80);
    await robot.refresh();
    sensors.requests.last.complete([added, ...SensorFixtures.updated.reversed]);
    await tester.pumpAndSettle();
    expect(find.byType(SensorCard), findsNWidgets(5));
    robot.expectSerialLoading(added.id);
    for (final entry in SensorFixtures.serials.entries) {
      robot.expectSerial(entry.key, entry.value);
      expect(serials.callsFor(entry.key), 1);
    }
    serials.succeed(added.id, 'SN-NEW');
    await tester.pumpAndSettle();
    robot.expectSerial(added.id, 'SN-NEW');
    robot.expectReadings([added, ...SensorFixtures.updated.reversed]);
    await robot.refresh();
    sensors.requests.last.complete([added, SensorFixtures.updated.first]);
    await tester.pumpAndSettle();
    expect(find.byType(SensorCard), findsNWidgets(2));
    expect(find.text('SENSOR_002'), findsNothing);
    await robot.refresh();
    sensors.requests.last.complete([added, ...SensorFixtures.updated]);
    await tester.pumpAndSettle();
    robot.expectSerial('SENSOR_001', SensorFixtures.serials['SENSOR_001']!);
    robot.expectSerial(added.id, 'SN-NEW');
    robot.expectSerialLoading('SENSOR_002');
    expect(serials.callsFor('SENSOR_001'), 1);
    expect(serials.callsFor('SENSOR_002'), 2);
    serials.completePending();
    await tester.pumpAndSettle();
    robot.expectNoLayoutErrors();
  });

  testWidgets('removes cards safely while their serial requests are pending',
      (tester) async {
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    await robot.refresh();
    sensors.requests.last.complete([]);
    await tester.pumpAndSettle();
    expect(find.byType(SensorCard), findsNothing);
    expect(find.text('No sensors found.'), findsOneWidget);
    expect(find.text('00'), findsOneWidget);
    serials.completePending();
    await tester.pumpAndSettle();
    robot.expectNoLayoutErrors();
    await robot.refresh();
    sensors.requests.last.complete(SensorFixtures.updated);
    await tester.pumpAndSettle();
    expect(find.byType(SensorCard), findsNWidgets(4));
    for (final id in SensorFixtures.serials.keys) {
      expect(serials.callsFor(id), 2);
    }
    serials.completePending();
    await tester.pumpAndSettle();
    robot.expectReadings(SensorFixtures.updated);
  });

  testWidgets(
      'initial request shows loading, can fail, and recovers through refresh',
      (tester) async {
    sensors = ControlledSensorRepository();
    final robot = MonitorRobot(tester);
    await robot.start(sensors: sensors, serials: serials);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    robot.expectReadingsLoading(4);
    expect(serials.requests, isEmpty);
    expect(find.text('No sensors found.'), findsNothing);
    robot.expectRefreshEnabled(false);
    expect(sensors.requests.length, 1);
    sensors.requests.single.completeError(StateError('Unavailable'));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Unable to refresh readings. Please try again.'),
        findsWidgets);
    robot.expectRefreshEnabled(true);
    await robot.refresh();
    sensors.requests.last.complete(SensorFixtures.initial);
    await tester.pumpAndSettle();
    robot.expectReadings(SensorFixtures.initial);
    serials.completePending();
    await tester.pumpAndSettle();
    robot.expectNoLayoutErrors();
  });

  for (final width in [320.0, 768.0]) {
    testWidgets(
        'initial skeletons reveal readings before independent serials at $width px',
        (tester) async {
      sensors = ControlledSensorRepository();
      final robot = MonitorRobot(tester);
      await robot.start(
          sensors: sensors, serials: serials, width: width, textScale: 1.3);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(SensorCard), findsNWidgets(4));
      robot.expectFullLoading(4);
      expect(robot.skeletons('Loading sensor ID'), findsNWidgets(4));
      expect(robot.skeletons('Loading serial number'), findsNWidgets(4));
      expect(robot.skeletons('Loading sensor count'), findsOneWidget);
      expect(serials.requests, isEmpty);
      robot.expectNoLayoutErrors();
      final response = SensorFixtures.initial.take(2).toList();
      sensors.requests.single.complete(response);
      await tester.pump();
      final controller =
          tester.element(find.byType(MonitorPage)).read<MonitorController>();
      expect(controller.state, isA<MonitorSuccess>());
      expect(find.byType(SensorCard), findsNWidgets(2));
      robot.expectReadings(response);
      robot.expectReadingsLoading(0);
      expect(robot.skeletons('Loading sensor ID'), findsNothing);
      expect(robot.skeletons('Loading serial number'), findsNWidgets(2));
      for (final sensor in response) {
        expect(serials.callsFor(sensor.id), 1);
      }
      serials.succeed(
          response.first.id, SensorFixtures.serials[response.first.id]!);
      await tester.pump();
      robot.expectSerial(
          response.first.id, SensorFixtures.serials[response.first.id]!);
      robot.expectSerialLoading(response.last.id);
      robot.expectReadings(response);
      serials.completePending();
      await tester.pumpAndSettle();
      expect(robot.skeletons('Loading serial number'), findsNothing);
      robot.expectNoLayoutErrors();
    });
  }

  for (final width in [320.0, 390.0, 768.0, 1440.0]) {
    testWidgets(
        'layout fits $width px with enlarged text through loading and success',
        (tester) async {
      final robot = MonitorRobot(tester);
      await robot.start(
          sensors: sensors, serials: serials, width: width, textScale: 1.3);
      robot.expectNoLayoutErrors();
      serials.completePending();
      await tester.pumpAndSettle();
      await robot.refresh();
      robot.expectNoLayoutErrors();
      sensors.requests.single.complete(SensorFixtures.updated);
      await tester.pumpAndSettle();
      await tester.drag(
          find.byType(SingleChildScrollView), const Offset(0, -1800));
      await tester.pumpAndSettle();
      robot.expectNoLayoutErrors();
    });
  }
}
