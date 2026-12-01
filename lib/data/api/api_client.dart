abstract interface class ApiClient {
  Future<ApiResponse> getSensors();
  Future<ApiResponse> getSerialNumber(String sensorId);
}

class ApiResponse {
  const ApiResponse({required this.statusCode, required this.body});
  final int statusCode;
  final String body;
}

class ApiClientException implements Exception {
  const ApiClientException();
}
