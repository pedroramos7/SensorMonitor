import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sensor_monitor/domain/repositories/sensor_repository.dart';
import 'package:sensor_monitor/domain/repositories/serial_repository.dart';
import 'package:sensor_monitor/presentation/controllers/monitor_controller.dart';
import 'package:sensor_monitor/presentation/monitor_page.dart';

class SensorApp extends StatelessWidget {
  const SensorApp({super.key, required this.sensors, required this.serials});
  final SensorRepository sensors;
  final SerialRepository serials;
  @override
  Widget build(BuildContext context) => Provider<SerialRepository>.value(
        value: serials,
        child: ChangeNotifierProvider(
          create: (_) => MonitorController(sensors)..simulateUpdate(),
          child: MaterialApp(
            title: 'Sensor Studio',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              scaffoldBackgroundColor: const Color(0xFFF5F4EF),
              colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFFB94B19),
                  primary: const Color(0xFFB94B19),
                  surface: Colors.white),
              textTheme: const TextTheme(
                headlineLarge: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.5,
                    color: Color(0xFF202C29)),
              ),
            ),
            home: const MonitorPage(),
          ),
        ),
      );
}
