abstract interface class SerialRepository {
  Future<String> getSerialNumber(String sensorId);
}
