import '../models/bus_model.dart';
import '../services/bus_service.dart';

class BusRepository {
  final BusService _service = BusService();

  Future<void> addBus(BusModel bus) => _service.add(bus);
  Future<void> updateBus(BusModel bus) => _service.update(bus);
  Future<void> deleteBus(String busId) => _service.delete(busId);
  Future<BusModel?> getBus(String busId) => _service.get(busId);
  Stream<List<BusModel>> streamBuses() => _service.stream();
  Future<List<BusModel>> searchBuses(String query) => _service.search(query);
}
