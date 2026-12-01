import 'package:equatable/equatable.dart';
import 'package:sensor_monitor/domain/models/sensor.dart';

sealed class MonitorState extends Equatable {
  MonitorState({required List<Sensor> sensors})
      : sensors = List.unmodifiable(sensors);
  final List<Sensor> sensors;
  @override
  List<Object> get props => [sensors];
}

final class MonitorInitial extends MonitorState {
  MonitorInitial() : super(sensors: const []);
}

final class MonitorEmpty extends MonitorState {
  MonitorEmpty() : super(sensors: const []);
}

final class MonitorSuccess extends MonitorState {
  MonitorSuccess({required super.sensors});
}

final class MonitorLoading extends MonitorState {
  MonitorLoading({required super.sensors});
}

final class MonitorFailure extends MonitorState {
  MonitorFailure({required super.sensors, required this.message});
  final String message;
  @override
  List<Object> get props => [...super.props, message];
}
