import '../models/route_model.dart';
import '../services/route_service.dart';

class RouteRepository {
  final RouteService _service = RouteService();

  Future<void> addRoute(RouteModel route) => _service.add(route);
  Future<void> updateRoute(RouteModel route) => _service.update(route);
  Future<void> deleteRoute(String routeId) => _service.delete(routeId);
  Future<RouteModel?> getRoute(String routeId) => _service.get(routeId);
  Stream<List<RouteModel>> getRoutes() => _service.stream();
  Future<List<RouteModel>> searchRoutes(String query) => _service.search(query);

  // Backward compatibility alias
  Stream<List<RouteModel>> streamRoutes() => getRoutes();
}
