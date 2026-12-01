class SerialNumberResponse {
  const SerialNumberResponse(
      {required this.sensorId, required this.serialNumber});
  final String sensorId;
  final String serialNumber;

  factory SerialNumberResponse.fromJson(Map<String, dynamic> json) {
    final sensorId = json['sensorId'];
    final serial = json['serialNumber'];
    if (sensorId is! String ||
        sensorId.trim().isEmpty ||
        serial is! String ||
        serial.trim().isEmpty) {
      throw const FormatException('Invalid serial response fields.');
    }
    return SerialNumberResponse(sensorId: sensorId, serialNumber: serial);
  }
}
