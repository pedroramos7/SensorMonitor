import 'package:flutter/foundation.dart';
import '../../domain/repositories/serial_repository.dart';
import '../../domain/exceptions/serial_lookup_exception.dart';
import '../state/serial_state.dart';

export '../state/serial_state.dart';

class SerialController extends ChangeNotifier {
  SerialController({required this.sensorId, required this.repository})
      : _state = const SerialInitial();
  final String sensorId;
  final SerialRepository repository;

  Future<void> load() async {
    if (_disposed || state is SerialLoading || state is SerialSuccess) return;
    _setState(const SerialLoading());
    try {
      final serial = await repository.getSerialNumber(sensorId);
      if (!_disposed) {
        _setState(SerialSuccess(serial));
      }
    } on SerialLookupException catch (error) {
      if (!_disposed) {
        _setState(SerialFailure(error.message));
      }
    } catch (_) {
      if (!_disposed) {
        _setState(
            const SerialFailure('Unable to load serial number. Try again.'));
      }
    }
  }

  SerialState _state;
  SerialState get state => _state;
  bool _disposed = false;

  void _setState(SerialState next) {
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
