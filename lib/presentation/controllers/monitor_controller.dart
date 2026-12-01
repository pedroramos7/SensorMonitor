import 'package:flutter/foundation.dart';
import '../../domain/repositories/sensor_repository.dart';
import '../state/monitor_state.dart';

export '../state/monitor_state.dart';

class MonitorController extends ChangeNotifier {
  MonitorController(this.repository) : _state = MonitorInitial();
  final SensorRepository repository;

  Future<void> simulateUpdate() async {
    if (_disposed || state is MonitorLoading) return;
    _setState(MonitorLoading(sensors: state.sensors));
    try {
      final sensors = await repository.fetchSensors();
      if (!_disposed) {
        _setState(sensors.isEmpty
            ? MonitorEmpty()
            : MonitorSuccess(sensors: sensors));
      }
    } catch (_) {
      if (!_disposed) {
        _setState(MonitorFailure(
            sensors: state.sensors,
            message: 'Unable to refresh readings. Please try again.'));
      }
    }
  }

  MonitorState _state;
  MonitorState get state => _state;
  bool _disposed = false;

  void _setState(MonitorState next) {
    if (_disposed || next == _state) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
