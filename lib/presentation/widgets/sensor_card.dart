import 'package:flutter/material.dart';
import 'package:sensor_monitor/domain/models/sensor.dart';
import 'skeleton_box.dart';

class SensorCard extends StatelessWidget {
  const SensorCard(
      {super.key,
      required Sensor sensor,
      this.isLoading = false,
      required Widget serialNumber})
      : _sensor = sensor,
        _serialNumber = serialNumber;

  const SensorCard.loading({super.key})
      : _sensor = null,
        isLoading = true,
        _serialNumber = null;

  final Sensor? _sensor;
  final bool isLoading;
  final Widget? _serialNumber;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE3E6DE)),
            borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            children: [
              Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF5F4EF),
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.tire_repair, size: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: SkeletonPlaceholder(
                  isLoading: isLoading,
                  label: 'Loading sensor ID',
                  child: Text(
                    _sensor?.id ?? 'SENSOR_000',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .4,
                    ),
                  ),
                ),
              ),
              SkeletonPlaceholder(
                isLoading: isLoading,
                label: 'Loading connection status',
                child: const Tooltip(
                  message: 'Simulated BLE sensor connected',
                  child: Icon(
                    Icons.circle,
                    color: Color(0xFF397C54),
                    size: 9,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 32, runSpacing: 16, children: [
              _Reading(
                isLoading: isLoading,
                value: _sensor?.pressure.toStringAsFixed(2) ?? '0.00',
                unit: 'bar',
                label: 'Pressure',
              ),
              _Reading(
                isLoading: isLoading,
                value: _sensor?.temperature.toStringAsFixed(1) ?? '00.0',
                unit: '°C',
                label: 'Temperature',
              ),
            ]),
            const SizedBox(height: 18),
            Wrap(spacing: 10, runSpacing: 8, children: [
              _Badge(
                  isLoading: isLoading,
                  loadingLabel: 'Loading signal strength',
                  icon: Icons.network_cell,
                  text:
                      '${_sensor?.rssi ?? -55} dBm${_sensor?.weakSignal == true ? ' · Weak' : ''}',
                  warning: _sensor?.weakSignal ?? false),
              _Badge(
                  isLoading: isLoading,
                  loadingLabel: 'Loading battery level',
                  icon: Icons.battery_std,
                  text:
                      '${_sensor?.batteryLevel ?? 99}%${_sensor?.lowBattery == true ? ' · Low battery' : ''}',
                  warning: _sensor?.lowBattery ?? false),
            ]),
          ]),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0xFFE3E6DE)),
          ),
          const Text('SERIAL NUMBER',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: Color(0xFF58655F),
              )),
          const SizedBox(height: 6),
          isLoading || _serialNumber == null
              ? SkeletonBox.serialNumber(context)
              : _serialNumber,
        ]),
      );
}

class _Reading extends StatelessWidget {
  const _Reading(
      {required this.value,
      required this.unit,
      required this.label,
      required this.isLoading});
  final String value, unit, label;
  final bool isLoading;
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SkeletonPlaceholder(
        isLoading: isLoading,
        label: 'Loading $label',
        child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text.rich(
                key: ValueKey(value),
                TextSpan(children: [
                  TextSpan(
                    text: value,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1,
                      color: Color(0xFF202F29),
                    ),
                  ),
                  TextSpan(
                      text: ' $unit',
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFF58655F))),
                ]))),
      ),
      Text(label,
          style: const TextStyle(color: Color(0xFF58655F), fontSize: 12)),
    ]);
  }
}

class _Badge extends StatelessWidget {
  const _Badge(
      {required this.icon,
      required this.text,
      required this.warning,
      required this.loadingLabel,
      required this.isLoading});
  final IconData icon;
  final String text;
  final bool warning;
  final String loadingLabel;
  final bool isLoading;
  @override
  Widget build(BuildContext context) {
    return SkeletonPlaceholder(
      isLoading: isLoading,
      label: loadingLabel,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
            color: warning ? const Color(0xFFFFEDDA) : const Color(0xFFF2F5EE),
            borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(
            icon,
            size: 14,
            color: warning ? const Color(0xFF964113) : const Color(0xFF476044),
          ),
          const SizedBox(width: 5),
          Flexible(
              child: Text(text,
                  style: TextStyle(
                    fontSize: 12,
                    color: warning
                        ? const Color(0xFF964113)
                        : const Color(0xFF476044),
                  ))),
        ]),
      ),
    );
  }
}
