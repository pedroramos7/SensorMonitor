import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sensor_monitor/domain/repositories/serial_repository.dart';
import 'package:sensor_monitor/presentation/controllers/monitor_controller.dart';
import 'package:sensor_monitor/presentation/controllers/serial_controller.dart';
import 'package:sensor_monitor/presentation/widgets/sensor_card.dart';
import 'package:sensor_monitor/presentation/widgets/skeleton_box.dart';
import 'package:sensor_monitor/presentation/widgets/sensor_serial_number.dart';

class MonitorPage extends StatefulWidget {
  const MonitorPage({super.key});
  @override
  State<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends State<MonitorPage> {
  late final MonitorController _monitor;

  @override
  void initState() {
    super.initState();
    _monitor = context.read<MonitorController>();
    _monitor.addListener(_onMonitorChanged);
  }

  void _onMonitorChanged() {
    final state = _monitor.state;
    if (state is! MonitorFailure) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_monitor.state, state)) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(state.message)));
    });
  }

  @override
  void dispose() {
    _monitor.removeListener(_onMonitorChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
          child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(children: [
                Icon(
                  Icons.sensors,
                  color: Color(0xFFB94B19),
                  size: 30,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'SENSOR STUDIO',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                      fontSize: 14,
                    ),
                  ),
                ),
                Chip(
                  label: Text('DEMO'),
                  avatar: Icon(
                    Icons.science_outlined,
                    size: 16,
                  ),
                ),
              ]),
              const SizedBox(height: 36),
              Text(
                'Every reading.\nOne clear view.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 12),
              const Text(
                'Your tire sensors, at a glance. Simulate a frame to see fresh readings.',
                style: TextStyle(
                  color: Color(0xFF58655F),
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                    color: const Color(0xFF202F29),
                    borderRadius: BorderRadius.circular(20)),
                child: Wrap(
                  spacing: 32,
                  runSpacing: 16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Consumer<MonitorController>(
                      builder: (context, controller, child) => _Summary(
                        value: controller.state.sensors.length
                            .toString()
                            .padLeft(2, '0'),
                        label: 'Sensors connected',
                        isLoading: controller.state is MonitorInitial ||
                            controller.state is MonitorLoading,
                      ),
                    ),
                    const _Summary(
                      value: 'BLE',
                      label: 'Simulated connection',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Sensor overview',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF202F29),
                ),
              ),
              const SizedBox(height: 4),
              const Text('Live readings from each sensor',
                  style: TextStyle(color: Color(0xFF58655F))),
              const SizedBox(height: 18),
              Consumer<MonitorController>(
                builder: (context, controller, child) {
                  final state = controller.state;
                  if (state is MonitorEmpty) {
                    return const _MonitorMessage(message: 'No sensors found.');
                  }
                  if (state is MonitorFailure && state.sensors.isEmpty) {
                    return _MonitorMessage(message: state.message);
                  }
                  final isInitialLoading = state is MonitorInitial ||
                      (state is MonitorLoading && state.sensors.isEmpty);
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 680 ? 2 : 1;
                      final width =
                          (constraints.maxWidth - (columns - 1) * 16) / columns;
                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          if (isInitialLoading)
                            for (var index = 0; index < 4; index++)
                              SizedBox(
                                key: ValueKey('loading-$index'),
                                width: width,
                                child: const SensorCard.loading(),
                              ),
                          for (final sensor in state.sensors)
                            SizedBox(
                              key: ValueKey(sensor.id),
                              width: width,
                              child: ChangeNotifierProvider(
                                create: (context) => SerialController(
                                  sensorId: sensor.id,
                                  repository: context.read<SerialRepository>(),
                                )..load(),
                                child: SensorCard(
                                  sensor: sensor,
                                  isLoading: state is MonitorLoading,
                                  serialNumber: const SensorSerialNumber(),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 20),
              const Text('Serial numbers load independently for each sensor.',
                  style: TextStyle(
                      color: Color(0xFF58655F), fontSize: 12, height: 1.5)),
              const SizedBox(height: 24),
            ],
          ),
        )),
      )),
      bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: SizedBox(
                      width: double.infinity,
                      child: Consumer<MonitorController>(
                          builder: (context, controller, child) =>
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.all(18)),
                                onPressed: controller.state is MonitorLoading
                                    ? null
                                    : () => context
                                        .read<MonitorController>()
                                        .simulateUpdate(),
                                icon: const Icon(Icons.sync),
                                label: Text(controller.state is MonitorLoading
                                    ? 'Updating sensors…'
                                    : 'Simulate Sensor Update'),
                              ))),
                )),
          )),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(
      {required this.value, required this.label, this.isLoading = false});
  final bool isLoading;
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SkeletonPlaceholder(
          isLoading: isLoading,
          label: 'Loading sensor count',
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              color: Color(0xFFE9F3D6),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(label,
            style: const TextStyle(
              color: Color(0xFFCCD7CF),
              fontSize: 12,
            )),
      ]);
}

class _MonitorMessage extends StatelessWidget {
  const _MonitorMessage({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(child: Text(message)),
      );
}
