import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_monitor/domain/models/sensor.dart';
import 'package:sensor_monitor/presentation/widgets/sensor_card.dart';
import 'package:sensor_monitor/presentation/widgets/skeleton_box.dart';
import '../fixtures/sensor_fixtures.dart';

Widget cardApp(Sensor sensor, {bool loading = false, double width = 272}) =>
    MaterialApp(
      home: Scaffold(
          body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                  width: width,
                  child: SensorCard(
                      sensor: sensor,
                      isLoading: loading,
                      serialNumber: const Text('SN-TEST'))))),
    );

void main() {
  testWidgets(
      'renders readings and units without any state-management provider',
      (tester) async {
    await tester.pumpWidget(cardApp(SensorFixtures.initial.first));
    expect(find.text('2.40 bar', findRichText: true), findsOneWidget);
    expect(find.text('28.0 °C', findRichText: true), findsOneWidget);
    expect(find.text('-55 dBm'), findsOneWidget);
    expect(find.text('96%'), findsOneWidget);
    expect(find.text('SN-TEST'), findsOneWidget);
  });

  testWidgets(
      'initial loading card reuses the layout without a sensor or providers',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SizedBox(width: 272, child: SensorCard.loading())),
    ));
    expect(find.bySemanticsLabel('Loading sensor ID'), findsOneWidget);
    expect(find.bySemanticsLabel('Loading connection status'), findsOneWidget);
    expect(find.bySemanticsLabel('Loading Pressure'), findsOneWidget);
    expect(find.bySemanticsLabel('Loading serial number'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Simulated BLE sensor connected')),
        findsNothing);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets(
        'skeletons match ID and value bounds while labels stay visible at scale $scale',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Finder skeleton(String label) => find.byWidgetPredicate(
            (widget) => widget is SkeletonBox && widget.label == label,
          );
      Widget app(Widget card) => MaterialApp(
              home: Scaffold(
            body: SingleChildScrollView(
                child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 345, child: card),
            )),
          ));
      await tester.pumpWidget(app(const SensorCard.loading()));
      final idSize = tester.getSize(skeleton('Loading sensor ID'));
      final pressureSize = tester.getSize(skeleton('Loading Pressure'));
      final serialSize = tester.getSize(skeleton('Loading serial number'));
      final temperatureSize = tester.getSize(skeleton('Loading Temperature'));
      final labelPosition = tester.getTopLeft(find.text('Pressure'));
      expect(find.text('Pressure'), findsOneWidget);
      expect(find.text('Temperature'), findsOneWidget);
      await tester.pumpWidget(app(SensorCard(
        sensor: SensorFixtures.initial.first,
        serialNumber: const Text('SN-2026-0001',
            style: TextStyle(
                fontSize: 14, height: 1.4, fontWeight: FontWeight.w600)),
      )));
      await tester.pumpAndSettle();
      expect(idSize, tester.getSize(find.text('SENSOR_001')));
      expect(pressureSize,
          tester.getSize(find.text('2.40 bar', findRichText: true)));
      expect(temperatureSize,
          tester.getSize(find.text('28.0 °C', findRichText: true)));
      expect(tester.getTopLeft(find.text('Pressure')), labelPosition);
      expect(serialSize, tester.getSize(find.text('SN-2026-0001')));
      expect(tester.takeException(), isNull);
    });
  }

  for (final scale in [1.0, 1.3]) {
    testWidgets(
        'loading preserves card dimensions and serial position at text scale $scale',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(cardApp(SensorFixtures.initial.first));
      final before = tester.getSize(find.byType(SensorCard));
      final serialBefore = tester.getTopLeft(find.text('SN-TEST'));
      await tester
          .pumpWidget(cardApp(SensorFixtures.initial.first, loading: true));
      expect(tester.getSize(find.byType(SensorCard)), before);
      expect(find.text('SN-TEST'), findsNothing);
      final serialSkeleton = find.byWidgetPredicate((widget) =>
          widget is SkeletonBox && widget.label == 'Loading serial number');
      expect(tester.getTopLeft(serialSkeleton), serialBefore);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('refresh and initial cards expose the same loading sections',
      (tester) async {
    final semantics = tester.ensureSemantics();
    Future<void> expectLoadingSections(Widget card) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: SizedBox(width: 345, child: card))),
      ));
      for (final label in [
        'Loading sensor ID',
        'Loading connection status',
        'Loading Pressure',
        'Loading Temperature',
        'Loading signal strength',
        'Loading battery level',
        'Loading serial number',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
      expect(
          find.bySemanticsLabel(
              RegExp('SENSOR_001|SN-CACHED|Simulated BLE sensor connected')),
          findsNothing);
      expect(find.text('Pressure'), findsOneWidget);
      expect(find.text('Temperature'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await expectLoadingSections(const SensorCard.loading());
    await expectLoadingSections(SensorCard(
      sensor: SensorFixtures.initial.first,
      isLoading: true,
      serialNumber: const Text('SN-CACHED'),
    ));
    semantics.dispose();
  });

  testWidgets('loading announces placeholders instead of stale reading values',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester
        .pumpWidget(cardApp(SensorFixtures.initial.first, loading: true));
    expect(find.bySemanticsLabel('Loading Pressure'), findsOneWidget);
    expect(find.bySemanticsLabel('Loading signal strength'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'2\.40 bar')), findsNothing);
    semantics.dispose();
  });

  testWidgets(
      'completed refresh transitions from the previous value to the new value',
      (tester) async {
    await tester.pumpWidget(cardApp(SensorFixtures.initial.first));
    await tester
        .pumpWidget(cardApp(SensorFixtures.initial.first, loading: true));
    await tester.pumpWidget(cardApp(SensorFixtures.updated.first));
    expect(find.text('2.40 bar', findRichText: true), findsOneWidget);
    expect(find.text('2.61 bar', findRichText: true), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('2.40 bar', findRichText: true), findsNothing);
    expect(find.text('2.61 bar', findRichText: true), findsOneWidget);
  });
}
