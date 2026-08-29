import '../models/driver_model.dart';
import '../services/driver_service.dart';

class DriverRepository {
  final DriverService _service = DriverService();

  Future<void> addDriver(DriverModel driver) => _service.add(driver);
  Future<void> updateDriver(DriverModel driver) => _service.update(driver);
  Future<void> deleteDriver(String driverId) => _service.delete(driverId);
  Future<DriverModel?> getDriver(String driverId) => _service.get(driverId);
  Stream<List<DriverModel>> streamDrivers() => _service.stream();
  Future<List<DriverModel>> searchDrivers(String query) => _service.search(query);
}
