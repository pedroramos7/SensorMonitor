import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sensor_monitor/domain/exceptions/serial_lookup_exception.dart';
import 'package:sensor_monitor/presentation/controllers/serial_controller.dart';
import 'package:sensor_monitor/presentation/widgets/sensor_serial_number.dart';
import 'package:sensor_monitor/presentation/widgets/skeleton_box.dart';
import '../fakes/controlled_serial_repository.dart';

Widget serialApp(ControlledSerialRepository repository) => MaterialApp(
        home: Scaffold(
      body: SizedBox(
          width: 250,
          child: ChangeNotifierProvider(
              create: (_) => SerialController(
                  sensorId: 'SENSOR_001', repository: repository)
                ..load(),
              child: const SensorSerialNumber())),
    ));

void main() {
  testWidgets('skeleton is replaced by the selectable serial', (tester) async {
    final repository = ControlledSerialRepository();
    await tester.pumpWidget(serialApp(repository));
    expect(find.byType(SkeletonBox), findsOneWidget);
    repository.succeed('SENSOR_001', 'SN-TEST');
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonBox), findsNothing);
    expect(find.text('SN-TEST'), findsOneWidget);
  });

  testWidgets('known error offers retry, then loading and success',
      (tester) async {
    final repository = ControlledSerialRepository();
    await tester.pumpWidget(serialApp(repository));
    repository.fail(
        'SENSOR_001', const SerialLookupException('Sensor not found.'));
    await tester.pumpAndSettle();
    expect(find.text('Sensor not found.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.byType(SkeletonBox), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    repository.succeed('SENSOR_001', 'SN-TEST');
    await tester.pumpAndSettle();
    expect(find.text('SN-TEST'), findsOneWidget);
    expect(repository.callsFor('SENSOR_001'), 2);
  });

  testWidgets(
      'unexpected error shows a generic message without technical details',
      (tester) async {
    final repository = ControlledSerialRepository();
    await tester.pumpWidget(serialApp(repository));
    repository.fail('SENSOR_001', StateError('Private transport detail'));
    await tester.pumpAndSettle();
    expect(
        find.text('Unable to load serial number. Try again.'), findsOneWidget);
    expect(find.textContaining('Private transport detail'), findsNothing);
  });
}
