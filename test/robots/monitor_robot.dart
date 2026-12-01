import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_monitor/app.dart';
import 'package:sensor_monitor/domain/models/sensor.dart';
import 'package:sensor_monitor/domain/repositories/sensor_repository.dart';
import 'package:sensor_monitor/domain/repositories/serial_repository.dart';
import 'package:sensor_monitor/presentation/widgets/sensor_card.dart';
import 'package:sensor_monitor/presentation/widgets/skeleton_box.dart';

class MonitorRobot {
  MonitorRobot(this.tester);
  final WidgetTester tester;

  Future<void> start(
      {required SensorRepository sensors,
      required SerialRepository serials,
      double width = 1200,
      double height = 1600,
      double textScale = 1}) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(SensorApp(sensors: sensors, serials: serials));
  }

  Finder card(String id) =>
      find.ancestor(of: find.text(id), matching: find.byType(SensorCard));
  Finder skeletons(String label, {String? sensorId}) {
    final matches = find.byWidgetPredicate(
        (widget) => widget is SkeletonBox && widget.label == label);
    return sensorId == null
        ? matches
        : find.descendant(of: card(sensorId), matching: matches);
  }

  void expectReadings(List<Sensor> sensors) {
    for (final sensor in sensors) {
      final scope = card(sensor.id);
      expect(
          find.descendant(
              of: scope,
              matching: find.text('${sensor.pressure.toStringAsFixed(2)} bar',
                  findRichText: true)),
          findsOneWidget);
      expect(
          find.descendant(
              of: scope,
              matching: find.text('${sensor.temperature.toStringAsFixed(1)} °C',
                  findRichText: true)),
          findsOneWidget);
      expect(
          find.descendant(
              of: scope, matching: find.textContaining('${sensor.rssi} dBm')),
          findsOneWidget);
      expect(
          find.descendant(
              of: scope,
              matching: find.textContaining('${sensor.batteryLevel}%')),
          findsOneWidget);
    }
  }

  void expectReadingsLoading(int count) {
    for (final label in [
      'Loading Pressure',
      'Loading Temperature',
      'Loading signal strength',
      'Loading battery level'
    ]) {
      expect(skeletons(label), findsNWidgets(count));
    }
  }

  void expectFullLoading(int count) {
    expectReadingsLoading(count);
    for (final label in [
      'Loading sensor ID',
      'Loading connection status',
      'Loading serial number',
    ]) {
      expect(skeletons(label), findsNWidgets(count));
    }
    expect(skeletons('Loading sensor count'), findsOneWidget);
  }

  void expectSerial(String id, String serial) => expect(
      find.descendant(of: card(id), matching: find.text(serial)),
      findsOneWidget);
  void expectSerialLoading(String id) =>
      expect(skeletons('Loading serial number', sensorId: id), findsOneWidget);
  void expectSerialError(String id, String message) => expect(
      find.descendant(of: card(id), matching: find.text(message)),
      findsOneWidget);
  void expectRefreshEnabled(bool enabled) => expect(
      tester
              .widget<FilledButton>(
                  find.byWidgetPredicate((widget) => widget is FilledButton))
              .onPressed !=
          null,
      enabled);

  Future<void> refresh() async {
    await tester.tap(find.text('Simulate Sensor Update'));
    await tester.pump();
  }

  Future<void> retrySerial(String id) async {
    final button = find.descendant(of: card(id), matching: find.text('Retry'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
  }

  void expectNoLayoutErrors() => expect(tester.takeException(), isNull);
}
