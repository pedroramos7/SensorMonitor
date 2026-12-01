import 'package:sensor_monitor/data/api/api_client.dart';

class ResponseApiClient implements ApiClient {
  ResponseApiClient(this.response, {this.failConnection = false});
  final ApiResponse response;
  final bool failConnection;
  int sensorRequests = 0;
  int serialRequests = 0;
  String? requestedSensorId;

  @override
  Future<ApiResponse> getSensors() {
    sensorRequests++;
    return _respond();
  }

  @override
  Future<ApiResponse> getSerialNumber(String sensorId) {
    serialRequests++;
    requestedSensorId = sensorId;
    return _respond();
  }

  Future<ApiResponse> _respond() async {
    if (failConnection) throw const ApiClientException();
    return response;
  }
}
